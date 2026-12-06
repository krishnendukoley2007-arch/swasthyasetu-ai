/**
 * dsp_pure.h — Pure (hardware-free) DSP for SwasthyaSetu AI.
 *
 * Everything in this header depends only on <stdint.h> and <math.h>:
 * no Arduino, no FreeRTOS, no BLE. That is what lets the same code run
 * both on the ESP32 (included from SSAI_SENSE_final.ino) and on the
 * host under `pio test -e native` (included from test/test_dsp.cpp).
 *
 * Contents:
 *   - ECG conditioning chain: 40 Hz low-pass + mains notch (50/60 Hz)
 *   - Adaptive baseline-wander removal
 *   - R-peak detection -> HR + RR interval
 *   - medianOf5 (MLX90614 glitch rejection)
 *   - batteryPercentFromVoltage (LiPo discharge-curve lookup)
 *
 * Globals defined here are single-instance: this header is included by
 * exactly one translation unit per build (the .ino, or the test runner).
 */
#pragma once
#include <math.h>
#include <stdint.h>

// ------------------------------------------------------------------
// Shared outputs (defined by the includer: the .ino or the test).
// detectRPeak() writes these; both build contexts must provide them.
//
// NOTE: declared `volatile` here to match the definitions in the .ino
// (where they are written on Core 0 and read on Core 1). A mismatched
// volatile qualifier between this extern declaration and the .ino's
// definition is a hard compile error ("conflicting declaration"), so
// this qualifier must always match whatever the includer uses.
// ------------------------------------------------------------------
extern volatile bool showHeartIcon;
extern volatile uint16_t ecg_hr;
extern volatile uint16_t current_hr;
extern volatile uint16_t last_rr_ms;

// ------------------------------------------------------------------
// ECG sample-rate and mains frequency configuration
// ------------------------------------------------------------------
#define ECG_FS 250.0
#ifndef MAINS_FREQ_HZ
#define MAINS_FREQ_HZ 50.0 // set to 60.0 for 60 Hz mains regions
#endif

// ------------------------------------------------------------------
// Generic 2nd-order IIR biquad (Transposed Direct Form II)
// ------------------------------------------------------------------
struct Biquad {
  double b0, b1, b2; // feed-forward coefficients
  double a1, a2;     // feedback coefficients (a0 normalized to 1)
  double z1, z2;     // delay-line state
};

static double biquadProcess(Biquad *f, double x) {
  double y = f->b0 * x + f->z1;
  f->z1 = f->b1 * x - f->a1 * y + f->z2;
  f->z2 = f->b2 * x - f->a2 * y;
  return y;
}

// RBJ audio-EQ-cookbook low-pass
static Biquad biquadLowpass(double fs, double fc, double q) {
  double w0 = 2.0 * M_PI * fc / fs;
  double cw = cos(w0), sw = sin(w0);
  double alpha = sw / (2.0 * q);
  double a0 = 1.0 + alpha;
  Biquad f;
  f.b0 = (1.0 - cw) / 2.0 / a0;
  f.b1 = (1.0 - cw) / a0;
  f.b2 = f.b0;
  f.a1 = -2.0 * cw / a0;
  f.a2 = (1.0 - alpha) / a0;
  f.z1 = f.z2 = 0.0;
  return f;
}

// RBJ notch
static Biquad biquadNotch(double fs, double fc, double q) {
  double w0 = 2.0 * M_PI * fc / fs;
  double cw = cos(w0), sw = sin(w0);
  double alpha = sw / (2.0 * q);
  double a0 = 1.0 + alpha;
  Biquad f;
  f.b0 = 1.0 / a0;
  f.b1 = -2.0 * cw / a0;
  f.b2 = 1.0 / a0;
  f.a1 = -2.0 * cw / a0;
  f.a2 = (1.0 - alpha) / a0;
  f.z1 = f.z2 = 0.0;
  return f;
}

// ------------------------------------------------------------------
// ECG conditioning chain: mains notch -> 40 Hz low-pass
// Mains (50/60 Hz) sits outside the diagnostic ECG band (0.5-40 Hz)
// ------------------------------------------------------------------
Biquad ecgLp40;
Biquad ecgNotch;

void ecgConditioningInit() {
  ecgLp40 = biquadLowpass(ECG_FS, 40.0, 0.7071);      // Butterworth
  ecgNotch = biquadNotch(ECG_FS, MAINS_FREQ_HZ, 8.0); // narrow notch
}

double ecgConditioningApply(double x) {
  return biquadProcess(&ecgLp40, biquadProcess(&ecgNotch, x));
}

// ------------------------------------------------------------------
// Adaptive baseline-wander removal (handles sub-0.5 Hz drift)
// ------------------------------------------------------------------
double b_n = 0, f_fast = 0, f_slow = 0;
const double alpha_min = 0.0005, alpha_max = 0.005;

double processECG_BaselineRemoval(double x_n) {
  f_fast = f_fast * 0.8 + x_n * 0.2;
  f_slow = f_slow * 0.99 + x_n * 0.01;
  double alpha_n = alpha_min + (fabs(f_fast - f_slow) * 0.00001);
  if (alpha_n > alpha_max)
    alpha_n = alpha_max;
  if (alpha_n < alpha_min)
    alpha_n = alpha_min;
  b_n = b_n * (1.0 - alpha_n) + f_slow * alpha_n;
  return x_n - b_n;
}

// ------------------------------------------------------------------
// R-peak detection (slope-sign change over adaptive threshold)
// ------------------------------------------------------------------
double theta = 120.0, last_x = 0, slope_n_1 = 0, slope_n = 0;
unsigned long last_peak_time = 0;
double ecg_smoothed_hr = 0.0;
double last_peak_amp = 0.0;

