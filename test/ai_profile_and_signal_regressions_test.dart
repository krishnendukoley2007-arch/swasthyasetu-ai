import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swasthyasetu_ai/core/providers/providers.dart';
import 'package:swasthyasetu_ai/core/services/gemini_service.dart';
import 'package:swasthyasetu_ai/data/mappers/row_mappers.dart';
import 'package:swasthyasetu_ai/domain/models/health_sample.dart';
import 'package:swasthyasetu_ai/domain/models/patient.dart';
import 'package:swasthyasetu_ai/domain/models/patient_profile_context.dart';
import 'package:swasthyasetu_ai/domain/rules/offline_explainer.dart';
import 'package:swasthyasetu_ai/domain/rules/risk_engine.dart';
import 'package:swasthyasetu_ai/features/dashboard/screens/general_ai_chat_screen.dart';
import 'package:swasthyasetu_ai/features/patients/screens/add_patient_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/triage_result_screen.dart';
import 'package:swasthyasetu_ai/features/screening/state/screening_draft.dart';

import 'support/harness.dart';

void main() {
  group('Patient height, weight, BMI & problems persistence', () {
    testWidgets(
      'AddPatientScreen computes live BMI and persists heightCm, weightKg, and problems to SQLite',
      (tester) async {
        final h = await TestHarness.create();
        await tester.pumpWidget(h.wrapRouted(() => const AddPatientScreen()));
        await tester.pump(const Duration(milliseconds: 400));

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Full Name'),
          'Meera Kumari',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Age (years)'),
          '46',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Height cm (Optional)'),
          '170',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Weight kg (Optional)'),
          '72.5',
        );
        await tester.pump();

        expect(find.textContaining('BMI 25.1'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Current / Previous Problems (Optional)',
          ),
          'Recurring chest discomfort after exertion',
        );

        final saveBtn = find.text('Register Patient');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pump(const Duration(milliseconds: 400));

        final patients = await h.db.getAllPatients();
        final saved = patients.where((p) => p.name == 'Meera Kumari').toList();
        expect(saved, hasLength(1));
        expect(saved.first.heightCm, closeTo(170.0, 0.01));
        expect(saved.first.weightKg, closeTo(72.5, 0.01));
        expect(
          saved.first.problems,
          'Recurring chest discomfort after exertion',
        );

        final profile = PatientProfileContext.fromPatient(
          Patient(
            id: saved.first.id,
            name: saved.first.name,
            age: saved.first.age,
            sex: saved.first.sex,
            heightCm: saved.first.heightCm,
            weightKg: saved.first.weightKg,
            problems: saved.first.problems,
            createdAt: saved.first.createdAt,
          ),
        );
        expect(profile.bmi, closeTo(25.1, 0.2));
        expect(
          profile.toPromptSummary(),
          contains('Recurring chest discomfort'),
        );
      },
    );
  });

  group('Grounded AI Chat, OfflineExplainer & Consent Gate', () {
    test(
      'OfflineExplainer.chatFallback synthesizes BMI, reported problems, BP, and visit trends',
      () {
        final raw = File('assets/guidelines/corpus.json').readAsStringSync();
        final corpus = jsonDecode(raw) as Map<String, dynamic>;
        expect(corpus['version'], greaterThanOrEqualTo(2));
        final chunks = (corpus['chunks'] as List).cast<Map<String, dynamic>>();
        expect(chunks.any((c) => c['id'] == 'bmi-context-01'), isTrue);

        final patient = Patient.create(
          id: 'PT-AI-1',
          name: 'Rohan Das',
          age: 54,
          sex: 'M',
          heightCm: 165,
          weightKg: 74,
          problems: 'Type 2 diabetes, dizzy spells when standing',
        );
        final profile = PatientProfileContext.fromPatient(patient);
        const latestSample = HealthSample(
          timestamp: 1000000,
          heartRateBpm: 104,
          spo2Percent: 93,
          temperatureC: 37.9,
          ecgSignalQuality: 0.90,
          rPeakDetected: true,
          rrIntervalMs: 577,
          pttMs: 185,
          estimatedSystolic: 152,
          estimatedDiastolic: 96,
          bpConfidence: 'CALIBRATED_TREND',
          batteryPercent: 90,
        );
        final assessment = RiskEngine.assessForPatient(
          sample: latestSample,
          symptoms: const ['Dizziness'],
          patient: patient,
        );
        final latest = Screening(
          id: 'scr-latest',
          patientId: patient.id,
          deviceId: 'DEV-1',
          timestamp: DateTime(2026, 11, 20),
          heartRate: 104,
          spo2: 93,
          temperature: 37.9,
          ecgRhythm: 'SINUS_RHYTHM',
          ecgQualityScore: 0.90,
          rrIntervalMs: 577,
          pttMs: 185,
          estimatedSystolic: 152,
          estimatedDiastolic: 96,
          bpConfidence: 'CALIBRATED_TREND',
          symptoms: const ['Dizziness'],
          riskLevel: assessment.band.storageValue,
          riskScore: assessment.score,
        );
        final earlier = Screening(
          id: 'scr-prev',
          patientId: patient.id,
          deviceId: 'DEV-1',
          timestamp: DateTime(2026, 11, 10),
          heartRate: 82,
          spo2: 97,
          temperature: 36.8,
          riskLevel: 'GREEN',
          riskScore: 0,
        );

        final reply = OfflineExplainer.chatFallback(
          latest: latest,
          assessment: assessment,
          profile: profile,
          recentHistory: [latest, earlier],
          grounded: true,
          question:
              'Look at my vitals, blood pressure, BMI and problems — what is going on?',
          symptoms: const ['Dizziness'],
        );

        expect(reply, contains('27.2'));
        expect(reply, contains('Type 2 diabetes'));
        expect(reply, contains('152/96'));
        expect(reply, contains('Prev HR 82 BPM'));
        expect(reply.toLowerCase(), contains('screening aid'));
      },
    );

    testWidgets(
      'GeneralAiChatScreen surfaces consent prompt when API key exists without consent and answers offline on demand',
      (tester) async {
        final fakeGemini = GeminiService()..setApiKey('AQ.${'k' * 38}');
        final patient = Patient.create(
          id: 'PT-CHAT-1',
          name: 'Anita Roy',
          age: 48,
          sex: 'F',
          heightCm: 165,
          weightKg: 74,
          problems: 'Diabetes and morning dizziness',
        );

        final h = await TestHarness.create(
          overrides: [geminiServiceProvider.overrideWithValue(fakeGemini)],
        );
        await h.db.upsertPatient(patient.toCompanion());

        h.container.read(screeningDraftProvider.notifier)
          ..begin(patient: patient)
          ..setSample(
            const HealthSample(
              timestamp: 1700000000000,
              heartRateBpm: 108,
              spo2Percent: 92,
              temperatureC: 38.5,
              ecgSignalQuality: 0.9,
              rPeakDetected: true,
              rrIntervalMs: 556,
              pttMs: 185,
              estimatedSystolic: 152,
              estimatedDiastolic: 96,
              bpConfidence: 'CALIBRATED_TREND',
              batteryPercent: 95,
              isDemo: false,
            ),
          );

        await tester.pumpWidget(
          h.wrapRouted(() => const GeneralAiChatScreen()),
        );
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byType(TextField),
          'Why is my BP and BMI concerning?',
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Consent required'), findsOneWidget);
        expect(find.text('Allow & Send'), findsOneWidget);
        expect(find.text('Answer offline'), findsOneWidget);

        await tester.tap(find.text('Answer offline'));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Consent required'), findsNothing);
        expect(find.textContaining('27.2'), findsWidgets);
        expect(
          find.textContaining('Diabetes and morning dizziness'),
          findsWidgets,
        );
        expect(find.textContaining('152/96'), findsWidgets);
      },
    );
  });

  group('End-to-end Triage persistence with AI & RR variability', () {
    testWidgets(
      'TriageResultScreen persists Edge AI anomaly fields & steady tick does not fire ecg_irregular',
      (tester) async {
        final h = await TestHarness.create();
        final patient = Patient.create(
          id: 'PT-TRI-1',
          name: 'Kiran Verma',
          age: 40,
          sex: 'M',
          heightCm: 172,
          weightKg: 70,
        );
        // Chaotic ECG waveform to exercise async 1D-CNN evaluation during save
        final chaoticEcg = List<int>.generate(
          250,
          (i) => ((i * 97) % 3500) + 200,
        );

        h.container.read(screeningDraftProvider.notifier)
          ..begin(patient: patient)
          ..setSample(
            const HealthSample(
              timestamp: 1700000000000,
              heartRateBpm: 75,
              spo2Percent: 98,
              temperatureC: 36.8,
              ecgSignalQuality: 0.9,
              rPeakDetected: false,
              rrIntervalMs: 800,
              batteryPercent: 100,
              isDemo: false,
            ),
            ecgSamples: chaoticEcg,
            ecgSampleRate: 250,
            rrIntervals: const [800, 804, 798, 802, 800],
            rhythmIrregular: false,
          );

        await tester.pumpWidget(h.wrapRouted(() => const TriageResultScreen()));
        await tester.pump(const Duration(milliseconds: 600));

        final rows = await h.db.getScreeningsForPatient(patient.id);
        expect(rows, hasLength(1));
        expect(rows.first.riskLevel, 'GREEN');
        expect(rows.first.riskScore, 0);
        // Mandate 2.5: Chaotic CNN anomaly is recorded as advisory telemetry
        // without changing deterministic GREEN band.
        expect(rows.first.aiAnomalyFlag, isTrue);
        expect(rows.first.aiAnomalyScore, greaterThanOrEqualTo(0.035));
      },
    );
  });
}
