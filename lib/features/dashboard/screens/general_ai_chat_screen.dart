import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swasthyasetu_ai/core/providers/providers.dart';
import 'package:swasthyasetu_ai/core/services/gemini_service.dart';
import 'package:swasthyasetu_ai/core/services/seed_service.dart';
import 'package:swasthyasetu_ai/core/theme/app_theme.dart';
import 'package:swasthyasetu_ai/core/utils/risk_presentation.dart';
import 'package:swasthyasetu_ai/core/widgets/index.dart';
import 'package:swasthyasetu_ai/domain/models/health_sample.dart';
import 'package:swasthyasetu_ai/domain/models/patient.dart';
import 'package:swasthyasetu_ai/domain/models/patient_profile_context.dart';
import 'package:swasthyasetu_ai/domain/models/screening.dart';
import 'package:swasthyasetu_ai/domain/models/user_account.dart';
import 'package:swasthyasetu_ai/domain/rules/ecg_classifier.dart';
import 'package:swasthyasetu_ai/domain/rules/guideline_retriever.dart';
import 'package:swasthyasetu_ai/domain/rules/offline_explainer.dart';
import 'package:swasthyasetu_ai/domain/rules/risk_engine.dart';
import 'package:swasthyasetu_ai/features/auth/state/auth_controller.dart';
import 'package:swasthyasetu_ai/features/screening/state/screening_draft.dart';

enum _Author { assistant, worker, system }

@immutable
class _Message {
  const _Message({
    required this.author,
    required this.text,
    required this.at,
    this.footnote,
  });

  final _Author author;
  final String text;
  final DateTime at;
  final String? footnote;
}

class GeneralAiChatScreen extends ConsumerStatefulWidget {
  const GeneralAiChatScreen({super.key});

  @override
  ConsumerState<GeneralAiChatScreen> createState() =>
      _GeneralAiChatScreenState();
}

@immutable
class _ChatGroundContext {
  const _ChatGroundContext({
    required this.contextBlock,
    required this.latest,
    required this.recentHistory,
    required this.assessment,
    required this.profile,
    required this.symptoms,
    required this.duration,
    required this.notes,
    required this.retrieved,
  });

  final String? contextBlock;
  final Screening? latest;
  final List<Screening> recentHistory;
  final TriageAssessment? assessment;
  final PatientProfileContext profile;
  final List<String> symptoms;
  final String? duration;
  final String? notes;
  final List<RetrievedChunk> retrieved;
}

class _GeneralAiChatScreenState extends ConsumerState<GeneralAiChatScreen> {
  final List<_Message> _chat = [];
  bool _typing = false;
  bool _sending = false;
  String? _blockedQuestion;

  final TextEditingController _question = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _grounded = false;