void detectRPeak(double y_n, unsigned long t_n) {
  slope_n_1 = slope_n;
  slope_n = y_n - last_x;
  // Peak condition: positive-to-negative slope transition above adaptive
  // threshold theta. Enforce 300 ms physiological refractory period
  // (200 BPM ceiling before 220 BPM clamp) so SVT/exercise tachycardia isn't clipped
  // at 166 BPM while startup settling & T-waves (<300 ms) remain suppressed.
  if (y_n > theta && slope_n_1 > 0 && slope_n < 0 &&
      (t_n - last_peak_time > 300)) {
    // T-wave suppression: if another peak occurs within 480ms and has less than
    // 75% of previous R-peak amplitude, reject it as ventricular repolarization
    // (T-wave)
    if ((t_n - last_peak_time < 480) && (y_n < last_peak_amp * 0.75)) {
      last_x = y_n;
      return;
    }

    uint32_t rr_diff = (last_peak_time == 0) ? 0 : (t_n - last_peak_time);
    last_peak_time = t_n;
    last_peak_amp = y_n;
    showHeartIcon = true;

    if (rr_diff >= 300 && rr_diff <= 1800) { // Physiological window: 33 to 200 BPM
      uint16_t rr = (uint16_t)rr_diff;
      last_rr_ms = rr;
      uint16_t inst_hr = (uint16_t)(60000.0 / rr);
      if (ecg_smoothed_hr < 30.0) {
        ecg_smoothed_hr = (double)inst_hr;
      } else {
        double delta = (double)inst_hr - ecg_smoothed_hr;
        // Slew-rate limit to prevent erratic swings from single noisy beats
        if (fabs(delta) > 15.0)
          delta = (delta > 0) ? 15.0 : -15.0;
        ecg_smoothed_hr += delta * 0.35;
      }
      ecg_hr = (uint16_t)(ecg_smoothed_hr + 0.5);
      if (ecg_hr > 220)
        ecg_hr = 220;
      if (ecg_hr < 35)
        ecg_hr = 0;
      current_hr = ecg_hr; // Update global
    }
    theta = 0.85 * theta + 0.15 * fabs(y_n);
    if (theta < 60.0)
      theta = 60.0;
  } else {
    if (t_n - last_peak_time > 100)
      showHeartIcon = false;
  }
  // If no beats for 3.5 seconds, reset smoothed rate
  if (last_peak_time > 0 && (t_n - last_peak_time > 3500)) {
    ecg_smoothed_hr = 0.0;
    ecg_hr = 0;
    current_hr = 0;
  }
  if (t_n - last_peak_time > 1500) {
    theta *= 0.98;
    if (theta < 60.0)
      theta = 60.0;
  }
  last_x = y_n;
}

// Full ECG DSP state reset (called when an ECG measurement starts, so
// filter delay-lines and the adaptive threshold don't carry stale
// charge from the previous session).
void resetEcgDsp() {
  b_n = f_fast = f_slow = 0.0;
  theta = 120.0;
  last_x = slope_n_1 = slope_n = 0.0;
  last_peak_time = 0;
  ecg_smoothed_hr = 0.0;
  ecg_hr = 0;
  last_peak_amp = 0.0;
  ecgConditioningInit();
}

// ------------------------------------------------------------------
// Median of 5 (MLX90614 glitch rejection)
// ------------------------------------------------------------------
float medianOf5(const float in[5]) {
  float a[5];
  for (int i = 0; i < 5; i++)
    a[i] = in[i];
  for (int i = 1; i < 5; i++) {
    float key = a[i];
    int j = i - 1;
    while (j >= 0 && a[j] > key) {
      a[j + 1] = a[j];
      j--;
    }
    a[j + 1] = key;
  }
  return a[2];
}

// ------------------------------------------------------------------
// Single-cell LiPo open-circuit-voltage -> percent lookup.
// Far more honest than a linear 3.2..4.2 V map, because the discharge
// curve is flat in the middle and steep at both ends.
// ------------------------------------------------------------------
int batteryPercentFromVoltage(float v) {
  static const float volts[] = {3.20f, 3.45f, 3.60f, 3.70f, 3.75f, 3.80f,
                                3.85f, 3.90f, 3.95f, 4.00f, 4.10f, 4.20f};
  static const float pct[] = {0.f,  5.f,  10.f, 20.f, 30.f, 40.f,
                              50.f, 60.f, 70.f, 80.f, 90.f, 100.f};
  const int n = (int)(sizeof(volts) / sizeof(volts[0]));
  if (v <= volts[0])
    return 0;
  if (v >= volts[n - 1])
    return 100;
  for (int i = 1; i < n; i++) {
    if (v < volts[i]) {
      float t = (v - volts[i - 1]) / (volts[i] - volts[i - 1]);
      return (int)(pct[i - 1] + t * (pct[i] - pct[i - 1]));
    }
  }
  return 100;
}

// ------------------------------------------------------------------
// Photoplethysmography (PPG) SpO2 & Heart Rate Pure DSP
// ------------------------------------------------------------------
// Calibrated lookup table: SpO2 = -45.060*R^2 + 30.354*R + 94.845
// where R = (AC_red / DC_red) / (AC_ir / DC_ir) * 100
static const uint8_t swasthya_spo2_table[184] = {
    95, 95, 95, 96, 96, 96, 97, 97, 97, 97, 97, 98, 98, 98, 98, 98, 99, 99, 99, 99,
    99, 99, 99, 99, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100,
    100, 100, 100, 100, 99, 99, 99, 99, 99, 99, 99, 99, 98, 98, 98, 98, 98, 98, 97, 97,
    97, 97, 96, 96, 96, 96, 95, 95, 95, 94, 94, 94, 93, 93, 93, 92, 92, 92, 91, 91,
    90, 90, 89, 89, 89, 88, 88, 87, 87, 86, 86, 85, 85, 84, 84, 83, 82, 82, 81, 81,
    80, 80, 79, 78, 78, 77, 76, 76, 75, 74, 74, 73, 72, 72, 71, 70, 69, 69, 68, 67,
    66, 66, 65, 64, 63, 62, 62, 61, 60, 59, 58, 57, 56, 56, 55, 54, 53, 52, 51, 50,
    49, 48, 47, 46, 45, 44, 43, 42, 41, 40, 39, 38, 37, 36, 35, 34, 33, 31, 30, 29,
    28, 27, 26, 25, 23, 22, 21, 20, 19, 17, 16, 15, 14, 12, 11, 10, 9, 7, 6, 5,
    3, 2, 1
};

