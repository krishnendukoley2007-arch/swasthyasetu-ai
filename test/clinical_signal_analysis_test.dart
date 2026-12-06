import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:swasthyasetu_ai/domain/rules/clinical_signal_analysis.dart';

void main() {
  group('ClinicalSignalAnalysis.analyzeRawWaveform', () {
    test('returns empty morphology for insufficient samples', () {
      final res = ClinicalSignalAnalysis.analyzeRawWaveform(const [1, 2, 3]);
      expect(res.sqi, 0);
      expect(res.qrsWidthMs, isNull);
      expect(res.qtcMs, isNull);
    });

    test(
      'extracts SQI and measures QRS complex from realistic 250 Hz signal',
      () {
        // Create a 250-sample buffer with baseline and a prominent QRS spike
        final samples = List<int>.filled(250, 20);
        // Insert an R-peak at sample 180 (peak 800, width ~20 samples = 80ms)
        for (int i = 170; i <= 190; i++) {
          samples[i] = (800 - (i - 180).abs() * 70).clamp(0, 800);
        }

        final morph = ClinicalSignalAnalysis.analyzeRawWaveform(
          samples,
          sampleRateHz: 250,
        );
        expect(morph.sqi, greaterThanOrEqualTo(50));
        expect(morph.kurtosis, greaterThan(3.1));
        expect(morph.hasNoiseWarning, isFalse);
        expect(morph.qrsWidthMs, isNotNull);
        expect(morph.qrsWidthMs, inInclusiveRange(40, 160));
        // Spike-only signal without P or T waves must not fabricate PR/QTc
        expect(morph.prMs, isNull);
        expect(morph.qtcMs, isNull);
      },
    );

    test(
      'measures P-wave PR and T-wave QTc from full P-QRS-T complex on 2048 ADC baseline',
      () {
        // 250 Hz full P-QRS-T beat around 2048 ADC baseline:
        // P peak @ t=122, R peak @ t=162 (16 ms std), T peak @ t=222.
        final samples = List<int>.generate(300, (i) {
          final p = 180.0 * math.exp(-math.pow(i - 122, 2) / (2 * 4.5 * 4.5));
          final q = -140.0 * math.exp(-math.pow(i - 154, 2) / (2 * 2.0 * 2.0));
          final r = 1400.0 * math.exp(-math.pow(i - 162, 2) / (2 * 4.0 * 4.0));
          final s = -180.0 * math.exp(-math.pow(i - 170, 2) / (2 * 2.2 * 2.2));
          final tw =
              340.0 * math.exp(-math.pow(i - 222, 2) / (2 * 10.0 * 10.0));
          return (2048 + p + q + r + s + tw).round();
        });

        final morph = ClinicalSignalAnalysis.analyzeRawWaveform(
          samples,
          sampleRateHz: 250,
          currentRrMs: 800,
        );
        expect(morph.qrsWidthMs, inInclusiveRange(40, 140));
        expect(morph.prMs, isNotNull);
        expect(morph.prMs, inInclusiveRange(100, 220));
        expect(morph.qtcMs, isNotNull);
        expect(morph.qtcMs, inInclusiveRange(280, 480));
      },
    );

    test('assigns zero SQI to flatline leads-off trace', () {
      final flat = List<int>.filled(250, 2048);
      final morph = ClinicalSignalAnalysis.analyzeRawWaveform(flat);
      expect(morph.sqi, equals(0));
    });

    test(
      'penalizes uniform/Gaussian random motion noise via kurtosis gate',
      () {
        final rng = math.Random(17);
        final noisy = List<int>.generate(250, (_) => 1600 + rng.nextInt(900));
        final morph = ClinicalSignalAnalysis.analyzeRawWaveform(noisy);
        expect(morph.kurtosis, lessThan(3.1));
        expect(morph.sqi, lessThan(55));
        expect(morph.hasNoiseWarning, isTrue);
      },
    );
  });

  group('ClinicalSignalAnalysis calibration, concordance & CSV export', () {
    test('calibrateSpo2 keeps factory values unmodified by default', () {
      expect(ClinicalSignalAnalysis.calibrateSpo2(97), equals(97));
      expect(ClinicalSignalAnalysis.calibrateSpo2(0), equals(0));
      expect(
        ClinicalSignalAnalysis.calibrateSpo2(94, scale: 1.02, offset: 1.5),
        equals(97),
      );
    });

    test('isDualMotionNoiseCode matches firmware Electrical/Optical noise', () {
      expect(ClinicalSignalAnalysis.isDualMotionNoiseCode(1), isFalse);
      expect(ClinicalSignalAnalysis.isDualMotionNoiseCode(2), isTrue);
      expect(ClinicalSignalAnalysis.isDualMotionNoiseCode(3), isTrue);
      expect(ClinicalSignalAnalysis.isDualMotionNoiseCode(4), isFalse);
    });

    test('formatRawEcgCsv emits dataset-compatible 250 Hz header and rows', () {
      final csv = ClinicalSignalAnalysis.formatRawEcgCsv(const [
        2048,
        2150,
      ], isDemo: false);
      expect(
        csv,
        startsWith(
          'sample_idx,timestamp_ms,ecg_filtered,sample_rate_hz,is_demo',
        ),
      );
      expect(csv, contains('0,0,2048,250,false'));
      expect(csv, contains('1,4,2150,250,false'));
    });
  });

  group('ClinicalSignalAnalysis.classifyRhythm', () {
    test('returns gathering when fewer than 5 RR intervals', () {
      final res = ClinicalSignalAnalysis.classifyRhythm(
        rrIntervals: [800, 810],
      );
      expect(res.rhythm, 'Gathering Stream...');
      expect(res.confidence, 0);
    });

    test('classifies Normal Sinus Rhythm (NSR) for regular intervals', () {
      final rrs = [750, 755, 748, 752, 750, 754, 751, 749];
      final res = ClinicalSignalAnalysis.classifyRhythm(
        rrIntervals: rrs,
        ecgHeartRates: [80, 80, 80],
        ppgPulseRates: [80, 80, 80],
      );
      expect(res.rhythm, contains('Normal Sinus Rhythm'));
      expect(res.severity, 'ok');
      expect(res.confidence, greaterThan(90));
    });

    test('detects Sinus Tachycardia when rate exceeds 100 BPM', () {
      final rrs = [540, 545, 538, 542, 540, 544];
      final res = ClinicalSignalAnalysis.classifyRhythm(
        rrIntervals: rrs,
        ecgHeartRates: [110, 111, 110],
        ppgPulseRates: [110, 110],
      );
      expect(res.rhythm, 'Sinus Tachycardia');
      expect(res.severity, 'warn');
    });

    test('detects Sinus Bradycardia when rate is below 60 BPM', () {
      final rrs = [1150, 1160, 1140, 1155, 1150];
      final res = ClinicalSignalAnalysis.classifyRhythm(
        rrIntervals: rrs,
        ecgHeartRates: [52, 52, 51],
        ppgPulseRates: [52, 52],
      );
      expect(res.rhythm, 'Sinus Bradycardia');
      expect(res.severity, 'warn');
    });

    test(
      'detects Motion Artifact when electrical HR diverges > 18 BPM from optical PPG',
      () {
        final rrs = [500, 490, 510, 495, 505];
        final res = ClinicalSignalAnalysis.classifyRhythm(
          rrIntervals: rrs,
          ecgHeartRates: [122, 120, 125], // ECG spiked
          ppgPulseRates: [76, 75, 77], // Optical PPG steady
        );
        expect(res.rhythm, contains('Motion Artifact'));
        expect(res.severity, 'warn');
        expect(res.finding, contains('Delta = 46 BPM'));
      },
    );

    test(
      'flags Irregular Rhythm / AFib Suspect even when mean rate exceeds 100 BPM',
      () {
        final rrs = [450, 720, 480, 790, 510, 740];
        final res = ClinicalSignalAnalysis.classifyRhythm(
          rrIntervals: rrs,
          ecgHeartRates: [115, 118, 120],
          ppgPulseRates: [114, 117, 119],
        );
        expect(res.rhythm, contains('AFib'));
        expect(res.severity, 'err');
      },
    );
  });

  group('ClinicalSignalAnalysis.calculatePhysiologicalStrain', () {
    test('reports low strain under normal resting conditions', () {
      final strain = ClinicalSignalAnalysis.calculatePhysiologicalStrain(
        currentHr: 72,
        restingBaselineHr: 72,
        rmssdMs: 45,
      );
      expect(strain.driftDeltaHr, 0);
      expect(strain.psiScore, lessThan(3.5));
      expect(strain.hydrationStatus, 'Hydrated');
      expect(strain.autonomicTone, contains('Normal'));
    });

    test(
      'reports elevated strain under thermal load / cardiovascular drift',
      () {
        final strain = ClinicalSignalAnalysis.calculatePhysiologicalStrain(
          currentHr: 105,
          restingBaselineHr: 70,
          rmssdMs: 18,
        );
        expect(strain.driftDeltaHr, 35);
        expect(strain.psiScore, greaterThanOrEqualTo(6.5));
        expect(strain.hydrationStatus, contains('Dehydration'));
      },
    );
  });
}