  /// Loads persisted SQLite records + active draft state asynchronously so
  /// lazy StreamProviders or Demo mode never hide recorded patient data.
  Future<_ChatGroundContext> _loadClinicalContext(String question) async {
    final account = ref.read(authStateProvider).account;
    final draft = ref.read(screeningDraftProvider);
    final screeningRepo = ref.read(screeningRepositoryProvider);
    final patientRepo = ref.read(patientRepositoryProvider);
    final explanationRepo = ref.read(explanationRepositoryProvider);

    final isPatient = account?.role == UserRole.patient;
    Screening? latest;
    List<Screening> historyList = const [];

    if (isPatient && account?.patientId != null) {
      historyList = await screeningRepo.getForPatient(
        account!.patientId!,
        limit: 3,
      );
    }

    if (draft.sample != null &&
        (draft.savedScreeningId == null || draft.needsResave)) {
      final s = draft.sample!;
      final result = draft.patient != null
          ? RiskEngine.evaluateWithPatient(
              sample: s,
              symptoms: draft.symptoms,
              patient: draft.patient!,
            )
          : RiskEngine.evaluate(sample: s, symptoms: draft.symptoms);
      latest = Screening(
        id: draft.savedScreeningId ?? 'active-draft',
        patientId: draft.patient?.id ?? account?.patientId ?? 'walkin',
        deviceId: draft.deviceId,
        timestamp:
            draft.startedAt ?? DateTime.fromMillisecondsSinceEpoch(s.timestamp),
        heartRate: s.heartRateBpm,
        spo2: s.spo2Percent,
        temperature: s.temperatureC,
        ecgRhythm: EcgClassifier.classify(
          heartRate: s.heartRateBpm,
          quality: s.ecgSignalQuality,
          rrIntervalMs: s.rrIntervalMs,
        ),
        ecgQualityScore: s.ecgSignalQuality,
        rrIntervalMs: s.rrIntervalMs,
        pttMs: s.pttMs,
        estimatedSystolic: s.estimatedSystolic,
        estimatedDiastolic: s.estimatedDiastolic,
        bpConfidence: s.bpConfidence,
        estimatedGlucose: s.estimatedGlucose,
        glucoseConfidence: s.glucoseConfidence,
        symptoms: draft.symptoms,
        symptomDuration: draft.symptomDuration,
        symptomNotes: draft.symptomNotes,
        riskLevel: result.level,
        riskScore: result.score,
        triggeredRules: result.triggeredRules,
        recommendedAction: result.recommendedAction,
        escalationLevel: result.escalationLevel,
        isDemo: s.isDemo || draft.isDemoDevice,
      );
    } else if (draft.savedScreeningId != null) {
      latest = await screeningRepo.getById(draft.savedScreeningId!);
    }

    if (latest == null) {
      if (!isPatient) {
        final recent = await screeningRepo.getAll(limit: 1);
        if (recent.isNotEmpty) latest = recent.first;
      } else if (historyList.isNotEmpty) {
        latest = historyList.first;
      }
    }

    Patient? patient = draft.patient;
    if (patient == null && latest != null) {
      patient = await patientRepo.getById(latest.patientId);
    }
    if (patient == null && account?.patientId != null) {
      patient = await patientRepo.getById(account!.patientId!);
    }
    final trendPatientId = patient?.id ?? latest?.patientId;
    if (!isPatient && trendPatientId != null) {
      historyList = await screeningRepo.getForPatient(trendPatientId, limit: 3);
    }

    final symptoms = draft.symptoms.isNotEmpty
        ? draft.symptoms
        : (latest?.symptoms ?? const <String>[]);
    final duration = (draft.symptomDuration?.trim().isNotEmpty == true)
        ? draft.symptomDuration!.trim()
        : latest?.symptomDuration;
    final notes = (draft.symptomNotes?.trim().isNotEmpty == true)
        ? draft.symptomNotes!.trim()
        : latest?.symptomNotes;

    final baseProfile = (account != null && isPatient)
        ? PatientProfileContext.fromAccount(account)
        : PatientProfileContext.fromPatient(patient, complaints: notes);
    final profile = (patient != null && isPatient)
        ? PatientProfileContext(
            age: baseProfile.age ?? patient.age,
            sex: (baseProfile.sex?.isNotEmpty ?? false)
                ? baseProfile.sex
                : patient.sex,
            heightCm: baseProfile.heightCm ?? patient.heightCm,
            weightKg: baseProfile.weightKg ?? patient.weightKg,
            bmi: baseProfile.bmi ?? patient.bmi,
            bmiBand: baseProfile.bmiBand ?? patient.bmiBand,
            conditions: baseProfile.conditions.isNotEmpty
                ? baseProfile.conditions
                : patient.vulnerabilityFlags,
            problems: (baseProfile.problems?.trim().isNotEmpty ?? false)
                ? baseProfile.problems
                : (notes ?? patient.problems ?? patient.notes),
          )
        : baseProfile;

    TriageAssessment? assessment;
    if (latest != null) {
      final sample =
          draft.sample ??
          HealthSample(
            timestamp: latest.timestamp.millisecondsSinceEpoch,
            heartRateBpm: latest.heartRate,
            spo2Percent: latest.spo2,
            temperatureC: latest.temperature,
            ecgSignalQuality: latest.ecgQualityScore,
            rPeakDetected: latest.rrIntervalMs > 0,
            rrIntervalMs: latest.rrIntervalMs,
            pttMs: latest.pttMs,
            estimatedSystolic: latest.estimatedSystolic,
            estimatedDiastolic: latest.estimatedDiastolic,
            estimatedGlucose: latest.estimatedGlucose,
            bpConfidence: latest.bpConfidence,
            glucoseConfidence: latest.glucoseConfidence,
            batteryPercent: 100,
            isDemo: latest.isDemo,
          );
      assessment = patient != null
          ? RiskEngine.assessForPatient(
              sample: sample,
              symptoms: symptoms,
              patient: patient,
            )
          : RiskEngine.assess(
              sample: sample,
              symptoms: symptoms,
              age: account?.age ?? 30,
            );
    }

    final retriever = await explanationRepo.retriever();
    final combinedQuery = [
      question,
      if (assessment != null)
        OfflineExplainer.queryFor(
          assessment,
          symptomNotes: notes,
          profile: profile,
        )
      else ...[
        ...symptoms,
        if (notes != null) notes,
        if (profile.problems != null) profile.problems!,
        ...profile.conditions,
      ],
    ].join(' ');
    final retrieved = retriever.isEmpty
        ? const <RetrievedChunk>[]
        : retriever.search(
            queryTerms: SeedService.tokenise(combinedQuery),
            ruleIds: assessment?.ruleIds ?? const [],
            limit: 3,
          );

    final buf = StringBuffer();
    if (isPatient && account != null) {
      buf.writeln('Asker: patient, ${account.displayName}.');
    } else if (account != null) {
      buf.writeln('The asker is a community health worker.');
    }
    final profSummary = profile.toPromptSummary();
    if (profSummary.isNotEmpty) {
      buf.writeln('Patient profile: $profSummary.');
    }

    if (latest != null) {
      final whose = isPatient ? 'the patient' : (patient?.name ?? 'a patient');
      final hrStr = latest.heartRate > 0
          ? '${latest.heartRate} bpm'
          : 'not measured';
      final spo2Str = latest.spo2 > 0 ? '${latest.spo2}%' : 'not measured';
      final tempStr = latest.temperature > 0
          ? '${latest.temperature.toStringAsFixed(1)}°C'
          : 'not measured';
      final extras = <String>[
        if (latest.ecgQualityScore > 0 || latest.ecgRhythm != 'UNKNOWN')
          'ECG ${latest.ecgRhythm} (quality ${(latest.ecgQualityScore * 100).round()}%${latest.rrIntervalMs > 0 ? ', RR ${latest.rrIntervalMs} ms' : ''})',
        if (latest.estimatedSystolic > 0 && latest.estimatedDiastolic > 0)
          'BP est ${latest.estimatedSystolic}/${latest.estimatedDiastolic} mmHg (${latest.bpConfidence})',
        if (latest.estimatedGlucose > 0)
          'Glucose est ${latest.estimatedGlucose} mg/dL (${latest.glucoseConfidence})',
        if (latest.aiAnomalyFlag)
          'Edge AI advisory anomaly flagged (score ${latest.aiAnomalyScore.toStringAsFixed(3)})',
      ];
      buf.writeln(
        'Latest screening of $whose (${relativeTime(latest.timestamp)}): '
        'HR $hrStr, SpO2 $spo2Str, temp $tempStr'
        '${extras.isEmpty ? '' : ', ${extras.join(', ')}'}, '
        'risk band ${latest.riskLevel}, score ${latest.riskScore}/100'
        '${symptoms.isEmpty ? '' : '; symptoms: ${symptoms.join(', ')}'}.',
      );
      if (latest.triggeredRules.isNotEmpty) {
        buf.writeln('Triggered findings: ${latest.triggeredRules.join(', ')}.');
      }
      if (latest.recommendedAction.isNotEmpty) {
        buf.writeln('Protocol action: ${latest.recommendedAction}');
      }
      if (historyList.length > 1) {
        final older = historyList
            .skip(1)
            .take(2)
            .map(
              (s) =>
                  '${relativeTime(s.timestamp)}: '
                  'HR ${s.heartRate > 0 ? '${s.heartRate} bpm' : '—'}, '
                  'SpO2 ${s.spo2 > 0 ? '${s.spo2}%' : '—'}, '
                  'Temp ${s.temperature > 0 ? '${s.temperature.toStringAsFixed(1)}°C' : '—'}, '
                  '${s.riskLevel} (${s.riskScore}/100)',
            );
        buf.writeln('Prior screenings trend: ${older.join(' | ')}.');
      }
    }
    if (duration != null && duration.isNotEmpty) {
      buf.writeln('Symptom duration: $duration.');
    }
    if (notes != null && notes.isNotEmpty) {
      buf.writeln('Patient notes: "$notes".');
    }

    final ctxText = buf.toString().trim();
    return _ChatGroundContext(
      contextBlock: ctxText.isEmpty ? null : ctxText,
      latest: latest,
      recentHistory: historyList,
      assessment: assessment,
      profile: profile,
      symptoms: symptoms,
      duration: duration,
      notes: notes,
      retrieved: retrieved,
    );
  }