static inline int32_t swasthya_i32_min(int32_t a, int32_t b) {
  return (a < b) ? a : b;
}

static inline int32_t swasthya_i32_max(int32_t a, int32_t b) {
  return (a > b) ? a : b;
}

static void swasthya_sort_ascend(int32_t *pn_x, int32_t n_size) {
  for (int32_t i = 1; i < n_size; i++) {
    int32_t n_temp = pn_x[i];
    int32_t j;
    for (j = i; j > 0 && n_temp < pn_x[j - 1]; j--)
      pn_x[j] = pn_x[j - 1];
    pn_x[j] = n_temp;
  }
}

static void swasthya_sort_indices_descend(const int32_t *pn_x, int32_t *pn_indx, int32_t n_size) {
  for (int32_t i = 1; i < n_size; i++) {
    int32_t n_temp = pn_indx[i];
    int32_t j;
    for (j = i; j > 0 && pn_x[n_temp] > pn_x[pn_indx[j - 1]]; j--)
      pn_indx[j] = pn_indx[j - 1];
    pn_indx[j] = n_temp;
  }
}

static void swasthya_peaks_above_min_height(int32_t *pn_locs, int32_t *n_npks, const int32_t *pn_x,
                                            int32_t n_size, int32_t n_min_height) {
  int32_t i = 1;
  *n_npks = 0;
  while (i < n_size - 1) {
    if (pn_x[i] > n_min_height && pn_x[i] > pn_x[i - 1]) {
      int32_t n_width = 1;
      while (i + n_width < n_size && pn_x[i] == pn_x[i + n_width])
        n_width++;
      if (i + n_width < n_size && pn_x[i] > pn_x[i + n_width] && (*n_npks) < 15) {
        pn_locs[(*n_npks)++] = i;
        i += n_width + 1;
      } else {
        i += n_width;
      }
    } else {
      i++;
    }
  }
}

static void swasthya_remove_close_peaks(int32_t *pn_locs, int32_t *pn_npks, const int32_t *pn_x,
                                        int32_t n_min_distance) {
  swasthya_sort_indices_descend(pn_x, pn_locs, *pn_npks);
  for (int32_t i = -1; i < *pn_npks; i++) {
    int32_t n_old_npks = *pn_npks;
    *pn_npks = i + 1;
    for (int32_t j = i + 1; j < n_old_npks; j++) {
      int32_t n_dist = pn_locs[j] - (i == -1 ? -1 : pn_locs[i]);
      if (n_dist > n_min_distance || n_dist < -n_min_distance)
        pn_locs[(*pn_npks)++] = pn_locs[j];
    }
  }
  swasthya_sort_ascend(pn_locs, *pn_npks);
}

static void swasthya_find_peaks(int32_t *pn_locs, int32_t *n_npks, const int32_t *pn_x,
                                int32_t n_size, int32_t n_min_height, int32_t n_min_distance,
                                int32_t n_max_num) {
  swasthya_peaks_above_min_height(pn_locs, n_npks, pn_x, n_size, n_min_height);
  swasthya_remove_close_peaks(pn_locs, n_npks, pn_x, n_min_distance);
  if (*n_npks > n_max_num)
    *n_npks = n_max_num;
}

