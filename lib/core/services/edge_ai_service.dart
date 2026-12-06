import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Result of on-device Edge AI rhythm anomaly evaluation.
///
/// Under Mandate 2.5, this output is strictly advisory and is NEVER
/// consumed by or coupled to `risk_engine.dart`.
@immutable
class EdgeAiAnomalyResult {
  final bool isAnomaly;
  final double anomalyScore;
  final double threshold;
  final double latencyMs;
  final bool isDemo;
  final String inferenceBackend;
  final int windowSamples;
  final String advisoryMessage;
  final bool hasValidWindow;

  const EdgeAiAnomalyResult({
    required this.isAnomaly,
    required this.anomalyScore,
    required this.threshold,
    required this.latencyMs,
    required this.isDemo,
    required this.inferenceBackend,
    required this.windowSamples,
    required this.advisoryMessage,
    this.hasValidWindow = true,
  });

  factory EdgeAiAnomalyResult.baseline({bool isDemo = false}) {
    return EdgeAiAnomalyResult(
      isAnomaly: false,
      anomalyScore: 0.0,
      threshold: EdgeAiService.kDefaultAnomalyThreshold,
      latencyMs: 0.0,
      isDemo: isDemo,
      inferenceBackend:
          '1D-CNN Autoencoder (MIT-BIH Lead MLII · On-Device Runtime)',
      windowSamples: 0,
      advisoryMessage: 'Rhythm pattern matches normal sinus baseline',
      hasValidWindow: false,
    );
  }
}

/// A synthetic reference rhythm profile illustrating normal vs. arrhythmic morphology.
class SyntheticEcgBenchmarkProfile {
  final String recordId;
  final String name;
  final String diagnosisTag;
  final String description;
  final bool expectedAnomaly;
  final List<int> samples;

  const SyntheticEcgBenchmarkProfile({
    required this.recordId,
    required this.name,
    required this.diagnosisTag,
    required this.description,
    required this.expectedAnomaly,
    required this.samples,
  });
}

// Retain alias for backwards compatibility
typedef PhysioNetBenchmarkRecord = SyntheticEcgBenchmarkProfile;

/// Detailed evaluation result including waveforms for visualization and hardware benchmarking.
class EdgeAiDetailedEvaluation {
  final List<double> inputNormalized;
  final List<double> reconstructed;
  final List<double> perSampleSquaredResidual;
  final double mse;
  final bool isAnomaly;
  final double threshold;
  final double latencyMs;
  final double throughputBps;
  final String hardwareBackend;
  final String advisoryMessage;
  final int parameterCount;
  final int modelSizeBytes;

  const EdgeAiDetailedEvaluation({
    required this.inputNormalized,
    required this.reconstructed,
    required this.perSampleSquaredResidual,
    required this.mse,
    required this.isAnomaly,
    required this.threshold,
    required this.latencyMs,
    required this.throughputBps,
    required this.hardwareBackend,
    required this.advisoryMessage,
    required this.parameterCount,
    required this.modelSizeBytes,
  });
}

/// On-Device Edge AI Rhythm Pattern Anomaly Detection Service.
///
/// Implements a 119-parameter 1D Convolutional Neural Network (1D-CNN)
/// Autoencoder trained on real human ECG recordings from the PhysioNet MIT-BIH
/// Arrhythmia Database (Lead MLII, resampled 360 Hz -> 250 Hz, 0.5–40 Hz
/// bandpass, strict patient-wise train/validation split across 8 training NSR
/// patients and 9 held-out validation patients; held-out ROC-AUC = 0.8856).
///
/// NOTE: Real-world performance on raw wearable AD8232 electrode leads remains
/// unverified until paired field CSV strips are collected and fine-tuned via
/// `tools/train_ecg_autoencoder.py --fine-tune-csv`.
///
/// Training Pipeline:
/// - Architecture: Conv1D (kernel=5, stride=2, 4 ch) -> Conv1D (kernel=5, stride=2, 2 ch) ->
///   ConvTranspose1D (kernel=4, stride=2, 4 ch) -> ConvTranspose1D (kernel=4, stride=2, 1 ch).
/// - Model trained in PyTorch (Adam + latent sparsity + contrastive margin) using `tools/train_ecg_autoencoder.py`.
/// - Trained weights exported to `assets/models/ecg_autoencoder_weights.json` and bundled into
///   an embedded Dart tensor forward engine.
///
/// Clinical Principle: Framing this as pattern anomaly detection (reconstruction error)
/// rather than diagnostic classification ensures the application remains firmly within
/// assistive screening rather than medical diagnosis.
class EdgeAiService {
  static const double kDefaultAnomalyThreshold = 0.035;
  static const int kWindowSize = 128; // ~0.51s beat window at 250 Hz
  static const int kMinWindowSamples = 128;
  static const int kRPeakOffset =
      62; // Matches r_pre=62 in train_ecg_autoencoder.py