  @override
  void initState() {
    super.initState();
    _chat.add(
      _Message(
        author: _Author.assistant,
        text:
            'Hi! I am the SwasthyaSetu AI assistant. How can I help you today?',
        at: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _question.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String raw, {bool forceOffline = false}) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;

    final gemini = ref.read(geminiServiceProvider);
    final hasOnline = gemini.isConfigured;
    final consent = ref.read(settingsProvider).aiConsent;
    if (!forceOffline && hasOnline && !consent) {
      setState(() => _blockedQuestion = text);
      return;
    }

    _question.clear();
    FocusScope.of(context).unfocus();

    final history = [
      for (final msg in _chat.skip(1))
        if (msg.author == _Author.worker || msg.author == _Author.assistant)
          ChatTurn(isUser: msg.author == _Author.worker, text: msg.text),
    ];

    setState(() {
      _chat.add(
        _Message(author: _Author.worker, text: text, at: DateTime.now()),
      );
      _sending = true;
      _blockedQuestion = null;
      _typing = true;
    });
    _scrollToEnd();

    final ctx = await _loadClinicalContext(text);
    if (!mounted) return;

    final canUseOnline = !forceOffline && consent && hasOnline;
    _grounded = ctx.latest != null || !ctx.profile.isEmpty;

    if (!canUseOnline) {
      final offlineReply = OfflineExplainer.chatFallback(
        latest: ctx.latest,
        assessment: ctx.assessment,
        profile: ctx.profile,
        recentHistory: ctx.recentHistory,
        grounded: _grounded,
        onlineAttempted: false,
        question: text,
        symptoms: ctx.symptoms,
        symptomDuration: ctx.duration,
        symptomNotes: ctx.notes,
        retrieved: ctx.retrieved,
      );
      setState(() {
        _typing = false;
        _sending = false;
        _chat.add(
          _Message(
            author: _Author.assistant,
            text: offlineReply,
            at: DateTime.now(),
            footnote: _grounded
                ? 'Analyzed on-device from your profile, latest screening & guidelines'
                : 'Answered offline from on-device guidelines',
          ),
        );
      });
      _scrollToEnd();
      return;
    }

    final answer = await gemini.generalChat(
      question: text,
      audience: ref.read(effectiveAudienceProvider),
      languageCode: ref.read(settingsProvider).locale.languageCode,
      contextBlock: ctx.contextBlock,
      history: history,
      retrieved: ctx.retrieved,
    );

    if (!mounted) return;
    setState(() {
      _typing = false;
      _sending = false;
      final trimmed = answer?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        _chat.add(
          _Message(
            author: _Author.assistant,
            text: trimmed,
            at: DateTime.now(),
            footnote:
                'Answered online by ${GeminiService.model}${_grounded ? ' · grounded in profile & latest screening' : ''}',
          ),
        );
      } else {
        final failure = gemini.lastFailure;
        final footnote = failure == null
            ? 'Offline on-device analysis · online model unavailable'
            : 'Offline analysis (${failure.label}) · ${failure.detail}';
        _chat.add(
          _Message(
            author: _Author.assistant,
            text: OfflineExplainer.chatFallback(
              latest: ctx.latest,
              assessment: ctx.assessment,
              profile: ctx.profile,
              recentHistory: ctx.recentHistory,
              grounded: _grounded,
              onlineAttempted: true,
              question: text,
              symptoms: ctx.symptoms,
              symptomDuration: ctx.duration,
              symptomNotes: ctx.notes,
              retrieved: ctx.retrieved,
            ),
            at: DateTime.now(),
            footnote: footnote,
          ),
        );
      }
    });
    _scrollToEnd();
  }

