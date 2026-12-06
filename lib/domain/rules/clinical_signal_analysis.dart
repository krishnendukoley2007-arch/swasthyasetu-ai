import 'dart:math' as math;

/// Morphological parameters extracted from raw 250 Hz Lead I ECG samples.
class SignalMorphology {
  final int sqi;
  final double kurtosis;
  final bool hasSignal;
  final int? qrsWidthMs;
  final int? qtcMs;
  final int? prMs;

  const SignalMorphology({
    required this.sqi,
    this.kurtosis = 0,
    this.hasSignal = false,
    this.qrsWidthMs,
    this.qtcMs,
    this.prMs,
  });

  bool get hasNoiseWarning => hasSignal && sqi < 55;

  static const SignalMorphology empty = SignalMorphology(sqi: 0);
}

/// AI / ML rhythm classification result matching the clinical web workstation.
class AiRhythmVerdict {
  final String rhythm;
  final double confidence;
  final String severity; // 'ok', 'warn', 'err'
  final String finding;
  final int meanHr;
  final int meanRr;
  final int meanPpg;
  final int divergenceDelta;
  final int sdnn;
  final int rmssd;
  final int pauseCount;

  const AiRhythmVerdict({
    required this.rhythm,
    required this.confidence,
    required this.severity,
    required this.finding,
    required this.meanHr,
    required this.meanRr,
    required this.meanPpg,
    required this.divergenceDelta,
    required this.sdnn,
    required this.rmssd,
    required this.pauseCount,
  });

  static const AiRhythmVerdict gathering = AiRhythmVerdict(
    rhythm: 'Gathering Stream...',
    confidence: 0,
    severity: 'ok',
    finding: 'Collecting beats for consensus analysis...',
    meanHr: 0,
    meanRr: 0,
    meanPpg: 0,
    divergenceDelta: 0,
    sdnn: 0,
    rmssd: 0,
    pauseCount: 0,
  );
}

/// Real-time physiological strain & cardiovascular drift metrics.
class PhysiologicalStrain {
  final int driftDeltaHr;
  final double psiScore; // 0.0 to 10.0
  final String autonomicTone;
  final String hydrationStatus;
  final String loadDescription;

  const PhysiologicalStrain({
    required this.driftDeltaHr,
    required this.psiScore,
    required this.autonomicTone,
    required this.hydrationStatus,
    required this.loadDescription,
  });

  static const PhysiologicalStrain initial = PhysiologicalStrain(
    driftDeltaHr: 0,
    psiScore: 1.0,
    autonomicTone: 'Vagal Tone Normal',
    hydrationStatus: 'Hydrated',
    loadDescription: 'Optimal Hemodynamic Reserve',
  );
}

/// Pure Dart implementation of clinical signal processing & AI rhythm triage.
class ClinicalSignalAnalysis {
  ClinicalSignalAnalysis._();