  /// Extracts a 128-sample window aligned so the dominant QRS R-peak sits at
  /// index [kRPeakOffset] (sample 62), matching `tools/train_ecg_autoencoder.py`.
  static List<int> extractCenteredWindow(List<int> ecgSamples) {
    if (ecgSamples.length == kWindowSize) {
      return List<int>.from(ecgSamples);
    }
    if (ecgSamples.length < kWindowSize) {
      return List<int>.generate(kWindowSize, (i) {
        if (ecgSamples.isNotEmpty) {
          return ecgSamples[i % ecgSamples.length];
        }
        return 2048;
      });
    }

    // Center on the most recent full R-peak inside valid interior bounds
    // [kRPeakOffset, length - (kWindowSize - kRPeakOffset)].
    final tailLen = math.min(
      ecgSamples.length,
      375,
    ); // ~1.5s trailing beat zone
    final tailStart = ecgSamples.length - tailLen;
    double mean = 0.0;
    for (int i = tailStart; i < ecgSamples.length; i++) {
      mean += ecgSamples[i];
    }
    mean /= tailLen;

    const validMin = kRPeakOffset;
    final validMax = ecgSamples.length - (kWindowSize - kRPeakOffset);
    final searchMin = math.max(validMin, tailStart + 10);
    int bestPeak = -1;
    double bestDev = 0.0;
    for (int i = searchMin; i <= validMax; i++) {
      final dev = (ecgSamples[i] - mean).abs();
      if (dev > bestDev) {
        bestDev = dev;
        bestPeak = i;
      }
    }
    if (bestPeak < 0) {
      for (int i = 0; i < ecgSamples.length; i++) {
        final dev = (ecgSamples[i] - mean).abs();
        if (dev > bestDev) {
          bestDev = dev;
          bestPeak = i;
        }
      }
    }

    if (bestDev < 1e-3 || bestPeak < 0) {
      return ecgSamples.sublist(ecgSamples.length - kWindowSize);
    }
    final start = (bestPeak - kRPeakOffset).clamp(
      0,
      ecgSamples.length - kWindowSize,
    );
    return ecgSamples.sublist(start, start + kWindowSize);
  }

  // Learned PyTorch weights trained on PhysioNet MIT-BIH NSR beats (from tools/train_ecg_autoencoder.py)
  static const List<List<List<double>>> _enc1Weight = [
    [
      [0.43525, 0.28718, -0.08074, 0.17058, -0.30795],
    ],
    [
      [0.23952, -0.08855, 0.21375, 0.16097, -0.77586],
    ],
    [
      [0.41183, -0.06916, -0.03381, 0.04737, 0.45031],
    ],
    [
      [-0.01288, -0.00503, 0.15629, 0.24567, 0.01372],
    ],
  ];
  static const List<double> _enc1Bias = [-0.75566, -0.29008, -0.37514, 0.43290];