static void swasthya_calculate_spo2_and_hr(const uint32_t *pun_ir_buffer, int32_t n_ir_buffer_length,
                                           const uint32_t *pun_red_buffer, int32_t *pn_spo2,
                                           int8_t *pch_spo2_valid, int32_t *pn_heart_rate,
                                           int8_t *pch_hr_valid, int32_t *pn_ratio = NULL) {
  if (n_ir_buffer_length < 100) {
    *pn_spo2 = -999;
    *pch_spo2_valid = 0;
    *pn_heart_rate = -999;
    *pch_hr_valid = 0;
    return;
  }

  uint32_t un_ir_mean = 0;
  for (int32_t k = 0; k < n_ir_buffer_length; k++) {
    un_ir_mean += pun_ir_buffer[k];
  }
  un_ir_mean /= n_ir_buffer_length;

  int32_t an_x[100];
  int32_t an_y[100];

  // Invert signal around mean so peak detector finds valleys (systolic dips)
  for (int32_t k = 0; k < n_ir_buffer_length; k++) {
    an_x[k] = -1 * ((int32_t)pun_ir_buffer[k] - (int32_t)un_ir_mean);
  }

  // 4-point moving average filter
  const int32_t ma4_size = 4;
  for (int32_t k = 0; k < 100 - ma4_size; k++) {
    an_x[k] = (an_x[k] + an_x[k + 1] + an_x[k + 2] + an_x[k + 3]) / 4;
  }

  // Calculate dynamic adaptive peak threshold from signal peak-to-peak amplitude
  int32_t min_x = an_x[0], max_x = an_x[0];
  for (int32_t k = 1; k < 100 - ma4_size; k++) {
    if (an_x[k] < min_x) min_x = an_x[k];
    if (an_x[k] > max_x) max_x = an_x[k];
  }
  int32_t p2p = max_x - min_x;
  // Threshold at 25% of AC swing above minimum, with noise floor floor of 15
  int32_t n_th1 = min_x + (p2p * 3) / 10;
  if (n_th1 < 15)
    n_th1 = 15;

  int32_t an_ir_valley_locs[15] = {0};
  int32_t n_npks = 0;
  // n_min_distance = 8 samples @ 25 sps (320 ms refractory period = 187 BPM ceiling).
  // Rejects arterial dicrotic notch reflections (~150-220 ms) while allowing
  // severe exercise or tachycardic pulse rates above 136 BPM to register cleanly.
  swasthya_find_peaks(an_ir_valley_locs, &n_npks, an_x, 100 - ma4_size, n_th1, 8, 15);

  int32_t n_peak_interval_sum = 0;
  if (n_npks >= 2) {
    for (int32_t k = 1; k < n_npks; k++) {
      n_peak_interval_sum += (an_ir_valley_locs[k] - an_ir_valley_locs[k - 1]);
    }
    double mean_interval =
        (double)n_peak_interval_sum / (double)(n_npks - 1);
    if (mean_interval > 0.0) {
      *pn_heart_rate = (int32_t)lround(1500.0 / mean_interval);
      *pch_hr_valid = 1;
    } else {
      *pn_heart_rate = -999;
      *pch_hr_valid = 0;
    }
  } else {
    *pn_heart_rate = -999;
    *pch_hr_valid = 0;
  }

  // Load raw values for SpO2 calculation
  for (int32_t k = 0; k < n_ir_buffer_length; k++) {
    an_x[k] = (int32_t)pun_ir_buffer[k];
    an_y[k] = (int32_t)pun_red_buffer[k];
  }

  for (int32_t k = 0; k < n_npks; k++) {
    if (an_ir_valley_locs[k] >= 100) {
      *pn_spo2 = -999;
      *pch_spo2_valid = 0;
      return;
    }
  }

  int32_t an_ratio[5] = {0};
  int32_t n_i_ratio_count = 0;

  for (int32_t k = 0; k < n_npks - 1; k++) {
    int32_t v_start = an_ir_valley_locs[k];
    int32_t v_end = an_ir_valley_locs[k + 1];
    int32_t span = v_end - v_start;
    if (span > 3) {
      int32_t n_y_dc_max = -16777216;
      int32_t n_x_dc_max = -16777216;
      int32_t n_y_dc_max_idx = v_start;
      int32_t n_x_dc_max_idx = v_start;

      for (int32_t i = v_start; i < v_end; i++) {
        if (an_x[i] > n_x_dc_max) {
          n_x_dc_max = an_x[i];
          n_x_dc_max_idx = i;
        }
        if (an_y[i] > n_y_dc_max) {
          n_y_dc_max = an_y[i];
          n_y_dc_max_idx = i;
        }
      }

      // Compute Red AC component subtracting baseline
      int32_t n_y_ac = (an_y[v_end] - an_y[v_start]) * (n_y_dc_max_idx - v_start);
      n_y_ac = an_y[v_start] + n_y_ac / span;
      n_y_ac = an_y[n_y_dc_max_idx] - n_y_ac;

      // Compute IR AC component subtracting baseline
      // NOTE: Bug fix for Maxim line 179: index an_x with n_x_dc_max_idx (NOT n_y_dc_max_idx)
      int32_t n_x_ac = (an_x[v_end] - an_x[v_start]) * (n_x_dc_max_idx - v_start);
      n_x_ac = an_x[v_start] + n_x_ac / span;
      n_x_ac = an_x[n_x_dc_max_idx] - n_x_ac;

      int32_t n_nume = (n_y_ac * n_x_dc_max) >> 7;
      int32_t n_denom = (n_x_ac * n_y_dc_max) >> 7;
      if (n_denom > 0 && n_i_ratio_count < 5 && n_nume != 0) {
        an_ratio[n_i_ratio_count] = (n_nume * 100) / n_denom;
        n_i_ratio_count++;
      }
    }
  }

  swasthya_sort_ascend(an_ratio, n_i_ratio_count);
  int32_t n_middle_idx = n_i_ratio_count / 2;
  int32_t n_ratio_average = 0;
  if (n_middle_idx > 1) {
    n_ratio_average = (an_ratio[n_middle_idx - 1] + an_ratio[n_middle_idx]) / 2;
  } else if (n_i_ratio_count > 0) {
    n_ratio_average = an_ratio[n_middle_idx];
  }

  if (pn_ratio) {
    *pn_ratio = n_ratio_average;
  }

  if (n_ratio_average > 2 && n_ratio_average < 184) {
    *pn_spo2 = swasthya_spo2_table[n_ratio_average];
    *pch_spo2_valid = 1;
  } else {
    *pn_spo2 = -999;
    *pch_spo2_valid = 0;
  }
}

// ------------------------------------------------------------------
// Multi-Modal Signal Quality Index (SQI) & Dual-Rate Verification
// ------------------------------------------------------------------

enum DualRateConcordance {
  DUAL_INSUFFICIENT_DATA = 0,         // One or both channels lack active signal
  DUAL_CONCORDANT = 1,                // Rates match (|delta| <= 5 bpm), high confidence
  DUAL_ELECTRICAL_NOISE = 2,          // ECG elevated but low ECG SQI (motion/scratch)
  DUAL_OPTICAL_NOISE = 3,             // PPG elevated or erratic with low PPG SQI
  DUAL_PHYSIOLOGICAL_DIVERGENCE = 4   // Both SQIs high, but rates differ > 8 bpm (pulse deficit/PVC)
};

// Compute continuous ECG Signal Quality Index (0..100)
static inline uint8_t computeEcgSqi(double baseline_wander, double signal_amp,
                                    uint16_t last_rr_ms, bool lead_off) {
  if (lead_off)
    return 0;

  // 1. Baseline wander score (0..35 pts)
  double abs_wander = fabs(baseline_wander);
  int score_wander = 0;
  if (abs_wander < 50.0) {
    score_wander = 35;
  } else if (abs_wander < 250.0) {
    score_wander = (int)(35.0 - (abs_wander - 50.0) * (30.0 / 200.0));
  } else {
    score_wander = 5;
  }

  // 2. QRS Signal amplitude score (0..35 pts)
  int score_amp = 0;
  if (signal_amp >= 200.0 && signal_amp <= 3500.0) {
    score_amp = 35;
  } else if (signal_amp > 3500.0) {
    score_amp = 20; // potential baseline clip / high electrostatic noise
  } else if (signal_amp > 80.0) {
    score_amp = 20; // low amplitude biopotential
  } else {
    score_amp = 5;
  }

  // 3. Physiological R-R interval consistency (0..30 pts)
  int score_rr = 0;
  if (last_rr_ms >= 500 && last_rr_ms <= 1200) { // 50 to 120 BPM
    score_rr = 30;
  } else if (last_rr_ms >= 360 && last_rr_ms <= 1800) { // 33 to 166 BPM
    score_rr = 18;
  } else {
    score_rr = 5;
  }

  int total = score_wander + score_amp + score_rr;
  if (total > 100) total = 100;
  if (total < 0) total = 0;
  return (uint8_t)total;
}

