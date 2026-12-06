import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swasthyasetu_ai/core/providers/providers.dart';
import 'package:swasthyasetu_ai/core/theme/app_theme.dart';
import 'package:swasthyasetu_ai/core/utils/l10n_extensions.dart';
import 'package:swasthyasetu_ai/core/widgets/index.dart';
import 'package:swasthyasetu_ai/domain/models/patient.dart';
import 'package:swasthyasetu_ai/domain/models/user_account.dart';
import 'package:uuid/uuid.dart';

class AddPatientScreen extends ConsumerStatefulWidget {
  const AddPatientScreen({super.key});

  @override
  ConsumerState<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends ConsumerState<AddPatientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _locationController = TextEditingController();
  final _phoneController = TextEditingController();
  final _problemsController = TextEditingController();
  final _notesController = TextEditingController();

  String _sex = 'F';
  List<String> _conditions = const [];
  bool _isDemo = false;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isDemo = ref.read(settingsProvider).demoMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    _problemsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double? get _liveBmi {
    final h = double.tryParse(_heightController.text.trim());
    final w = double.tryParse(_weightController.text.trim());
    return Patient.computeBmi(h, w);
  }

  Future<void> _savePatient() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      const uuid = Uuid();
      final patientId = 'PAT-${uuid.v4().substring(0, 7).toUpperCase()}';
      final age = int.parse(_ageController.text.trim());
      final heightRaw = _heightController.text.trim();
      final weightRaw = _weightController.text.trim();
      final heightCm = heightRaw.isEmpty ? null : double.tryParse(heightRaw);
      final weightKg = weightRaw.isEmpty ? null : double.tryParse(weightRaw);
      final problems = _problemsController.text.trim();
      final notes = _notesController.text.trim();

      final combinedNotes = <String>[
        if (_conditions.isNotEmpty) 'Conditions: ${_conditions.join(', ')}.',
        if (notes.isNotEmpty) notes,
      ].join(' ');

      final flags = UserAccount.mapConditionsToFlags(
        age: age,
        sex: _sex,
        conditions: _conditions,
      );

      await ref
          .read(patientRepositoryProvider)
          .create(
            id: patientId,
            name: _nameController.text.trim(),
            age: age,
            sex: _sex,
            heightCm: heightCm,
            weightKg: weightKg,
            problems: problems.isEmpty ? null : problems,
            location: _locationController.text,
            phone: _phoneController.text,
            notes: combinedNotes.isEmpty ? null : combinedNotes,
            vulnerabilityFlags: flags,
            isDemo: _isDemo,
          );