  Future<void> _allowAndResend() async {
    final pending = _blockedQuestion;
    await ref.read(settingsProvider.notifier).setAiConsent(true);
    if (!mounted || pending == null) return;
    setState(() => _blockedQuestion = null);
    await _ask(pending);
  }

  Future<void> _sendOfflineInstead() async {
    final pending = _blockedQuestion;
    if (!mounted || pending == null) return;
    setState(() => _blockedQuestion = null);
    await _ask(pending, forceOffline: true);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      appBar: AppBar(
        title: const Text('SwasthyaSetu AI'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
          onPressed: () => context.pop(),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.spacingMd,
                    AppTheme.spacingMd,
                    AppTheme.spacingMd,
                    AppTheme.spacingSm,
                  ),
                  itemCount: _chat.length + (_typing ? 1 : 0),
                  itemBuilder: (context, index) => index < _chat.length
                      ? _bubble(_chat[index])
                      : _typingBubble(),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * 0.45,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingMd,
                          vertical: 4,
                        ),
                        child: Text(
                          'Screening aid only — not a medical diagnosis. Fixed clinical rules determine triage bands.',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      _composer(),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bubble(_Message message) {
    if (message.author == _Author.system) return _systemLine(message);

    final theme = Theme.of(context);
    final mine = message.author == _Author.worker;

    final background = mine
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surface;
    final foreground = mine
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(mine ? 20 : 4),
              bottomRight: Radius.circular(mine ? 4 : 20),
            ),
            boxShadow: mine ? null : AppTheme.shadowLevel1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: foreground,
                  height: 1.45,
                ),
              ),
              if (message.footnote != null) ...[
                const SizedBox(height: 6),
                Text(
                  message.footnote!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: foreground.withValues(alpha: 0.75),
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _systemLine(_Message message) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.92,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh.withValues(
              alpha: 0.7,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Text(
            message.text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _typingBubble() {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(20),
          ),
          boxShadow: AppTheme.shadowLevel1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 8,
                height: 8,
                margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.5,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _composer() {
    final theme = Theme.of(context);
    final hasKey = ref.watch(geminiServiceProvider).isConfigured;

    if (!hasKey) {
      // No API key, but offline fallback is always available. Show input with note.
      return Container(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spacingMd,
          AppTheme.spacingXs,
          AppTheme.spacingMd,
          AppTheme.spacingLg,
        ),
        color: theme.colorScheme.surface,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'Offline mode — answers from on-device guidelines',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _question,
                      decoration: InputDecoration(
                        hintText: 'Ask a medical question...',
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingLg,
                          vertical: AppTheme.spacingMd,
                        ),
                      ),
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: _sending ? null : _ask,
                    ),
                  ),
                  const AppSpacing.hsm(),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _question,
                    builder: (context, value, child) {
                      final canSend = value.text.trim().isNotEmpty && !_sending;
                      return IconButton.filled(
                        icon: const Icon(Icons.send_rounded),
                        onPressed: canSend ? () => _ask(_question.text) : null,
                        style: IconButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          disabledBackgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          padding: const EdgeInsets.all(12),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (_blockedQuestion != null) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        color: theme.colorScheme.surfaceContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Consent required',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
            const AppSpacing.vxs(),
            Text(
              'Sending questions requires your consent to use the internet.',
              style: theme.textTheme.bodyMedium,
            ),
            const AppSpacing.vmd(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _sendOfflineInstead,
                    child: const Text('Answer offline'),
                  ),
                ),
                const AppSpacing.hmd(),
                Expanded(
                  child: FilledButton(
                    onPressed: _allowAndResend,
                    child: const Text('Allow & Send'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spacingMd,
        AppTheme.spacingXs,
        AppTheme.spacingMd,
        AppTheme.spacingLg,
      ),
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _question,
                decoration: InputDecoration(
                  hintText: 'Ask a medical question...',
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingLg,
                    vertical: AppTheme.spacingMd,
                  ),
                ),
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: _sending ? null : _ask,
              ),
            ),
            const AppSpacing.hsm(),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _question,
              builder: (context, value, child) {
                final canSend = value.text.trim().isNotEmpty && !_sending;
                return IconButton.filled(
                  icon: _sending
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  onPressed: canSend ? () => _ask(_question.text) : null,
                  style: IconButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    disabledBackgroundColor:
                        theme.colorScheme.surfaceContainerHighest,
                    padding: const EdgeInsets.all(12),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