// Compute continuous PPG Signal Quality Index (0..100)
static inline uint8_t computePpgSqi(float ir_dc, float ir_ac, uint16_t ppg_hr,
                                    bool ppg_low_signal, bool finger_present) {
  if (!finger_present || ir_dc < 25000.0f)
    return 0;
  if (ppg_low_signal)
    return 15;

  float pi_percent = (ir_dc > 0.0f) ? (ir_ac / ir_dc) * 100.0f : 0.0f;

  // 1. Perfusion Index score (0..40 pts)
  int score_pi = 0;
  if (pi_percent >= 0.50f) {
    score_pi = 40;
  } else if (pi_percent >= 0.20f) {
    score_pi = 30;
  } else if (pi_percent >= 0.10f) {
    score_pi = 20;
  } else {
    score_pi = 5;
  }

  // 2. Pulse rate physiological range (0..35 pts)
  int score_hr = 0;
  if (ppg_hr >= 50 && ppg_hr <= 110) {
    score_hr = 35;
  } else if (ppg_hr >= 40 && ppg_hr <= 160) {
    score_hr = 25;
  } else {
    score_hr = 10;
  }

  // 3. DC optical level stability (0..25 pts)
  int score_dc = 0;
  if (ir_dc >= 50000.0f && ir_dc <= 220000.0f) {
    score_dc = 25; // sweet spot of 18-bit ADC
  } else {
    score_dc = 12;
  }

  int total = score_pi + score_hr + score_dc;
  if (total > 100) total = 100;
  if (total < 0) total = 0;
  return (uint8_t)total;
}

// Dual-source Electrical (ECG) vs Optical (PPG) Heart Rate Cross-Verification
static inline DualRateConcordance verifyDualHeartRate(uint16_t ecg_hr, uint16_t ppg_hr,
                                                     uint8_t ecg_sqi, uint8_t ppg_sqi) {
  if (ecg_hr == 0 || ppg_hr == 0)
    return DUAL_INSUFFICIENT_DATA;

  int delta = (int)ecg_hr - (int)ppg_hr;
  int abs_delta = (delta < 0) ? -delta : delta;

  if (abs_delta <= 5)
    return DUAL_CONCORDANT;

  if (delta > 8 && ecg_sqi < 60)
    return DUAL_ELECTRICAL_NOISE;

  if (delta < -8 && ppg_sqi < 60)
    return DUAL_OPTICAL_NOISE;

  if (abs_delta > 8 && ecg_sqi >= 70 && ppg_sqi >= 70)
    return DUAL_PHYSIOLOGICAL_DIVERGENCE;

  if (abs_delta <= 8)
    return DUAL_CONCORDANT;

  return (ecg_sqi >= ppg_sqi) ? DUAL_OPTICAL_NOISE : DUAL_ELECTRICAL_NOISE;
}

// ------------------------------------------------------------------
// Morphological Kurtosis SQI, MAX30102 AGC & Microsecond PTT Sync
// ------------------------------------------------------------------
static inline uint8_t computeEcgKurtosisSqi(const int16_t *samples, int n,
                                            double baseline_wander,
                                            double signal_amp,
                                            uint16_t last_rr_ms,
                                            bool lead_off) {
  uint8_t baseSqi =
      computeEcgSqi(baseline_wander, signal_amp, last_rr_ms, lead_off);
  if (lead_off || samples == nullptr || n < 32)
    return baseSqi;

  double mean = 0.0;
  for (int i = 0; i < n; i++)
    mean += (double)samples[i];
  mean /= (double)n;

  double m2 = 0.0, m4 = 0.0;
  for (int i = 0; i < n; i++) {
    double d = (double)samples[i] - mean;
    double d2 = d * d;
    m2 += d2;
    m4 += d2 * d2;
  }
  m2 /= (double)n;
  m4 /= (double)n;
  if (m2 < 25.0)
    return (baseSqi > 30) ? 30 : baseSqi; // flatline

  double kurtosis = m4 / (m2 * m2); // Gaussian = 3.0; clean QRS ECG > 4.5
  int adj = (int)baseSqi;
  if (kurtosis < 3.1) {
    adj -= 38; // broadband shake / sinusoidal artifact lacks sharp QRS spikes
  } else if (kurtosis < 4.0) {
    adj -= 15;
  }
  if (adj < 0) adj = 0;
  if (adj > 100) adj = 100;
  return (uint8_t)adj;
}

// Hysteresis AGC for MAX30102 (18-bit ADC sweet spot: 55k..185k counts)
static inline uint8_t computePpgAgcLedLevel(float irDc, float redDc,
                                            uint8_t currentLedLevel) {
  const uint8_t LED_MIN = 0x18;
  const uint8_t LED_MAX = 0x7F;
  const uint8_t STEP = 6;
  float peakDc = (irDc > redDc) ? irDc : redDc;
  int next = (int)currentLedLevel;

  if (irDc > 10000.0f && irDc < 55000.0f) {
    next += STEP;
  } else if (peakDc > 195000.0f) {
    next -= STEP;
  }
  if (next < (int)LED_MIN) next = (int)LED_MIN;
  if (next > (int)LED_MAX) next = (int)LED_MAX;
  return (uint8_t)next;
}

// Microsecond Pulse Transit Time (PPG arrival after ECG R-peak)
static inline uint16_t computePttMs(uint64_t ecgRPeakUs, uint64_t ppgPulseUs) {
  if (ecgRPeakUs == 0 || ppgPulseUs <= ecgRPeakUs)
    return 0;
  uint64_t deltaMs = (ppgPulseUs - ecgRPeakUs) / 1000ULL;
  if (deltaMs < 80ULL || deltaMs > 450ULL)
    return 0;
  return (uint16_t)deltaMs;
}

// ------------------------------------------------------------------
// MPU6050 3-Phase Fall State Machine (matches fall_detection_service.dart)
// ------------------------------------------------------------------
enum FallPhasePure {
  FALL_PHASE_IDLE = 0,
  FALL_PHASE_FREE_FALL = 1,
  FALL_PHASE_AWAITING_IMPACT = 2
};