      if (mounted) {
        context.go('/patients/$patientId');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Could not save patient record. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bmi = _liveBmi;
    final bmiBand = Patient.computeBmiBand(bmi);

    return AppPageScaffold(
      appBar: AppBar(
        title: Text(context.l10n.patientsAdd),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: context.l10n.actionBack,
          onPressed: () => context.go('/patients'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStepHeader(
                'Patient Information',
                'Body profile, medical history, and complaints',
                Icons.person_outline_rounded,
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1),
              const AppSpacing.vlg(),
              AppTextField(
                controller: _nameController,
                label: context.l10n.patientFullName,
                hint: context.l10n.patientFullNameHint,
                prefixIcon: Icons.badge_outlined,
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the patient name';
                  }
                  return null;
                },
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _ageController,
                label: context.l10n.patientAgeYears,
                hint: '42',
                prefixIcon: Icons.cake_outlined,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Required';
                  }
                  final age = int.tryParse(value.trim());
                  if (age == null || age < 0 || age > 120) {
                    return 'Invalid age (0–120)';
                  }
                  return null;
                },
              ),
              const AppSpacing.vmd(),
              AppSelectField<String>(
                value: _sex,
                label: context.l10n.patientSex,
                prefixIcon: Icons.wc_rounded,
                items: const [
                  DropdownMenuItem(value: 'F', child: Text('Female')),
                  DropdownMenuItem(value: 'M', child: Text('Male')),
                  DropdownMenuItem(value: 'O', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _sex = value;
                    if (value != 'F') {
                      _conditions = _conditions
                          .where((c) => c != 'Pregnancy')
                          .toList();
                    }
                  });
                },
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _heightController,
                label: context.l10n.patientHeightOptional,
                hint: '165',
                prefixIcon: Icons.height_rounded,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final raw = v?.trim() ?? '';
                  if (raw.isEmpty) return null;
                  final h = double.tryParse(raw);
                  if (h == null || h < 40 || h > 260) {
                    return 'Height 40–260 cm';
                  }
                  return null;
                },
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _weightController,
                label: context.l10n.patientWeightOptional,
                hint: '62.5',
                prefixIcon: Icons.monitor_weight_outlined,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final raw = v?.trim() ?? '';
                  if (raw.isEmpty) return null;
                  final w = double.tryParse(raw);
                  if (w == null || w < 2 || w > 400) {
                    return 'Weight 2–400 kg';
                  }
                  return null;
                },
              ),
              if (bmi != null) ...[
                const AppSpacing.vsm(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppBadge(
                    label:
                        'BMI ${bmi.toStringAsFixed(1)}${bmiBand != null ? ' — $bmiBand' : ''}',
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
              const AppSpacing.vmd(),
              AppMultiSelectField<String>(
                label: context.l10n.patientKnownConditionsOptional,
                hint: context.l10n.patientKnownConditionsHint,
                selectedValues: _conditions,
                availableValues: UserAccount.conditionOptions
                    .where((c) => c != 'Pregnancy' || _sex == 'F')
                    .toList(),
                getLabel: (c) => c,
                onChanged: (values) => setState(() => _conditions = values),
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _problemsController,
                label: context.l10n.patientProblemsOptional,
                hint: context.l10n.patientProblemsHint,
                prefixIcon: Icons.medical_information_outlined,
                maxLines: 3,
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _locationController,
                label: context.l10n.patientLocationOptional,
                hint: 'District, Sub-center',
                prefixIcon: Icons.location_on_outlined,
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _phoneController,
                label: context.l10n.patientPhoneOptional,
                hint: '+91 98765 43210',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const AppSpacing.vmd(),
              AppTextField(
                controller: _notesController,
                label: context.l10n.patientNotesOptional,
                hint: context.l10n.symptomsNotesHint,
                prefixIcon: Icons.note_outlined,
                maxLines: 2,
              ),
              const AppSpacing.vxl(),
              _buildStepHeader(
                'Options',
                'Configure patient settings',
                Icons.settings_outlined,
              ),
              const AppSpacing.vmd(),
              AppCard(
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                child: SwitchListTile(
                  title: Text(context.l10n.settingsDemoMode),
                  subtitle: const Text(
                    'Mark this record as simulated/test data',
                  ),
                  value: _isDemo,
                  onChanged: (value) => setState(() => _isDemo = value),
                  activeThumbColor: theme.colorScheme.primary,
                  secondary: Icon(
                    _isDemo ? Icons.science_outlined : Icons.person_outline,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              if (_error != null) ...[
                const AppSpacing.vmd(),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const AppSpacing.vxl(),
              AppButton(
                label: context.l10n.patientRegisterButton,
                isLoading: _isLoading,
                onPressed: _savePatient,
              ),
              const AppSpacing.vmd(),
              AppCard(
                color: theme.colorScheme.tertiaryContainer.withValues(
                  alpha: 0.2,
                ),
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                border: BorderSide(
                  color: theme.colorScheme.tertiary.withValues(alpha: 0.3),
                  width: 1,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: theme.colorScheme.tertiary,
                      size: 20,
                    ),
                    const AppSpacing.hmd(),
                    Expanded(
                      child: Text(
                        'Patient IDs are generated automatically (e.g., PAT-93F8A21). Height, weight, and past problems help the AI analyze screenings accurately.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepHeader(String title, String subtitle, IconData icon) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primaryContainer,
                theme.colorScheme.primaryContainer.withValues(alpha: 0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          child: Icon(
            icon,
            color: theme.colorScheme.onPrimaryContainer,
            size: 28,
          ),
        ),
        const AppSpacing.hmd(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const AppSpacing.vxs(),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