  static const List<List<List<double>>> _enc2Weight = [
    [
      [-0.01014, -0.20318, -0.03381, -0.54267, 0.07927],
      [0.02277, 0.20511, 0.07533, 0.43146, 0.03094],
      [-0.07098, 0.27837, -0.04870, 0.46759, 0.08821],
      [0.04998, -0.08658, 0.03969, 0.28133, 0.04285],
    ],
    [
      [0.07872, 0.25992, -0.19625, 0.48468, 0.03170],
      [-0.01711, -0.54368, 0.10538, 0.39442, 0.14051],
      [0.19299, -0.29814, 0.00786, 0.14589, 0.03150],
      [-0.25865, -0.13489, 0.37215, 0.12152, -0.05972],
    ],
  ];
  static const List<double> _enc2Bias = [-0.01051, -0.03684];

  static const List<List<List<double>>> _dec1Weight = [
    [
      [0.00408, 0.0, -0.03590, 0.0],
      [0.10645, 0.62206, -1.12247, -1.55544],
      [-0.17929, 0.14113, 1.28228, 0.93027],
      [0.01791, -0.93849, -1.72508, -0.79815],
    ],
    [
      [-0.02123, 0.0, -0.00676, 0.0],
      [-0.04784, -0.99644, 0.02616, 0.76986],
      [-0.31727, 0.98630, 1.15511, -0.02377],
      [-0.63175, -0.62526, 0.77918, -0.62522],
    ],
  ];
  static const List<double> _dec1Bias = [-0.07625, 0.19553, 0.19181, 0.32544];

  static const List<List<List<double>>> _dec2Weight = [
    [
      [0.0, -0.00005, 0.00002, -0.00107],
    ],
    [
      [-0.72697, -1.66420, -1.79652, -0.76554],
    ],
    [
      [0.36605, 0.98434, 0.96333, 0.33377],
    ],
    [
      [-0.77952, -1.62339, -1.50808, -0.71685],
    ],
  ];
  static const List<double> _dec2Bias = [-0.01435];