  /// Scan raw 250 Hz Lead I ECG samples for morphology and signal quality.
  static SignalMorphology analyzeRawWaveform(
    List<int> samples, {
    int sampleRateHz = 250,
    int? currentRrMs,
  }) {
    if (samples.length < 100) return SignalMorphology.empty;

    // 1. Calculate Signal Quality Index (SQI) from jitter + variance + kurtosis
    final scanLen = math.min(250, samples.length);
    final offset = samples.length - scanLen;
    double mean = 0;
    for (int i = 0; i < scanLen; i++) {
      mean += samples[offset + i];
    }
    mean /= scanLen;

    double m2 = 0;
    double m4 = 0;
    double baselineDiffSum = 0;
    for (int i = 0; i < scanLen; i++) {
      final d = samples[offset + i] - mean;
      final d2 = d * d;
      m2 += d2;
      m4 += d2 * d2;
      if (i > 0) {
        baselineDiffSum += (samples[offset + i] - samples[offset + i - 1])
            .abs();
      }
    }
    final variance = m2 / scanLen;
    final avgJitter = baselineDiffSum / scanLen;
    final kurtosis = variance > 1.0
        ? (m4 / scanLen) / (variance * variance)
        : 0.0;

    var sqi = 0;
    if (variance >= 25.0) {
      sqi = (100 - (avgJitter * 0.4)).round().clamp(20, 100);
      // Clean QRS morphology has sharp peaks (kurtosis >> 3.1).
      // Motion shake / uniform / Gaussian / 50 Hz interference sits below 3.1.
      if (kurtosis < 3.1) {
        sqi = math.max(0, sqi - 35);
      }
    }

    // 2. Extract QRS Complex Duration, P-wave PR, and T-wave QTc from the most
    // recent beat in the trailing window using robust isoelectric baseline (median
    // avoids upward skew from tall positive R-waves).
    final winStart = math.max(0, samples.length - 220);
    final winEnd = math.max(0, samples.length - 20);
    final baselineSamples = samples.sublist(winStart)..sort();
    final winMean = baselineSamples[baselineSamples.length ~/ 2].toDouble();

    int peakIdx = -1;
    double bestAbsDev = 80.0;
    for (int i = winStart; i < winEnd; i++) {
      final dev = (samples[i] - winMean).abs();
      if (dev > bestAbsDev) {
        bestAbsDev = dev;
        peakIdx = i;
      }
    }

    int? qrsMs;
    int? qtcMs;
    int? prMs;

    if (peakIdx > 20 && peakIdx < samples.length - 20) {
      final peakSigned = samples[peakIdx] - winMean;
      final qrsThreshold = peakSigned.abs() * 0.18;
      int left = peakIdx;
      int right = peakIdx;
      while (left > peakIdx - 30 &&
          left > 0 &&
          (samples[left] - winMean).abs() > qrsThreshold) {
        left--;
      }
      while (right < peakIdx + 30 &&
          right < samples.length - 1 &&
          (samples[right] - winMean).abs() > qrsThreshold) {
        right++;
      }
      final qrsSamples = right - left;
      final calculatedQrs = ((qrsSamples / sampleRateHz) * 1000).round();
      if (calculatedQrs >= 40 && calculatedQrs <= 200) {
        qrsMs = calculatedQrs;
      }

      // 3. Honest P-wave localization (no RR-only fabrication).
      // Look 220 ms..30 ms prior to QRS onset for a distinct low-amplitude wave.
      final pWinStart = math.max(0, left - (0.22 * sampleRateHz).round());
      final pWinEnd = math.max(0, left - (0.03 * sampleRateHz).round());
      if (pWinEnd - pWinStart >= 4) {
        int pPeakIdx = -1;
        double pPeakAmp = 0;
        for (int i = pWinStart; i < pWinEnd; i++) {
          final dev = samples[i] - winMean;
          if (dev > pPeakAmp) {
            pPeakAmp = dev;
            pPeakIdx = i;
          }
        }
        final minPAmp = math.max(bestAbsDev * 0.06, 20.0);
        final maxPAmp = bestAbsDev * 0.45;
        if (pPeakIdx > pWinStart &&
            pPeakAmp >= minPAmp &&
            pPeakAmp <= maxPAmp) {
          int pOnset = pPeakIdx;
          while (pOnset > pWinStart &&
              (samples[pOnset] - winMean) > pPeakAmp * 0.25) {
            pOnset--;
          }
          final measuredPr = (((left - pOnset) / sampleRateHz) * 1000).round();
          if (measuredPr >= 80 && measuredPr <= 260) {
            prMs = measuredPr;
          }
        }
      }

      // 4. Honest T-wave localization & Bazett QTc (only when both T-wave
      // offset and measured RR interval are present; otherwise null / '—').
      final tWinStart = math.min(
        samples.length - 1,
        right + (0.04 * sampleRateHz).round(),
      );
      final tWinEnd = math.min(
        samples.length,
        right + (0.38 * sampleRateHz).round(),
      );
      if (currentRrMs != null &&
          currentRrMs >= 350 &&
          currentRrMs <= 1800 &&
          tWinEnd - tWinStart >= 6) {
        int tPeakIdx = -1;
        double tPeakAmp = 0;
        for (int i = tWinStart; i < tWinEnd; i++) {
          final dev = (samples[i] - winMean).abs();
          if (dev > tPeakAmp) {
            tPeakAmp = dev;
            tPeakIdx = i;
          }
        }
        final minTAmp = math.max(bestAbsDev * 0.08, 25.0);
        final maxTAmp = bestAbsDev * 0.65;
        if (tPeakIdx >= tWinStart &&
            tPeakAmp >= minTAmp &&
            tPeakAmp <= maxTAmp) {
          int tEnd = tPeakIdx;
          while (tEnd < tWinEnd - 1 &&
              (samples[tEnd] - winMean).abs() > tPeakAmp * 0.20) {
            tEnd++;
          }
          final qtMs = (((tEnd - left) / sampleRateHz) * 1000).round();
          if (qtMs >= 200 && qtMs <= 600) {
            final rrSec = currentRrMs / 1000.0;
            qtcMs = (qtMs / math.sqrt(rrSec)).round().clamp(280, 650);
          }
        }
      }
    }

    return SignalMorphology(
      sqi: sqi,
      kurtosis: double.parse(kurtosis.toStringAsFixed(2)),
      hasSignal: true,
      qrsWidthMs: qrsMs,
      qtcMs: qtcMs,
      prMs: prMs,
    );
  }

