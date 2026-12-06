import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swasthyasetu_ai/data/database/app_database.dart';
import 'package:swasthyasetu_ai/features/auth/screens/login_screen.dart';
import 'package:swasthyasetu_ai/features/auth/screens/patient_registration_screen.dart';
import 'package:swasthyasetu_ai/features/dashboard/screens/home_screen.dart';
import 'package:swasthyasetu_ai/features/patient_home/screens/patient_home_screen.dart';
import 'package:swasthyasetu_ai/features/environment/screens/advisories_screen.dart';
import 'package:swasthyasetu_ai/features/trends/screens/trends_screen.dart';
import 'package:swasthyasetu_ai/features/devices/screens/device_connection_screen.dart';
import 'package:swasthyasetu_ai/features/devices/screens/device_diagnostics_screen.dart';
import 'package:swasthyasetu_ai/features/devices/screens/device_scan_screen.dart';
import 'package:swasthyasetu_ai/features/devices/screens/virtual_hardware_screen.dart';
import 'package:swasthyasetu_ai/features/history/screens/screening_details_screen.dart';
import 'package:swasthyasetu_ai/features/history/screens/screening_history_screen.dart';
import 'package:swasthyasetu_ai/features/patients/screens/add_patient_screen.dart';
import 'package:swasthyasetu_ai/features/patients/screens/patient_list_screen.dart';
import 'package:swasthyasetu_ai/features/patients/screens/patient_profile_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/ai_explanation_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/ecg_live_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/live_vitals_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/new_screening_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/symptoms_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/triage_result_screen.dart';
import 'package:swasthyasetu_ai/features/settings/screens/settings_screen.dart';
import 'package:swasthyasetu_ai/features/sync/screens/pending_sync_screen.dart';
import 'package:swasthyasetu_ai/features/dashboard/community_hotspot_screen.dart';
import 'package:swasthyasetu_ai/features/dashboard/screens/general_ai_chat_screen.dart';
import 'package:swasthyasetu_ai/features/community/screens/community_dashboard_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/heat_guardian_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/air_pollution_guardian_screen.dart';
import 'package:swasthyasetu_ai/features/screening/screens/overnight_guardian_screen.dart';

import 'support/harness.dart';

/// Overflow is the defect class this app kept regressing on, so it gets a
/// systematic sweep rather than spot checks: every reachable screen, on the
/// narrowest supported phone, at the three text scales that matter.
///
/// 1.3 and 2.0 are not hypothetical — a health worker reading a screen outdoors
/// at arm's length is exactly who turns the system font size up.
const List<double> _textScales = [1.0, 1.3, 2.0];

const String _patientId = 'overflow-p1';
const String _screeningId = 'overflow-p1-s1';

Future<void> _seed(AppDatabase db) async {
  await seedPatientWithHistory(db, id: _patientId);
  // A completed patient session, so the registration and patient-home screens
  // render their real content instead of the no-account placeholders.
  await db.upsertAuthAccount(
    AuthAccountsCompanion.insert(
      id: 'acc-1',
      email: 'patient@example.com',
      displayName: 'Rukhsana Bibi Chowdhury',
      role: 'patient',
      provider: 'email',
      age: const Value(34),
      sex: const Value('F'),
      heightCm: const Value(160),
      weightKg: const Value(58),
      conditions: const Value('["Diabetes","High blood pressure"]'),
      profileComplete: const Value(true),
      patientId: const Value(_patientId),
      createdAt: DateTime(2026, 1, 1),
      lastLoginAt: DateTime(2026, 8, 20),
    ),
  );
  await db.setSetting('auth.activeAccountId', 'acc-1');
}

/// A screen under test. [frames] is trimmed for screens that run an unbounded
/// simulation loop, so the test observes a bounded window of it.
class _ScreenCase {
  final String name;
  final Widget Function() build;
  final int frames;

  const _ScreenCase(this.name, this.build, {this.frames = 10});
}

final List<_ScreenCase> _cases = [
  _ScreenCase('login', () => const LoginScreen()),
  _ScreenCase('patient registration', () => const PatientRegistrationScreen()),
  _ScreenCase('patient home', () => const PatientHomeScreen()),
  _ScreenCase('advisories', () => const AdvisoriesScreen()),
  _ScreenCase('trends', () => const TrendsScreen(patientId: _patientId)),
  _ScreenCase('home', () => const HomeScreen()),
  _ScreenCase('patient list', () => const PatientListScreen()),
  _ScreenCase('add patient', () => const AddPatientScreen()),
  _ScreenCase(
    'patient profile',
    () => const PatientProfileScreen(patientId: _patientId),
  ),
  _ScreenCase('screening history', () => const ScreeningHistoryScreen()),
  _ScreenCase(
    'screening details',
    () => const ScreeningDetailsScreen(screeningId: _screeningId),
  ),
  _ScreenCase('new screening', () => const NewScreeningScreen()),
  _ScreenCase('live vitals', () => const LiveVitalsScreen(), frames: 6),
  _ScreenCase('ecg live', () => const EcgLiveScreen()),
  _ScreenCase('symptoms', () => const SymptomsScreen()),
  _ScreenCase('triage result', () => const TriageResultScreen()),
  _ScreenCase('ai explanation', () => const AiExplanationScreen()),
  _ScreenCase('device scan', () => const DeviceScanScreen()),
  _ScreenCase('device connection', () => const DeviceConnectionScreen()),
  _ScreenCase('device diagnostics', () => const DeviceDiagnosticsScreen()),
  _ScreenCase(
    'virtual hardware',
    () => const VirtualHardwareScreen(),
    frames: 6,
  ),
  _ScreenCase('pending sync', () => const PendingSyncScreen()),
  _ScreenCase('settings', () => const SettingsScreen()),
  _ScreenCase('community hotspot', () => const CommunityHotspotScreen()),
  _ScreenCase('community dashboard', () => const CommunityDashboardScreen()),
  _ScreenCase('general ai chat', () => const GeneralAiChatScreen()),
  _ScreenCase('heat guardian', () => const HeatGuardianScreen()),
  _ScreenCase(
    'air pollution guardian',
    () => const AirPollutionGuardianScreen(),
  ),
  _ScreenCase('overnight guardian', () => const OvernightGuardianScreen()),
];

void main() {
  for (final scale in _textScales) {
    group('text scale ${scale}x on a 360x640 phone', () {
      for (final screen in _cases) {
        testWidgets('${screen.name} does not overflow', (tester) async {
          final harness = await TestHarness.create(seed: _seed);
          await tester.useSmallPhone();

          await expectNoOverflow(
            tester,
            () => harness.wrapRouted(screen.build, textScale: scale),
            frames: screen.frames,
          );
        });
      }
    });
  }

  group('high contrast', () {
    // The high-contrast theme widens borders and drops tonal fills, which
    // changes intrinsic sizes — worth one pass at the largest scale.
    for (final screen in _cases) {
      testWidgets('${screen.name} does not overflow at 2.0x', (tester) async {
        final harness = await TestHarness.create(seed: _seed);
        await tester.useSmallPhone();

        await expectNoOverflow(
          tester,
          () => harness.wrapRouted(
            screen.build,
            textScale: 2.0,
            theme: highContrastLight,
          ),
          frames: screen.frames,
        );
      });
    }
  });
}