static inline float accelMagnitudeMs2(int16_t rx, int16_t ry, int16_t rz,
                                      float lsbPerG = 4096.0f) {
  float gx = (float)rx / lsbPerG;
  float gy = (float)ry / lsbPerG;
  float gz = (float)rz / lsbPerG;
  return sqrtf(gx * gx + gy * gy + gz * gz) * 9.80665f;
}

struct FallDetectorPure {
  float freeFallThreshold = 4.0f;  // m/s^2 (< ~0.41 g)
  float impactThreshold = 26.0f;   // m/s^2 (> ~2.65 g)
  uint32_t minFreeFallMs = 80;
  uint32_t impactWindowMs = 1200;
  uint32_t refractoryMs = 20000;
  uint32_t latchMs = 30000;

  FallPhasePure phase = FALL_PHASE_IDLE;
  uint32_t freeFallStartMs = 0;
  uint32_t freeFallEndMs = 0;
  bool hasDetection = false;
  uint32_t lastDetectionMs = 0;
  float peakMagnitudeMs2 = 0.0f;

  void reset() {
    phase = FALL_PHASE_IDLE;
    freeFallStartMs = 0;
    freeFallEndMs = 0;
    hasDetection = false;
    lastDetectionMs = 0;
    peakMagnitudeMs2 = 0.0f;
  }

  bool isFallLatched(uint32_t nowMs) const {
    return hasDetection && ((uint32_t)(nowMs - lastDetectionMs) < latchMs);
  }

  bool feedSample(float magMs2, uint32_t nowMs) {
    if (hasDetection && ((uint32_t)(nowMs - lastDetectionMs) < refractoryMs)) {
      return false;
    }

    switch (phase) {
    case FALL_PHASE_IDLE:
      if (magMs2 < freeFallThreshold) {
        phase = FALL_PHASE_FREE_FALL;
        freeFallStartMs = nowMs;
        peakMagnitudeMs2 = magMs2;
      }
      break;

    case FALL_PHASE_FREE_FALL:
      if (magMs2 > peakMagnitudeMs2)
        peakMagnitudeMs2 = magMs2;
      if (magMs2 >= freeFallThreshold) {
        if ((uint32_t)(nowMs - freeFallStartMs) >= minFreeFallMs) {
          phase = FALL_PHASE_AWAITING_IMPACT;
          freeFallEndMs = nowMs;
        } else {
          phase = FALL_PHASE_IDLE;
          freeFallStartMs = 0;
          freeFallEndMs = 0;
        }
      }
      break;

    case FALL_PHASE_AWAITING_IMPACT:
      if (magMs2 > peakMagnitudeMs2)
        peakMagnitudeMs2 = magMs2;
      if ((uint32_t)(nowMs - freeFallEndMs) > impactWindowMs) {
        phase = FALL_PHASE_IDLE;
        freeFallStartMs = 0;
        freeFallEndMs = 0;
        return false;
      }
      if (magMs2 >= impactThreshold) {
        hasDetection = true;
        lastDetectionMs = nowMs;
        phase = FALL_PHASE_IDLE;
        freeFallStartMs = 0;
        freeFallEndMs = 0;
        return true;
      }
      break;
    }
    return false;
  }
};

// ------------------------------------------------------------------
// Bosch BME280 / BMP280 Official Fixed-Point Compensation + 3h Baro Trend
// ------------------------------------------------------------------
struct Bme280Calib {
  uint16_t dig_T1;
  int16_t dig_T2;
  int16_t dig_T3;
  uint16_t dig_P1;
  int16_t dig_P2;
  int16_t dig_P3;
  int16_t dig_P4;
  int16_t dig_P5;
  int16_t dig_P6;
  int16_t dig_P7;
  int16_t dig_P8;
  int16_t dig_P9;
  uint8_t dig_H1;
  int16_t dig_H2;
  uint8_t dig_H3;
  int16_t dig_H4;
  int16_t dig_H5;
  int8_t dig_H6;
  bool hasHumidity;
};

struct Bme280Reading {
  float tempC;
  float pressureHpa;
  float humidityPct; // -1.0f if BMP280 (no humidity)
  bool valid;
  bool hasHumidity;
};

static inline Bme280Reading compensateBme280(const Bme280Calib &c,
                                             int32_t adc_T, int32_t adc_P,
                                             int32_t adc_H) {
  Bme280Reading out = {0.0f, 0.0f, -1.0f, false, c.hasHumidity};
  if (adc_T == 0x80000 || adc_P == 0x80000 || c.dig_T1 == 0 || c.dig_P1 == 0)
    return out;

  // Step A: Temperature (0.01 C resolution)
  int32_t v1 = ((((adc_T >> 3) - ((int32_t)c.dig_T1 << 1))) *
                ((int32_t)c.dig_T2)) >>
               11;
  int32_t v2 = (((((adc_T >> 4) - ((int32_t)c.dig_T1)) *
                  ((adc_T >> 4) - ((int32_t)c.dig_T1))) >>
                 12) *
                ((int32_t)c.dig_T3)) >>
               14;
  int32_t t_fine = v1 + v2;
  int32_t T_x100 = (t_fine * 5 + 128) >> 8;
  out.tempC = (float)T_x100 / 100.0f;

  // Step B: Pressure (Q24.8 Pa)
  int64_t p1 = ((int64_t)t_fine) - 128000;
  int64_t p2 = p1 * p1 * (int64_t)c.dig_P6;
  p2 = p2 + ((p1 * (int64_t)c.dig_P5) << 17);
  p2 = p2 + (((int64_t)c.dig_P4) << 35);
  p1 = ((p1 * p1 * (int64_t)c.dig_P3) >> 8) + ((p1 * (int64_t)c.dig_P2) << 12);
  p1 = (((((int64_t)1) << 47) + p1)) * ((int64_t)c.dig_P1) >> 33;
  if (p1 == 0)
    return out;

  int64_t p_val = 1048576 - adc_P;
  p_val = (((p_val << 31) - p2) * 3125) / p1;
  p1 = (((int64_t)c.dig_P9) * (p_val >> 13) * (p_val >> 13)) >> 25;
  p2 = (((int64_t)c.dig_P8) * p_val) >> 19;
  p_val = ((p_val + p1 + p2) >> 8) + (((int64_t)c.dig_P7) << 4);
  if (p_val <= 0)
    return out;
  out.pressureHpa = ((float)(uint32_t)p_val / 256.0f) / 100.0f;

  // Step C: Humidity (%RH in Q22.10) when BME280
  if (c.hasHumidity && adc_H != 0x8000) {
    int32_t vh = (t_fine - ((int32_t)76800));
    vh = (((((adc_H << 14) - (((int32_t)c.dig_H4) << 20) -
             (((int32_t)c.dig_H5) * vh)) +
            ((int32_t)16384)) >>
           15) *
          (((((((vh * ((int32_t)c.dig_H6)) >> 10) *
               (((vh * ((int32_t)c.dig_H3)) >> 11) + ((int32_t)32768))) >>
              10) +
             ((int32_t)2097152)) *
                ((int32_t)c.dig_H2) +
            8192) >>
           14));
    vh = (vh - (((((vh >> 15) * (vh >> 15)) >> 7) * ((int32_t)c.dig_H1)) >> 4));
    if (vh < 0)
      vh = 0;
    if (vh > 419430400)
      vh = 419430400;
    out.humidityPct = (float)((uint32_t)(vh >> 12)) / 1024.0f;
  }

  out.valid = true;
  return out;
}

