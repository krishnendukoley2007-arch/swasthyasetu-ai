import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swasthyasetu_ai/core/widgets/index.dart';
import 'package:swasthyasetu_ai/domain/models/device.dart';
import 'package:swasthyasetu_ai/domain/models/health_sample.dart';
import 'package:swasthyasetu_ai/domain/models/patient.dart';
import 'package:swasthyasetu_ai/domain/rules/risk_engine.dart';
import 'package:swasthyasetu_ai/features/dashboard/screens/general_ai_chat_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/symptoms_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/triage_result_screen.dart';
import 'package:swasthyasetu_ai/features/screening/state/screening_draft.dart';
import 'package:swasthyasetu_ai/features/screening/widgets/dual_waveform_sweep_monitor.dart';

import 'support/harness.dart';

void main() {
  group('Waveform monitor & RiskEngine gating', () {
    testWidgets(
      'shows dashes and avoids synthetic 40 BPM clamping when HR=0 live',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: DualWaveformSweepMonitor(
                heartRate: 0,
                spo2: 0,
                isLive: true,
                activeMode: 0,
                fingerOff: true,
                ppgLowSignal: true,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('—'), findsAtLeastNWidgets(2));
        expect(find.text('40'), findsNothing);
      },
    );

    testWidgets(
      'supports live Dual View (activeMode == 0) when real ECG and PPG arrive',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: DualWaveformSweepMonitor(
                heartRate: 76,
                spo2: 98,
                isLive: true,
                activeMode: 0,
                fingerOff: false,
                ppgLowSignal: false,
                leadOff: false,
                rawEcgSamples: [100, 400, -150, 200],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('76'), findsOneWidget);
        expect(find.text('98'), findsOneWidget);
      },
    );

    test('unmeasured ECG does not falsely trigger ecg_irregular penalty', () {
      const sample = HealthSample(
        timestamp: 1000,
        heartRateBpm: 74,
        spo2Percent: 98,
        temperatureC: 36.8,
        ecgSignalQuality: 0.0,
        rPeakDetected: false,
        rrIntervalMs: 0,
        batteryPercent: 100,
        isDemo: false,
      );
      final assessment = RiskEngine.assess(sample: sample, symptoms: const []);
      expect(assessment.ruleIds, isNot(contains(RuleId.ecgIrregular)));
      expect(assessment.score, 0);
      expect(assessment.band, RiskBand.green);
    });
  });

  group('ScreeningDraft & SymptomsScreen continuity', () {
    test('setSymptoms marks saved draft as needing resave', () {
      final ctrl = ScreeningDraftController();
      final patient = Patient.create(
        id: 'PT-TEST-1',
        name: 'Test Patient',
        age: 30,
        sex: 'M',
      );
      ctrl.begin(patient: patient, device: Device.demo());
      ctrl.setSample(HealthSample.demo(heartRateBpm: 76, spo2Percent: 98));
      ctrl.markSaved('scr-1');
      expect(ctrl.state.needsResave, isFalse);

      ctrl.setSymptoms(['Fever'], duration: '1-3 days', notes: 'Updated note');
      expect(ctrl.state.needsResave, isTrue);
      expect(ctrl.state.savedScreeningId, 'scr-1');
    });

    testWidgets(
      'hydrates draft notes/symptoms without route extra and enables Continue',
      (tester) async {
        final h = await TestHarness.create();
        final patient = Patient.create(
          id: 'PT-SYM-1',
          name: 'Asha',
          age: 29,
          sex: 'F',
        );
        final notifier = h.container.read(screeningDraftProvider.notifier);
        notifier.begin(patient: patient);
        notifier.setSample(
          const HealthSample(
            timestamp: 1000,
            heartRateBpm: 80,
            spo2Percent: 98,
            temperatureC: 37.1,
            ecgSignalQuality: 0.0,
            rPeakDetected: false,
            rrIntervalMs: 0,
            batteryPercent: 100,
            isDemo: false,
          ),
        );
        notifier.setSymptoms(
          const [],
          duration: '4-7 days',
          notes: 'What is my problem? How long?',
        );

        await tester.pumpWidget(h.wrapRouted(() => const SymptomsScreen()));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('What is my problem? How long?'), findsOneWidget);
        final continueBtn = tester.widget<AppButton>(find.byType(AppButton));
        expect(continueBtn.onPressed, isNotNull);
      },
    );
  });

  group('TriageResultScreen persistence, provenance & notes', () {
    testWidgets(
      'persists walk-in patient without FK error and preserves isDemo=false',
      (tester) async {
        final h = await TestHarness.create();
        final patient = Patient.create(
          id: 'PT-WALKIN-1',
          name: 'Walk-In Patient',
          age: 35,
          sex: 'M',
        );
        final sample = HealthSample(
          timestamp: DateTime(2026, 11, 27, 12).millisecondsSinceEpoch,
          heartRateBpm: 78,
          spo2Percent: 98,
          temperatureC: 36.9,
          ecgSignalQuality: 0.0,
          rPeakDetected: false,
          rrIntervalMs: 0,
          batteryPercent: 95,
          isDemo: false,
        );
        final liveDevice = Device(
          id: 'SSAI-01',
          name: 'SSAI-SENSE',
          macAddress: 'AA:BB:CC:DD:EE:FF',
          batteryPercent: 95,
          isConnected: true,
          lastConnectedAt: DateTime(2026, 11, 27, 12),
          isDemo: false,
        );

        final notifier = h.container.read(screeningDraftProvider.notifier);
        notifier.begin(patient: patient, device: liveDevice);
        notifier.setSample(sample);
        notifier.setSymptoms(
          const ['Cough'],
          duration: '4-7 days',
          notes: 'Mild cough at night',
        );

        await tester.pumpWidget(h.wrapRouted(() => const TriageResultScreen()));
        await tester.pump();
        expect(find.textContaining('Mild cough at night'), findsOneWidget);

        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }

        final savedPatient = await h.db.getPatient('PT-WALKIN-1');
        expect(savedPatient, isNotNull);
        final screenings = await h.db.getScreeningsForPatient('PT-WALKIN-1');
        expect(screenings.length, 1);
        expect(screenings.first.isDemo, isFalse);
        expect(screenings.first.symptomDuration, '4-7 days');
        expect(screenings.first.symptomNotes, 'Mild cough at night');
      },
    );
  });

  group('GeneralAiChatScreen async SQLite grounding', () {
    testWidgets(
      'analyzes latest SQLite screening on question even without online key',
      (tester) async {
        final h = await TestHarness.create(
          seed: (db) =>
              seedPatientWithHistory(db, id: 'PT-CHAT-1', name: 'Ravi'),
        );

        await tester.pumpWidget(
          h.wrapRouted(() => const GeneralAiChatScreen()),
        );
        await tester.pump(const Duration(milliseconds: 200));

        await tester.enterText(
          find.byType(TextField),
          'What is my problem? How long?',
        );
        await tester.pump();
        await tester.tap(find.byIcon(Icons.send_rounded));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }

        expect(
          find.textContaining('does not have a screening on file'),
          findsNothing,
        );
        expect(find.textContaining('88 BPM'), findsOneWidget);
        expect(find.textContaining('97%'), findsOneWidget);
        expect(find.textContaining('36.8°C'), findsOneWidget);
        expect(find.textContaining('3 days'), findsOneWidget);
      },
    );

    testWidgets(
      'does not mix other patients screenings into trend for current patient',
      (tester) async {
        final h = await TestHarness.create(
          seed: (db) async {
            await seedPatientWithHistory(
              db,
              id: 'PT-OLD-OTHER',
              name: 'Other Patient',
              screeningCount: 2,
            );
            await seedPatientWithHistory(
              db,
              id: 'PT-CURRENT-1',
              name: 'Current Patient',
              screeningCount: 1,
            );
          },
        );
        final currentPatient = await h.db.getPatient('PT-CURRENT-1');
        expect(currentPatient, isNotNull);
        final notifier = h.container.read(screeningDraftProvider.notifier);
        notifier.begin(
          patient: Patient(
            id: currentPatient!.id,
            name: currentPatient.name,
            age: currentPatient.age,
            sex: currentPatient.sex,
            createdAt: currentPatient.createdAt,
          ),
        );
        notifier.setSample(
          const HealthSample(
            timestamp: 1000000,
            heartRateBpm: 72,
            spo2Percent: 99,
            temperatureC: 36.6,
            ecgSignalQuality: 0.0,
            rPeakDetected: false,
            rrIntervalMs: 0,
            batteryPercent: 100,
            isDemo: false,
          ),
        );

        await tester.pumpWidget(
          h.wrapRouted(() => const GeneralAiChatScreen()),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.enterText(find.byType(TextField), 'Analyze my data');
        await tester.pump();
        await tester.tap(find.byIcon(Icons.send_rounded));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }

        expect(find.textContaining('72 BPM'), findsOneWidget);
        expect(find.textContaining('99%'), findsOneWidget);
        // Should not leak PT-OLD-OTHER's second visit (HR 97, SpO2 94%)
        expect(find.textContaining('97 BPM'), findsNothing);
      },
    );
  });
}