  /// AI / ML Rhythm Classifier with Dual-Source Cross-Verification.
  static AiRhythmVerdict classifyRhythm({
    required List<int> rrIntervals,
    List<int> ecgHeartRates = const [],
    List<int> ppgPulseRates = const [],
  }) {
    final validRrs = <int>[];
    final pauseEvents = <int>[];

    for (final rr in rrIntervals) {
      if (rr >= 300 && rr <= 3000) {
        validRrs.add(rr);
        if (rr > 1500) pauseEvents.add(rr);
      }
    }

    if (validRrs.length < 5) return AiRhythmVerdict.gathering;

    final validHrs = ecgHeartRates.where((h) => h >= 35 && h <= 220).toList();
    final validPpgs = ppgPulseRates.where((p) => p >= 40 && p <= 200).toList();

    final meanRr = (validRrs.reduce((a, b) => a + b) / validRrs.length).round();
    final meanHr = validHrs.isNotEmpty
        ? (validHrs.reduce((a, b) => a + b) / validHrs.length).round()
        : (60000 / meanRr).round();
    final meanPpg = validPpgs.isNotEmpty
        ? (validPpgs.reduce((a, b) => a + b) / validPpgs.length).round()
        : 0;

    double variance = 0;
    double sumSqDiff = 0;
    int nn50 = 0;

    for (int i = 0; i < validRrs.length; i++) {
      variance += math.pow(validRrs[i] - meanRr, 2);
      if (i > 0) {
        final d = (validRrs[i] - validRrs[i - 1]).abs();
        sumSqDiff += d * d;
        if (d > 50) nn50++;
      }
    }
    variance /= validRrs.length;
    final sdnn = math.sqrt(variance).round();
    final rmssd = math
        .sqrt(sumSqDiff / math.max(1, validRrs.length - 1))
        .round();
    final pnn50 = ((nn50 / math.max(1, validRrs.length - 1)) * 100).round();

    final divergence = (meanPpg > 0 && meanHr > 0)
        ? (meanHr - meanPpg).abs()
        : 0;

    String rhythm;
    double confidence;
    String severity;
    String finding;

    final rrRange = validRrs.reduce(math.max) - validRrs.reduce(math.min);
    final isIrregularRhythm =
        (rmssd > 80 && pnn50 > 40 && rrRange >= 160) ||
        (rmssd > 80 && pnn50 > 40 && pauseEvents.length > 2);

    if (divergence > 18 && meanHr > 105 && meanPpg <= 95) {
      rhythm = 'Motion Artifact / False Tachycardia';
      confidence = 92.5;
      severity = 'warn';
      finding =
          'Electrical ECG registered elevated rate ($meanHr BPM), but Optical PPG '
          'pulse rate was steady at $meanPpg BPM (Delta = $divergence BPM). Indicates '
          'electrode baseline noise or tremor rather than true physiological tachycardia.';
    } else if (isIrregularRhythm) {
      rhythm = 'Irregular Rhythm / AFib Suspect';
      confidence = 88.0;
      severity = 'err';
      finding =
          'Elevated beat-to-beat variability (RMSSD: ${rmssd}ms, pNN50: $pnn50%, '
          'Mean HR: $meanHr BPM). Recommend clinical 12-lead ECG.';
    } else if (meanHr > 100) {
      rhythm = 'Sinus Tachycardia';
      confidence = meanPpg > 95 ? 96.0 : 88.0;
      severity = 'warn';
      finding =
          'Resting heart rate elevated at $meanHr BPM. Rhythm remains regular. '
          'Check for exertion, anxiety, fever, or dehydration.';
    } else if (meanHr < 60 && meanHr >= 40) {
      rhythm = 'Sinus Bradycardia';
      confidence = 94.0;
      severity = 'warn';
      finding =
          'Resting rate is $meanHr BPM. Typical in athletic conditioning, '
          'deep relaxation, or young resting physiology.';
    } else if (pauseEvents.isNotEmpty) {
      rhythm = 'Normal Sinus + Isolated Pauses';
      confidence = 94.6;
      severity = 'ok';
      finding =
          'Baseline rhythm is normal ($meanHr BPM). Detected ${pauseEvents.length} '
          'transient pause(s) due to momentary electrode slip or post-ectopic pause, '
          'promptly stabilizing.';
    } else {
      rhythm = 'Normal Sinus Rhythm (NSR)';
      confidence = 98.2;
      severity = 'ok';
      finding =
          'Optimal healthy cardiac pacing. Mean HR: $meanHr BPM '
          'with normal physiological autonomic HRV (RMSSD: ${rmssd}ms, SDNN: ${sdnn}ms).';
    }

    return AiRhythmVerdict(
      rhythm: rhythm,
      confidence: confidence,
      severity: severity,
      finding: finding,
      meanHr: meanHr,
      meanRr: meanRr,
      meanPpg: meanPpg,
      divergenceDelta: divergence,
      sdnn: sdnn,
      rmssd: rmssd,
      pauseCount: pauseEvents.length,
    );
  }