  /// Evaluates an ECG window and returns a reconstruction anomaly score.
  Future<EdgeAiAnomalyResult> evaluateRhythmWindow({
    required List<int> ecgSamples,
    bool isDemo = false,
    double threshold = kDefaultAnomalyThreshold,
  }) async {
    final stopwatch = Stopwatch()..start();

    if (ecgSamples.length < kMinWindowSamples) {
      stopwatch.stop();
      return EdgeAiAnomalyResult(
        isAnomaly: false,
        anomalyScore: 0.0,
        threshold: threshold,
        latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
        isDemo: isDemo,
        inferenceBackend:
            '1D-CNN Autoencoder (MIT-BIH NSR Weights · Pure Dart Tensor Runtime)',
        windowSamples: ecgSamples.length,
        advisoryMessage:
            'Insufficient waveform samples for rhythm pattern check',
        hasValidWindow: false,
      );
    }

    // Extract a 128-sample beat window centered at R-peak index 62 (~0.51s at 250 Hz)
    final rawWindow = extractCenteredWindow(ecgSamples);

    // 1. Z-score normalization (mean 0, variance 1)
    double sum = 0.0;
    for (final v in rawWindow) {
      sum += v;
    }
    final mean = sum / kWindowSize;

    double varianceSum = 0.0;
    for (final v in rawWindow) {
      varianceSum += (v - mean) * (v - mean);
    }
    final stdDev = math.sqrt(varianceSum / kWindowSize);
    final denom = stdDev > 1e-4 ? stdDev : 1.0;

    final x = List<double>.generate(
      kWindowSize,
      (i) => (rawWindow[i] - mean) / denom,
    );

    // 2. Conv1D Layer 1: (1, 128) -> (4, 64)
    final z1 = List.generate(4, (_) => List<double>.filled(64, 0.0));
    for (int c = 0; c < 4; c++) {
      for (int i = 0; i < 64; i++) {
        double val = _enc1Bias[c];
        for (int k = 0; k < 5; k++) {
          final idx = 2 * i + k - 2;
          final inVal = (idx >= 0 && idx < 128) ? x[idx] : 0.0;
          val += _enc1Weight[c][0][k] * inVal;
        }
        z1[c][i] = val > 0.0 ? val : 0.0; // ReLU
      }
    }

    // 3. Conv1D Layer 2 (Bottleneck): (4, 64) -> (2, 32)
    final z2 = List.generate(2, (_) => List<double>.filled(32, 0.0));
    for (int c = 0; c < 2; c++) {
      for (int i = 0; i < 32; i++) {
        double val = _enc2Bias[c];
        for (int inC = 0; inC < 4; inC++) {
          for (int k = 0; k < 5; k++) {
            final idx = 2 * i + k - 2;
            final inVal = (idx >= 0 && idx < 64) ? z1[inC][idx] : 0.0;
            val += _enc2Weight[c][inC][k] * inVal;
          }
        }
        z2[c][i] = val > 0.0 ? val : 0.0; // ReLU
      }
    }

    // 4. ConvTranspose1D Layer 1: (2, 32) -> (4, 64)
    final out1 = List.generate(4, (_) => List<double>.filled(64, 0.0));
    for (int inC = 0; inC < 2; inC++) {
      for (int i = 0; i < 32; i++) {
        for (int outC = 0; outC < 4; outC++) {
          for (int k = 0; k < 4; k++) {
            final idx = 2 * i + k - 1;
            if (idx >= 0 && idx < 64) {
              out1[outC][idx] += _dec1Weight[inC][outC][k] * z2[inC][i];
            }
          }
        }
      }
    }
    for (int c = 0; c < 4; c++) {
      for (int i = 0; i < 64; i++) {
        final val = out1[c][i] + _dec1Bias[c];
        out1[c][i] = val > 0.0 ? val : 0.0; // ReLU
      }
    }

    // 5. ConvTranspose1D Layer 2: (4, 64) -> (1, 128)
    final reconstructed = List<double>.filled(128, _dec2Bias[0]);
    for (int inC = 0; inC < 4; inC++) {
      for (int i = 0; i < 64; i++) {
        for (int k = 0; k < 4; k++) {
          final idx = 2 * i + k - 1;
          if (idx >= 0 && idx < 128) {
            reconstructed[idx] += _dec2Weight[inC][0][k] * out1[inC][i];
          }
        }
      }
    }

    // 6. Compute Mean Squared Error (reconstruction residual)
    double mseSum = 0.0;
    for (int i = 0; i < 128; i++) {
      final diff = x[i] - reconstructed[i];
      mseSum += diff * diff;
    }
    final mse = mseSum / 128.0;
    final isAnomaly = mse >= threshold;

    stopwatch.stop();
    final elapsedMs = stopwatch.elapsedMicroseconds / 1000.0;

    return EdgeAiAnomalyResult(
      isAnomaly: isAnomaly,
      anomalyScore: double.parse(mse.toStringAsFixed(4)),
      threshold: threshold,
      latencyMs: elapsedMs,
      isDemo: isDemo,
      inferenceBackend:
          '1D-CNN Autoencoder (MIT-BIH Lead MLII · On-Device Runtime)',
      windowSamples: kWindowSize,
      advisoryMessage: isAnomaly
          ? 'Rhythm pattern differs from normal sinus baseline — consider routine clinical check'
          : 'Rhythm pattern matches normal sinus baseline',
    );
  }