#define BARO_HISTORY_SLOTS 36          // 36 * 5 min = 3 hours
#define BARO_SAMPLE_INTERVAL_MS 300000UL
#define BARO_MIN_SPAN_MS 900000UL      // require >= 15 min real observation
#define BARO_WINDOW_MS 10800000UL      // 3 hours

struct BaroHistoryPure {
  float pressureHpa[BARO_HISTORY_SLOTS] = {0.0f};
  uint32_t timestampsMs[BARO_HISTORY_SLOTS] = {0};
  uint8_t head = 0;
  uint8_t count = 0;
  uint32_t lastSampleMs = 0;

  void reset() {
    head = 0;
    count = 0;
    lastSampleMs = 0;
  }

  void addSample(float pHpa, uint32_t nowMs) {
    if (!(pHpa >= 300.0f && pHpa <= 1100.0f))
      return;
    if (count > 0 && (uint32_t)(nowMs - lastSampleMs) < BARO_SAMPLE_INTERVAL_MS)
      return;
    pressureHpa[head] = pHpa;
    timestampsMs[head] = nowMs;
    head = (head + 1) % BARO_HISTORY_SLOTS;
    if (count < BARO_HISTORY_SLOTS)
      count++;
    lastSampleMs = nowMs;
  }

  // Returns NaN until >= 15 minutes of observed barometric trend exists.
  float delta3hHpa(uint32_t nowMs) const {
    if (count < 2)
      return NAN;
    uint8_t newestIdx = (head + BARO_HISTORY_SLOTS - 1) % BARO_HISTORY_SLOTS;
    float latest = pressureHpa[newestIdx];
    uint32_t latestTs = timestampsMs[newestIdx];

    int oldestValidIdx = -1;
    uint32_t oldestAge = 0;
    for (uint8_t i = 0; i < count; i++) {
      uint8_t idx =
          (head + BARO_HISTORY_SLOTS - 1 - i) % BARO_HISTORY_SLOTS;
      uint32_t age = (uint32_t)(latestTs - timestampsMs[idx]);
      if (age <= BARO_WINDOW_MS && age >= oldestAge) {
        oldestAge = age;
        oldestValidIdx = idx;
      }
    }
    if (oldestValidIdx < 0 || oldestAge < BARO_MIN_SPAN_MS)
      return NAN;
    (void)nowMs;
    return latest - pressureHpa[oldestValidIdx];
  }
};

// ------------------------------------------------------------------
// BLE Frame Packers (v1 wire contracts verified in unit tests)
// ------------------------------------------------------------------
static inline void packEcgFrame(uint8_t outFrame[20], uint8_t protoVer,
                                uint16_t seq, const uint8_t samples16[16]) {
  outFrame[0] = 0x02;
  outFrame[1] = protoVer;
  outFrame[2] = (uint8_t)(seq & 0xFF);
  outFrame[3] = (uint8_t)((seq >> 8) & 0xFF);
  for (int i = 0; i < 16; i++)
    outFrame[4 + i] = samples16[i];
}

static inline void packStatusFrame(uint8_t outFrame[16], uint8_t protoVer,
                                   float envTempC, float pressureHpa,
                                   float humidityPct, float baroDeltaHpa,
                                   uint8_t sensorMask, uint8_t dualConcordance,
                                   uint8_t ppgSqi, uint16_t ecgHr,
                                   uint16_t spo2Hr) {
  outFrame[0] = 0x03;
  outFrame[1] = protoVer;

  int16_t tempX100 = (!isnan(envTempC) && envTempC >= -40.0f && envTempC <= 85.0f)
                         ? (int16_t)lroundf(envTempC * 100.0f)
                         : (int16_t)(-32768);
  outFrame[2] = (uint8_t)(tempX100 & 0xFF);
  outFrame[3] = (uint8_t)((tempX100 >> 8) & 0xFF);

  uint16_t pressX10 =
      (!isnan(pressureHpa) && pressureHpa >= 300.0f && pressureHpa <= 1100.0f)
          ? (uint16_t)lroundf(pressureHpa * 10.0f)
          : 0;
  outFrame[4] = (uint8_t)(pressX10 & 0xFF);
  outFrame[5] = (uint8_t)((pressX10 >> 8) & 0xFF);

  if (!isnan(humidityPct) && humidityPct >= 0.0f && humidityPct <= 100.0f) {
    int h = (int)lroundf(humidityPct);
    outFrame[6] = (uint8_t)(h > 100 ? 100 : (h < 0 ? 0 : h));
  } else {
    outFrame[6] = 0xFF;
  }

  int16_t deltaX100 = (!isnan(baroDeltaHpa) && fabsf(baroDeltaHpa) <= 100.0f)
                          ? (int16_t)lroundf(baroDeltaHpa * 100.0f)
                          : (int16_t)(-32768);
  outFrame[7] = (uint8_t)(deltaX100 & 0xFF);
  outFrame[8] = (uint8_t)((deltaX100 >> 8) & 0xFF);

  outFrame[9] = sensorMask;
  outFrame[10] = dualConcordance;
  outFrame[11] = ppgSqi;
  outFrame[12] = (uint8_t)(ecgHr & 0xFF);
  outFrame[13] = (uint8_t)((ecgHr >> 8) & 0xFF);
  outFrame[14] = (uint8_t)(spo2Hr & 0xFF);
  outFrame[15] = (uint8_t)((spo2Hr >> 8) & 0xFF);
}