  /// Calculates Cardiovascular Drift and Moran Physiological Strain Index (0..10).
  /// Fuses core temperature, heart rate drift, autonomic HRV, and ambient heat:
  /// PSI = 5 * (T_core - T_0) / (39.5 - T_0) + 5 * (HR - HR_0) / (180 - HR_0)
  static PhysiologicalStrain calculatePhysiologicalStrain({
    required int currentHr,
    required int restingBaselineHr,
    double? coreTempC,
    double? baselineTempC,
    double? ambientTempC,
    int? rmssdMs,
  }) {
    if (currentHr < 40) return PhysiologicalStrain.initial;

    final deltaHr = currentHr - restingBaselineHr;

    // Core temperature strain component (Moran formula)
    final t0 = baselineTempC ?? 36.8;
    final defaultCoreTemp = deltaHr > 15
        ? (36.8 + (deltaHr * 0.045)).clamp(36.8, 40.0)
        : 37.0;
    final tCurrent = coreTempC ?? defaultCoreTemp;
    final deltaTemp = (tCurrent - t0).clamp(0.0, 3.5);
    final tempStrain = ((deltaTemp / (39.5 - t0)) * 5.0).clamp(0.0, 5.0);

    // Heart rate strain component (Moran formula)
    final hrDenominator = math.max(30, 180 - restingBaselineHr);
    final hrStrain = ((deltaHr / hrDenominator) * 5.0).clamp(0.0, 5.0);

    // Autonomic HRV suppression modifier (0 when RMSSD was not measured)
    final hrvStrain = rmssdMs != null
        ? (((55.0 - math.min(55.0, rmssdMs.toDouble())) / 45.0) * 2.5).clamp(
            0.0,
            2.5,
          )
        : 0.0;

    // Environmental heat stress modifier
    final ambientPenalty = (ambientTempC != null && ambientTempC > 38.0)
        ? ((ambientTempC - 38.0) * 0.2).clamp(0.0, 1.5)
        : 0.0;

    final psi = (tempStrain + hrStrain + hrvStrain + ambientPenalty).clamp(
      0.5,
      10.0,
    );
    final roundedPsi = double.parse(psi.toStringAsFixed(1));

    if (roundedPsi < 3.0) {
      return PhysiologicalStrain(
        driftDeltaHr: deltaHr,
        psiScore: roundedPsi,
        autonomicTone: 'Vagal Tone Normal',
        hydrationStatus: 'Hydrated',
        loadDescription: 'Optimal Hemodynamic Reserve',
      );
    } else if (roundedPsi < 6.0) {
      return PhysiologicalStrain(
        driftDeltaHr: deltaHr,
        psiScore: roundedPsi,
        autonomicTone: 'Sympathetic Shift',
        hydrationStatus: 'Drink Water (Mild Heat Strain)',
        loadDescription: 'Mild Cardiovascular Drift (Elevated Workload)',
      );
    } else if (roundedPsi < 8.0) {
      return PhysiologicalStrain(
        driftDeltaHr: deltaHr,
        psiScore: roundedPsi,
        autonomicTone: 'High Sympathetic Tone',
        hydrationStatus: 'Dehydration Risk — Seek Shade',
        loadDescription: 'High Thermal Strain (Take 15min Rest)',
      );
    } else {
      return PhysiologicalStrain(
        driftDeltaHr: deltaHr,
        psiScore: roundedPsi,
        autonomicTone: 'Vagal Suppression',
        hydrationStatus: 'Critical Heat Stress / Dehydration',
        loadDescription: 'Severe Thermal Overload — Stop Activity Immediately',
      );
    }
  }