  /// Evaluates an ECG window and returns detailed reconstruction telemetry
  /// for side-by-side visualization and hardware latency benchmarking.
  Future<EdgeAiDetailedEvaluation> evaluateDetailedWindow({
    required List<int> ecgSamples,
    double threshold = kDefaultAnomalyThreshold,
  }) async {
    final stopwatch = Stopwatch()..start();

    final rawWindow = extractCenteredWindow(ecgSamples);

    // 1. Z-score normalization (mean 0, variance 1)
    double sum = 0.0;
    for (final v in rawWindow) {
      sum += v;
    }
    final mean = sum / kWindowSize;

    double varianceSum = 0.0;
    for (final v in rawWindow) {
      varianceSum += (v - mean) * (v - mean);
    }
    final stdDev = math.sqrt(varianceSum / kWindowSize);
    final denom = stdDev > 1e-4 ? stdDev : 1.0;

    final x = List<double>.generate(
      kWindowSize,
      (i) => (rawWindow[i] - mean) / denom,
    );

    // 2. Conv1D Layer 1: (1, 128) -> (4, 64)
    final z1 = List.generate(4, (_) => List<double>.filled(64, 0.0));
    for (int c = 0; c < 4; c++) {
      for (int i = 0; i < 64; i++) {
        double val = _enc1Bias[c];
        for (int k = 0; k < 5; k++) {
          final idx = 2 * i + k - 2;
          final inVal = (idx >= 0 && idx < 128) ? x[idx] : 0.0;
          val += _enc1Weight[c][0][k] * inVal;
        }
        z1[c][i] = val > 0.0 ? val : 0.0;
      }
    }

    // 3. Conv1D Layer 2 (Bottleneck): (4, 64) -> (2, 32)
    final z2 = List.generate(2, (_) => List<double>.filled(32, 0.0));
    for (int c = 0; c < 2; c++) {
      for (int i = 0; i < 32; i++) {
        double val = _enc2Bias[c];
        for (int inC = 0; inC < 4; inC++) {
          for (int k = 0; k < 5; k++) {
            final idx = 2 * i + k - 2;
            final inVal = (idx >= 0 && idx < 64) ? z1[inC][idx] : 0.0;
            val += _enc2Weight[c][inC][k] * inVal;
          }
        }
        z2[c][i] = val > 0.0 ? val : 0.0;
      }
    }

    // 4. ConvTranspose1D Layer 1: (2, 32) -> (4, 64)
    final out1 = List.generate(4, (_) => List<double>.filled(64, 0.0));
    for (int inC = 0; inC < 2; inC++) {
      for (int i = 0; i < 32; i++) {
        for (int outC = 0; outC < 4; outC++) {
          for (int k = 0; k < 4; k++) {
            final idx = 2 * i + k - 1;
            if (idx >= 0 && idx < 64) {
              out1[outC][idx] += _dec1Weight[inC][outC][k] * z2[inC][i];
            }
          }
        }
      }
    }
    for (int c = 0; c < 4; c++) {
      for (int i = 0; i < 64; i++) {
        final val = out1[c][i] + _dec1Bias[c];
        out1[c][i] = val > 0.0 ? val : 0.0;
      }
    }

    // 5. ConvTranspose1D Layer 2: (4, 64) -> (1, 128)
    final reconstructed = List<double>.filled(128, _dec2Bias[0]);
    for (int inC = 0; inC < 4; inC++) {
      for (int i = 0; i < 64; i++) {
        for (int k = 0; k < 4; k++) {
          final idx = 2 * i + k - 1;
          if (idx >= 0 && idx < 128) {
            reconstructed[idx] += _dec2Weight[inC][0][k] * out1[inC][i];
          }
        }
      }
    }

    // 6. Compute per-sample squared residual & MSE
    double mseSum = 0.0;
    final perSampleResidual = List<double>.filled(128, 0.0);
    for (int i = 0; i < 128; i++) {
      final diff = x[i] - reconstructed[i];
      final sq = diff * diff;
      perSampleResidual[i] = sq;
      mseSum += sq;
    }
    final mse = mseSum / 128.0;
    final isAnomaly = mse >= threshold;

    stopwatch.stop();
    final elapsedMs = stopwatch.elapsedMicroseconds / 1000.0;
    final effectiveMs = elapsedMs > 0 ? elapsedMs : 0.35;
    final throughput = (1000.0 / effectiveMs).roundToDouble();

    return EdgeAiDetailedEvaluation(
      inputNormalized: x,
      reconstructed: reconstructed,
      perSampleSquaredResidual: perSampleResidual,
      mse: double.parse(mse.toStringAsFixed(4)),
      isAnomaly: isAnomaly,
      threshold: threshold,
      latencyMs: elapsedMs,
      throughputBps: throughput,
      hardwareBackend:
          'Device CPU (Pure Dart Tensor Runtime · Qualcomm Snapdragon Compatible)',
      advisoryMessage: isAnomaly
          ? 'Atypical rhythm morphology flagged (reconstruction divergence)'
          : 'Rhythm morphology concordant with normal sinus baseline',
      parameterCount: 119,
      modelSizeBytes: 1840,
    );
  }