// ------------------------------------------------------------------
// Bench-Simulation Waveform Generators (pure math — shared across tests &
// ENABLE_BENCH_SIM firmware builds so synthetic waveforms flow through real DSP)
// ------------------------------------------------------------------
enum SimEcgProfile {
  SIM_ECG_NSR = 0,
  SIM_ECG_AFIB = 1,
  SIM_ECG_PVC = 2,
  SIM_ECG_MAINS50 = 3,
  SIM_ECG_WANDER = 4
};

// Generates a raw 12-bit-centered AD8232 ADC sample (~0..4095) with a 1500
// midpoint baseline so ecgConditioningApply() + processECG_BaselineRemoval()
// + detectRPeak() run identically to live hardware.
static inline int16_t simGenerateEcgAdcSample(uint32_t tMs, uint16_t hrBpm,
                                              uint8_t profile, bool leadOff) {
  if (leadOff) {
    // Detached input rails cleanly near 4095 / saturates lead-off gate
    return 4095;
  }
  double clampedHr = (hrBpm < 35) ? 72.0 : ((hrBpm > 200) ? 200.0 : (double)hrBpm);
  double tSec = (double)tMs * 0.001;
  double basePeriod = 60.0 / clampedHr;

  uint32_t beatIdx = (uint32_t)(tSec / basePeriod);
  double period = basePeriod;
  if (profile == SIM_ECG_AFIB) {
    // Deterministic pseudo-irregular RR beat duration +/- 22%
    double jitter = 0.78 + 0.44 * ((double)((beatIdx * 73U + 19U) % 100U) / 99.0);
    period = basePeriod * jitter;
  }
  double phase = fmod(tSec, period) / period;

  double mv = 0.0;
  if (profile == SIM_ECG_PVC && (beatIdx % 4U) == 3U) {
    double d = phase - 0.36;
    mv -= 1.05 * exp(-0.5 * (d / 0.032) * (d / 0.032));
    double dt = phase - 0.56;
    mv += 0.36 * exp(-0.5 * (dt / 0.055) * (dt / 0.055));
  } else {
    if (profile != SIM_ECG_AFIB) {
      double dp = phase - 0.16;
      mv += 0.12 * exp(-0.5 * (dp / 0.022) * (dp / 0.022));
    } else {
      mv += 0.04 * sin(2.0 * M_PI * 6.5 * tSec) +
            0.03 * sin(2.0 * M_PI * 8.1 * tSec);
    }
    double dq = phase - 0.258;
    double dr = phase - 0.285;
    double ds = phase - 0.315;
    double dt = phase - 0.50;
    mv -= 0.09 * exp(-0.5 * (dq / 0.008) * (dq / 0.008));
    mv += 0.95 * exp(-0.5 * (dr / 0.010) * (dr / 0.010));
    mv -= 0.22 * exp(-0.5 * (ds / 0.009) * (ds / 0.009));
    mv += 0.24 * exp(-0.5 * (dt / 0.045) * (dt / 0.045));
  }

  double adc = 1500.0 + mv * 700.0;
  if (profile == SIM_ECG_MAINS50) {
    adc += 240.0 * sin(2.0 * M_PI * 50.0 * tSec);
  }
  if (profile == SIM_ECG_WANDER) {
    adc += 280.0 * sin(2.0 * M_PI * 0.35 * tSec);
  }
  if (adc < 0.0) adc = 0.0;
  if (adc > 4095.0) adc = 4095.0;
  return (int16_t)lround(adc);
}

// Generates synchronized MAX30102 18-bit Red & IR counts whose AC ratio R
// matches Maxim's polynomial Spo2 = -45.060*R^2 + 30.354*R + 94.845.
static inline void simGeneratePpgSample(uint32_t tMs, uint16_t hrBpm,
                                        uint8_t targetSpo2, bool lowPerfusion,
                                        bool fingerPresent, uint32_t *outRed,
                                        uint32_t *outIr) {
  if (!fingerPresent) {
    *outRed = 900;
    *outIr = 1100;
    return;
  }
  double clampedHr = (hrBpm < 40) ? 72.0 : ((hrBpm > 180) ? 180.0 : (double)hrBpm);
  double phase = fmod(((double)tMs * 0.001) * (clampedHr / 60.0), 1.0);
  // Inverted pulse shape (valley = systolic absorption peak -> high AC deflection)
  double ds = phase - 0.35;
  double dd = phase - 0.58;
  double pulse = -(exp(-0.5 * (ds / 0.08) * (ds / 0.08)) +
                   0.30 * exp(-0.5 * (dd / 0.07) * (dd / 0.07)));

  // Solve quadratic -45.06*R^2 + 30.354*R + (94.845 - SpO2) = 0 cleanly ~ [0.4..1.5]
  double r = (100.0 - (double)(targetSpo2 > 100 ? 100 : (targetSpo2 < 65 ? 65 : targetSpo2))) / 25.0 + 0.42;
  if (r < 0.38) r = 0.38;
  if (r > 1.55) r = 1.55;

  const double irDc = 110000.0;
  const double redDc = 95000.0;
  double irAc = lowPerfusion ? 60.0 : 1800.0;
  double redAc = irAc * (redDc / irDc) * r;

  *outIr = (uint32_t)(irDc + pulse * irAc);
  *outRed = (uint32_t)(redDc + pulse * redAc);
}