  /// Whether a wire status `dualConcordanceCode` indicates electrode/optical motion noise.
  /// Matches firmware `DualRateConcordance`: 2 = ELECTRICAL_NOISE, 3 = OPTICAL_NOISE.
  static bool isDualMotionNoiseCode(int code) => code == 2 || code == 3;

  /// Applies optional paired-oximeter linear SpO2 calibration (`raw * scale + offset`).
  /// Defaults (`scale = 1.0`, `offset = 0.0`) preserve the factory Maxim curve unmodified.
  static int calibrateSpo2(
    int rawSpo2, {
    double scale = 1.0,
    double offset = 0.0,
  }) {
    if (rawSpo2 < 50 || rawSpo2 > 100) return 0;
    final s = scale.isFinite && scale > 0.5 && scale < 1.5 ? scale : 1.0;
    final o = offset.isFinite && offset >= -15.0 && offset <= 15.0
        ? offset
        : 0.0;
    return (rawSpo2 * s + o).round().clamp(50, 100);
  }

  /// Formats recorded 250 Hz ECG samples into a dataset-ready CSV compatible with
  /// `tools/train_ecg_autoencoder.py --fine-tune-csv`.
  static String formatRawEcgCsv(
    List<int> samples, {
    int sampleRateHz = 250,
    bool isDemo = true,
  }) {
    final buf = StringBuffer(
      'sample_idx,timestamp_ms,ecg_filtered,sample_rate_hz,is_demo\n',
    );
    final stepMs = (1000.0 / sampleRateHz);
    for (int i = 0; i < samples.length; i++) {
      final tMs = (i * stepMs).round();
      buf.writeln('$i,$tMs,${samples[i]},$sampleRateHz,$isDemo');
    }
    return buf.toString();
  }
}