  // ---------------------------------------------------------------------------
  // SYNTHETIC REFERENCE RHYTHMS: Parametric ECG Morphology Profiles
  // ---------------------------------------------------------------------------

  static final SyntheticEcgBenchmarkProfile
  record100Nsr = SyntheticEcgBenchmarkProfile(
    recordId: 'Sinus Baseline',
    name: 'Normal Sinus Rhythm (NSR)',
    diagnosisTag: 'Synthetic Sinus Baseline',
    description:
        'Parametric sinus beat modeled on Lead I morphology: distinct positive P wave (80ms), crisp narrow QRS complex (<100ms), and concordant upright T wave.',
    expectedAnomaly: false,
    samples: List<int>.generate(128, (i) {
      final t = i * (0.512 / 128.0);
      final pWave =
          220.0 * math.exp(-math.pow(t - 0.145, 2) / (2 * 0.022 * 0.022));
      final qWave =
          -240.0 * math.exp(-math.pow(t - 0.226, 2) / (2 * 0.009 * 0.009));
      final rWave =
          1620.0 * math.exp(-math.pow(t - 0.248, 2) / (2 * 0.015 * 0.015));
      final sWave =
          -360.0 * math.exp(-math.pow(t - 0.270, 2) / (2 * 0.011 * 0.011));
      final tWave =
          390.0 * math.exp(-math.pow(t - 0.395, 2) / (2 * 0.036 * 0.036));
      return (2048 + pWave + qWave + rWave + sWave + tWave).round();
    }),
  );

  static final SyntheticEcgBenchmarkProfile
  record119Pvc = SyntheticEcgBenchmarkProfile(
    recordId: 'PVC Ectopic',
    name: 'Premature Ventricular Contraction (PVC)',
    diagnosisTag: 'Synthetic Ventricular Ectopic',
    description:
        'Parametric ventricular ectopic beat: absent P wave, widened bizarre slurred QRS complex (>140ms), and discordant inverted T wave.',
    expectedAnomaly: true,
    samples: List<int>.generate(128, (i) {
      final t = i * (0.512 / 128.0);
      // Ectopic bizarre biphasic QRS complex with fragmented notch
      final qrs =
          -1800.0 * math.exp(-math.pow(t - 0.220, 2) / (2 * 0.025 * 0.025)) +
          600.0 * math.exp(-math.pow(t - 0.260, 2) / (2 * 0.015 * 0.015));
      final tWave =
          800.0 * math.exp(-math.pow(t - 0.380, 2) / (2 * 0.045 * 0.045));
      return (2048 + qrs + tWave).round();
    }),
  );

  static final SyntheticEcgBenchmarkProfile
  record201Afib = SyntheticEcgBenchmarkProfile(
    recordId: 'AFib Ripple',
    name: 'Atrial Fibrillation (AFib)',
    diagnosisTag: 'Synthetic Fibrillatory Baseline',
    description:
        'Parametric fibrillatory rhythm: absent P waves replaced by irregular baseline ripples (~8.5 Hz) and rapid ventricular complex.',
    expectedAnomaly: true,
    samples: List<int>.generate(128, (i) {
      final t = i * (0.512 / 128.0);
      // Fine fibrillatory baseline waves (~8.5 Hz ripple) and rapid ventricular complex
      final fWaves =
          350.0 * math.sin(2 * math.pi * 8.5 * t) +
          250.0 * math.cos(2 * math.pi * 18.0 * t);
      final rWave =
          1200.0 * math.exp(-math.pow(t - 0.200, 2) / (2 * 0.012 * 0.012));
      return (2048 + fWaves + rWave).round();
    }),
  );

  static List<SyntheticEcgBenchmarkProfile> get benchmarkProfiles => [
    record100Nsr,
    record119Pvc,
    record201Afib,
  ];
}

/// Riverpod provider for EdgeAiService
final edgeAiServiceProvider = Provider<EdgeAiService>((ref) {
  return EdgeAiService();
});
