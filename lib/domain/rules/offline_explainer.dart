/// Builds an explanation with no network, from the rules that actually fired
/// plus retrieved guideline text.
///
/// The hard constraint from the design: **the rules engine decides the band, the
/// explanation only explains it.** Nothing here can change a score, a band, or a
/// recommended action — it reads the assessment and puts it into sentences. That
/// is also why this is a pure function over [TriageAssessment] rather than a
/// model call: the output is auditable, identical every time, and cannot
/// hallucinate a different triage decision than the one on the screen.
///
/// The templates are deliberately plain. A worker reading this is standing in a
/// doorway with a phone in one hand.
library;

import 'package:swasthyasetu_ai/domain/models/health_sample.dart';
import 'package:swasthyasetu_ai/domain/models/patient.dart';
import 'package:swasthyasetu_ai/domain/models/patient_profile_context.dart';
import 'package:swasthyasetu_ai/domain/models/triage_result.dart';
import 'package:swasthyasetu_ai/domain/rules/ecg_classifier.dart';
import 'package:swasthyasetu_ai/domain/rules/guideline_retriever.dart';
import 'package:swasthyasetu_ai/domain/rules/risk_engine.dart';
import 'package:swasthyasetu_ai/domain/rules/vulnerability.dart';

class OfflineExplainer {
  static const String disclaimer =
      'This is a screening aid, not a diagnosis. The risk level comes from fixed '
      'clinical rules, not from AI. A qualified health professional must review '
      'any concerning result.';

  /// Text used for the retrieval query.
  ///
  /// Built from what the screening measured and noted, so the query vocabulary
  /// matches the corpus vocabulary by construction.
  static String queryFor(
    TriageAssessment assessment, {
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final parts = <String>[
      for (final rule in assessment.firedRules) '${rule.title} ${rule.detail}',
      ...assessment.symptoms,
      if (symptomNotes != null && symptomNotes.trim().isNotEmpty)
        symptomNotes.trim(),
      if (profile?.problems != null && profile!.problems!.trim().isNotEmpty)
        profile.problems!.trim(),
      if (profile != null) ...profile.conditions,
      if (profile?.bmiBand != null) 'bmi weight ${profile!.bmiBand}',
      for (final flag in assessment.flags) flag.id,
    ];
    return parts.join(' ');
  }

  static AIExplanation build({
    required TriageAssessment assessment,
    List<RetrievedChunk> retrieved = const [],
    String? patientName,
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final band = assessment.band;
    final who = (patientName == null || patientName.trim().isEmpty)
        ? 'This person'
        : patientName.trim();

    return AIExplanation(
      summary: _summary(
        assessment,
        who,
        symptomDuration: symptomDuration,
        symptomNotes: symptomNotes,
        profile: profile,
      ),
      whyThisLevel: _whyThisLevel(
        assessment,
        symptomDuration: symptomDuration,
        symptomNotes: symptomNotes,
        profile: profile,
      ),
      safeNextSteps: _nextSteps(
        assessment,
        retrieved,
        symptomDuration: symptomDuration,
        symptomNotes: symptomNotes,
        profile: profile,
      ),
      whenToEscalate: _whenToEscalate(band, assessment),
      questionsToAsk: _questions(assessment, symptomDuration: symptomDuration),
      disclaimer: retrieved.isEmpty
          ? '$disclaimer\n\nOffline explanation — written on-device from '
                'screening rules and your recorded data.'
          : '$disclaimer\n\nOffline explanation, drawn from: '
                '${retrieved.map((r) => r.chunk.citation).join('; ')}.',
      isDemo: assessment.isDemo,
    );
  }

  static String _summary(
    TriageAssessment assessment,
    String who, {
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final s = assessment.sample;
    final vitalsList = <String>[
      if (s.heartRateBpm > 0) 'heart rate ${s.heartRateBpm} beats per minute',
      if (s.spo2Percent > 0) 'oxygen ${s.spo2Percent}%',
      if (s.temperatureC > 0)
        'temperature ${s.temperatureC.toStringAsFixed(1)}°C',
      if (s.estimatedGlucose > 0) 'blood glucose ${s.estimatedGlucose} mg/dL',
      if (s.estimatedSystolic > 0 && s.estimatedDiastolic > 0)
        'blood pressure ${s.estimatedSystolic}/${s.estimatedDiastolic} mmHg',
    ];
    final vitals = vitalsList.isEmpty
        ? 'no sensor vitals recorded yet'
        : vitalsList.join(', ');

    final contextBits = <String>[];
    if (assessment.symptoms.isNotEmpty) {
      contextBits.add('symptoms: ${assessment.symptoms.join(', ')}');
    }
    if (symptomDuration != null && symptomDuration.trim().isNotEmpty) {
      contextBits.add('duration: ${symptomDuration.trim()}');
    }
    final notesText = (symptomNotes != null && symptomNotes.trim().isNotEmpty)
        ? symptomNotes.trim()
        : profile?.problems?.trim();
    if (notesText != null && notesText.isNotEmpty) {
      contextBits.add('notes: "$notesText"');
    }
    final contextSuffix = contextBits.isEmpty
        ? ''
        : ' Reported ${contextBits.join('; ')}.';

    final scoring = assessment.scoringRules;

    return switch (assessment.band) {
      RiskBand.green =>
        '$who screened as normal. Measured $vitals, and nothing '
            'crossed a screening threshold.$contextSuffix',
      RiskBand.yellow =>
        '$who needs attention, though not urgently. Measured '
            '$vitals. ${scoring.length} finding${scoring.length == 1 ? '' : 's'} '
            'pushed the score to ${assessment.score} out of 100.$contextSuffix',
      RiskBand.red =>
        '$who needs urgent care. Measured $vitals, and the score '
            'reached ${assessment.score} out of 100. '
            '${assessment.hasCritical ? 'At least one reading is in the danger range.' : 'Several findings together put this in the urgent band.'}$contextSuffix',
    };
  }

  static String _whyThisLevel(
    TriageAssessment assessment, {
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final scoring = assessment.scoringRules;
    final notesText = (symptomNotes != null && symptomNotes.trim().isNotEmpty)
        ? symptomNotes.trim()
        : profile?.problems?.trim();

    if (scoring.isEmpty) {
      final lines = [
        'No rule was triggered. Every measured value sat inside the screening '
            'range for this person:',
        '• Oxygen at or above ${assessment.thresholds.spo2Warning}%',
        '• Heart rate between ${assessment.thresholds.hrLowWarning} and '
            '${assessment.thresholds.hrHighWarning} beats per minute',
        '• Temperature below '
            '${assessment.thresholds.tempFever.toStringAsFixed(1)}°C',
        if (assessment.sample.estimatedGlucose > 0)
          '• Blood glucose inside expected range (70–140 mg/dL)',
      ];
      if (profile != null && !profile.isEmpty) {
        lines.add('• Body & health profile: ${profile.toPromptSummary()}');
      }
      if (symptomDuration != null && symptomDuration.trim().isNotEmpty) {
        lines.add('• Symptom timeline recorded: ${symptomDuration.trim()}');
      }
      if (notesText != null && notesText.isNotEmpty) {
        lines.add('• Patient notes recorded: "$notesText"');
      }
      return lines.join('\n');
    }

    final lines = <String>[
      'The score of ${assessment.score} out of 100 is the sum of these '
          'findings, largest first:',
    ];
    for (final rule in scoring) {
      lines.add('• ${rule.title} — ${rule.detail} (+${rule.points})');
    }

    // Vulnerability is the reason two identical readings can land in different
    // bands, so it is stated rather than left implicit.
    if (assessment.flags.isNotEmpty) {
      final names = assessment.flags.map(_flagLabel).join(', ');
      lines.add(
        '\nThresholds were adjusted for: $names. That is why a reading that '
        'would pass for a healthy adult was counted here.',
      );
    }

    final advisories = assessment.advisories;
    if (advisories.isNotEmpty) {
      lines.add(
        '\nAlso noted (did not change the score): '
        '${advisories.map((a) => a.title).join('; ')}.',
      );
    }
    if (profile != null && !profile.isEmpty) {
      lines.add('• Body & health profile: ${profile.toPromptSummary()}');
    }
    if (symptomDuration != null && symptomDuration.trim().isNotEmpty) {
      lines.add('• Symptom duration: ${symptomDuration.trim()}');
    }
    if (notesText != null && notesText.isNotEmpty) {
      lines.add('• Patient notes: "$notesText"');
    }

    return lines.join('\n');
  }

  static String _nextSteps(
    TriageAssessment assessment,
    List<RetrievedChunk> retrieved, {
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final steps = <String>[assessment.recommendedAction];

    final synthesis = _patternSynthesis(
      assessment,
      symptomDuration: symptomDuration,
      symptomNotes: symptomNotes,
      profile: profile,
    );
    if (synthesis.isNotEmpty) {
      steps.add('\nClinical Pattern Check:\n$synthesis');
    }

    final ids = assessment.ruleIds.toSet();
    if (ids.contains(RuleId.glucoseHypoglycemia)) {
      steps.add(
        '\nImmediate Hypoglycemia Guidance:\n'
        'If the person is conscious and able to swallow, give 15–20g of fast-acting sugar immediately '
        '(e.g., 3–4 teaspoons of sugar in water, sweet tea, or fruit juice). Re-check in 15 minutes. '
        'If unconscious, do NOT force food or fluids — transfer immediately to emergency medical care.',
      );
    } else if (ids.contains(RuleId.glucoseHyperglycemiaCritical) ||
        ids.contains(RuleId.glucoseHyperglycemiaHigh)) {
      steps.add(
        '\nImmediate Hyperglycemia Guidance:\n'
        'Ensure hydration with plain water if conscious. Check for diabetic crisis signs '
        '(frequent urination, deep rapid breathing, vomiting, fruity breath odor, confusion). '
        'Urgent referral to Community Health Centre / Medical Officer for blood test confirmation.',
      );
    }

    // Guideline text goes in verbatim rather than paraphrased. Paraphrasing
    // clinical instructions offline, with no reviewer, is exactly the failure
    // mode this design is trying to avoid.
    for (final hit in retrieved.where((r) => r.matchedRule)) {
      steps.add(
        '\n${hit.chunk.title} (${hit.chunk.source}):\n'
        '${hit.chunk.body}',
      );
    }

    if (retrieved.where((r) => r.matchedRule).isEmpty && retrieved.isNotEmpty) {
      final first = retrieved.first;
      steps.add(
        '\nRelated guidance — ${first.chunk.title} '
        '(${first.chunk.source}):\n${first.chunk.body}',
      );
    }

    return steps.join('\n');
  }

  static String _whenToEscalate(RiskBand band, TriageAssessment assessment) {
    const dangerSigns =
        'Go immediately, whatever the score says, if you see: struggling to '
        'breathe or breathing very fast, blue lips, chest pain, confusion, '
        'unable to stay awake, a fit, or unable to drink or keep anything down.';

    return switch (band) {
      RiskBand.red => 'Now. Do not wait for a change. $dangerSigns',
      RiskBand.yellow =>
        'Within 24 hours, sooner if anything worsens. $dangerSigns',
      RiskBand.green =>
        'Re-screen if new symptoms appear or the person feels worse. '
            '$dangerSigns',
    };
  }

  static List<String> _questions(
    TriageAssessment assessment, {
    String? symptomDuration,
  }) {
    final questions = <String>[
      if (symptomDuration != null && symptomDuration.trim().isNotEmpty)
        'Symptoms were noted as lasting "${symptomDuration.trim()}" — are they getting better, staying the same, or worsening?'
      else
        'When did this start, and has it got worse since?',
      'Any medicine taken today, including anything from a local shop?',
    ];

    // Questions follow the findings, so the worker is prompted about the thing
    // the screening actually flagged.
    final ids = assessment.ruleIds.toSet();

    if (ids.any((id) => id.startsWith('spo2'))) {
      questions.add(
        'Is breathing harder than usual, or harder when lying flat?',
      );
    }
    if (ids.any((id) => id.startsWith('temp'))) {
      questions.add('Any shivering, sweating at night, or recent travel?');
    }
    if (ids.any((id) => id.startsWith('hr_'))) {
      questions.add('Any racing heart, dizziness on standing, or fainting?');
    }
    if (ids.contains(RuleId.bpHigh) ||
        ids.contains(RuleId.bpExperimentalAdvisory)) {
      questions.add(
        'Ever been told the blood pressure was high, and is there '
        'medicine for it?',
      );
    }
    if (ids.any((id) => id.startsWith('glucose'))) {
      questions.add(
        'When was the last meal or sugary drink taken, and is there any history of diabetes or medication?',
      );
    }
    if (assessment.flags.contains(Vulnerability.pregnant)) {
      questions.add(
        'How many months pregnant, and has there been any bleeding '
        'or reduced movement?',
      );
    }
    if (assessment.flags.contains(Vulnerability.chronic)) {
      questions.add(
        'Which long-term condition, and has the usual medicine been '
        'taken?',
      );
    }
    if (assessment.symptoms.isEmpty) {
      questions.add('Does anything feel wrong, even if it seems small?');
    }

    return questions;
  }

  static String _flagLabel(Vulnerability flag) => switch (flag) {
    Vulnerability.elderly => 'older age',
    Vulnerability.infant => 'infant',
    Vulnerability.pregnant => 'pregnancy',
    Vulnerability.chronic => 'a long-term condition',
    Vulnerability.immunocompromised => 'weakened immunity',
  };

  static String _patternSynthesis(
    TriageAssessment assessment, {
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final ids = assessment.ruleIds.toSet();
    final s = assessment.sample;
    final notesCombined = [
      if (symptomNotes != null) symptomNotes,
      if (profile?.problems != null) profile!.problems!,
    ].join(' ');
    final notesLower = notesCombined.toLowerCase();
    final hints = <String>[];

    final hasHypoxia = ids.any((id) => id.startsWith('spo2_'));
    final hasFever = ids.any((id) => id.startsWith('temp_'));
    final hasTachy =
        ids.contains(RuleId.hrTachyWarning) ||
        ids.contains(RuleId.hrTachyCritical);
    final hasRespSymptom =
        assessment.symptoms.contains('Breathlessness') ||
        assessment.symptoms.contains('Cough') ||
        notesLower.contains('breath') ||
        notesLower.contains('cough');
    final hasChestPain =
        assessment.symptoms.contains('Chest discomfort') ||
        notesLower.contains('chest') ||
        notesLower.contains('pain');
    final hasDizziness =
        assessment.symptoms.contains('Dizziness') ||
        assessment.symptoms.contains('Vomiting') ||
        notesLower.contains('dizz') ||
        notesLower.contains('weak') ||
        notesLower.contains('vomit');

    if (hasChestPain) {
      hints.add(
        'Chest discomfort or pressure can reflect muscular strain, acid reflux, '
        'or cardiac ischaemia; a single-lead screening ECG cannot rule out a '
        'heart event, so persistent or spreading chest pain warrants prompt clinical review.',
      );
    }
    if (hasHypoxia && (hasFever || hasRespSymptom)) {
      hints.add(
        'Low blood oxygen paired with fever or breathing symptoms suggests respiratory stress (such as chest infection or airway inflammation) that needs medical examination.',
      );
    } else if (hasFever && hasTachy) {
      hints.add(
        'Elevated heart rate alongside fever is often a physiological fever/dehydration response (~10 BPM rise per 1°C); hydrate well and recheck pulse after cooling/rest.',
      );
    } else if (hasFever) {
      hints.add(
        'Temperature of ${s.temperatureC.toStringAsFixed(1)}°C with preserved oxygen suggests an acute febrile illness; monitor fluids and fever progression.',
      );
    } else if (hasDizziness) {
      hints.add(
        'Dizziness or fluid-loss symptoms often reflect dehydration, heat exposure, low intake, or blood-pressure shifts — hydrate orally and recheck while seated.',
      );
    } else if (assessment.scoringRules.isEmpty &&
        (assessment.symptoms.isNotEmpty || notesLower.trim().isNotEmpty)) {
      hints.add(
        'All measured sensor vitals sit within normal limits, so symptoms/notes reflect discomfort without acute vital instability right now — monitor at home and see a clinician if symptoms persist or worsen.',
      );
    }

    if (profile != null) {
      if (profile.bmi != null && profile.bmiBand != null) {
        if (profile.bmi! >= 30) {
          hints.add(
            'With BMI ${profile.bmi!.toStringAsFixed(1)} (${profile.bmiBand}), cardiovascular and respiratory workload can run higher at baseline — confirm BP with a cuff and monitor exercise/breathing tolerance.',
          );
        } else if (profile.bmi! < 18.5) {
          hints.add(
            'With BMI ${profile.bmi!.toStringAsFixed(1)} (${profile.bmiBand}), nutritional reserve is lower, making hydration and early clinical review for ongoing fever or fatigue more important.',
          );
        }
      }
      if (profile.conditions.isNotEmpty) {
        hints.add(
          'Known history (${profile.conditions.join(', ')}) lowers the margin for vital deviations — ensure regular medicines are not missed.',
        );
      }
    }

    if (symptomDuration != null && symptomDuration.trim().isNotEmpty) {
      hints.add('Recorded duration: ${symptomDuration.trim()}.');
    }
    if (symptomNotes != null && symptomNotes.trim().isNotEmpty) {
      hints.add('Recorded notes: "${symptomNotes.trim()}".');
    } else if (profile?.problems != null &&
        profile!.problems!.trim().isNotEmpty) {
      hints.add('Recorded prior complaint: "${profile.problems!.trim()}".');
    }
    return hints.join(' ');
  }

  /// Answers clinical follow-up questions deterministically from on-device
  /// screening rules and guideline citations when online Gemini AI is unavailable.
  static String answerClinicalQuestion({
    required TriageAssessment assessment,
    required String question,
    List<RetrievedChunk> retrieved = const [],
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final q = question.toLowerCase();
    final s = assessment.sample;
    final buf = StringBuffer();

    final wantsComprehensiveAnalysis =
        q.contains('what is my problem') ||
        q.contains("what's my problem") ||
        q.contains('what problem') ||
        q.contains('problem') ||
        q.contains('how am i') ||
        q.contains('analyze') ||
        q.contains('analyse') ||
        q.contains('everything') ||
        q.contains('all the data') ||
        q.contains('my data') ||
        q.contains('overall') ||
        q.contains('summary') ||
        q.contains('condition');

    final asksHeart =
        q.contains('heart') ||
        q.contains('pulse') ||
        q.contains('bpm') ||
        q.contains('ecg') ||
        q.contains('rate') ||
        q.contains('rhythm') ||
        q.contains('tachy') ||
        q.contains('brady') ||
        q.contains('palpitat') ||
        q.contains('दिल') ||
        q.contains('धड़कन') ||
        q.contains('হৃদ');
    final asksOxygen =
        q.contains('oxygen') ||
        q.contains('spo2') ||
        q.contains('breath') ||
        q.contains('hypox') ||
        q.contains('lung') ||
        q.contains('cough') ||
        q.contains('apnea') ||
        q.contains('सांस') ||
        q.contains('खांसी') ||
        q.contains('অক্সিজেন') ||
        q.contains('শ্বাস');
    final asksTemp =
        q.contains('temp') ||
        q.contains('fever') ||
        q.contains('heat') ||
        q.contains('hot') ||
        q.contains('cold') ||
        q.contains('chill') ||
        q.contains('बुखार') ||
        q.contains('জ্বর');
    final asksBp =
        q.contains('bp') ||
        q.contains('blood pressure') ||
        q.contains('hypertension') ||
        q.contains('systolic') ||
        q.contains('diastolic') ||
        q.contains('pressure');
    final asksSugar =
        q.contains('sugar') || q.contains('glucose') || q.contains('diabet');
    final asksBmi =
        q.contains('bmi') ||
        q.contains('weight') ||
        q.contains('height') ||
        q.contains('overweight') ||
        q.contains('underweight') ||
        q.contains('obesity');
    final asksChest = q.contains('chest') || q.contains('pain');
    final asksAction =
        q.contains('do') ||
        q.contains('next') ||
        q.contains('action') ||
        q.contains('step') ||
        q.contains('plan') ||
        q.contains('remedy') ||
        q.contains('care') ||
        q.contains('treatment');
    final asksUrgent =
        q.contains('hospital') ||
        q.contains('emergency') ||
        q.contains('danger') ||
        q.contains('doctor') ||
        q.contains('urgent') ||
        q.contains('risk');

    if (wantsComprehensiveAnalysis) {
      _writeFullClinicalAnalysis(
        buf,
        assessment: assessment,
        retrieved: retrieved,
        symptomDuration: symptomDuration,
        symptomNotes: symptomNotes,
        profile: profile,
      );
    } else if (asksChest) {
      buf.writeln('Chest Discomfort & Cardiac Safety Analysis:');
      buf.writeln(
        '• Measured Vitals: HR ${s.heartRateBpm > 0 ? '${s.heartRateBpm} BPM' : '—'}, SpO2 ${s.spo2Percent > 0 ? '${s.spo2Percent}%' : '—'}, Temp ${s.temperatureC > 0 ? '${s.temperatureC.toStringAsFixed(1)}°C' : '—'}.',
      );
      if (s.estimatedSystolic > 0 && s.estimatedDiastolic > 0) {
        buf.writeln(
          '• Cuffless BP Estimate: ${s.estimatedSystolic}/${s.estimatedDiastolic} mmHg (${s.bpConfidence}).',
        );
      }
      buf.writeln(
        '• Clinical Caution: Chest discomfort can arise from acid reflux, chest-wall muscle strain, infection, or reduced heart blood flow. Because a single-lead ECG cannot rule out a heart attack, seek urgent 12-lead ECG / hospital care if pain spreads to arm/jaw/back or comes with sweating or breathlessness.',
      );
    } else if (asksBp) {
      buf.writeln('Blood Pressure & Vascular Analysis:');
      if (s.estimatedSystolic > 0 && s.estimatedDiastolic > 0) {
        buf.writeln(
          '• Estimated BP (PTT-based): ${s.estimatedSystolic}/${s.estimatedDiastolic} mmHg (${s.bpConfidence}).',
        );
        if (s.estimatedSystolic >= 140 || s.estimatedDiastolic >= 90) {
          buf.writeln(
            '• Elevated Estimate: Should be verified with a properly seated cuff BP monitor after 5 minutes of quiet rest.',
          );
        } else {
          buf.writeln(
            '• Within usual resting screening bounds (<140/90 mmHg), subject to cuff verification.',
          );
        }
      } else {
        buf.writeln(
          '• Estimated BP: — (requires both simultaneous ECG & optical pulse measurements).',
        );
      }
      if (profile?.bmi != null) {
        buf.writeln(
          '• Profile Link: BMI is ${profile!.bmi!.toStringAsFixed(1)} (${profile.bmiBand ?? ''}); body mass, salt intake, stress, and existing conditions directly influence vascular pressure.',
        );
      }
    } else if (asksSugar) {
      buf.writeln('Blood Glucose & Metabolic Assessment:');
      if (s.estimatedGlucose > 0) {
        buf.writeln(
          '• Screening Glucose Estimate: ${s.estimatedGlucose} mg/dL (${s.glucoseConfidence}).',
        );
      } else {
        buf.writeln(
          '• Screening Glucose: — (experimental value not measured; always use a glucometer/lab test for blood sugar decisions).',
        );
      }
      buf.writeln(
        '• Guidance: If shakiness, sweating, or confusion appears, check blood sugar immediately with a fingerstick meter. Never adjust insulin or medicines without a real meter reading.',
      );
    } else if (asksBmi) {
      buf.writeln('Height, Weight & BMI Assessment:');
      if (profile != null && profile.bmi != null) {
        buf.writeln(
          '• Profile: Height ${profile.heightCm?.toStringAsFixed(0) ?? '—'} cm, Weight ${profile.weightKg?.toStringAsFixed(1) ?? '—'} kg → BMI ${profile.bmi!.toStringAsFixed(1)} (${profile.bmiBand}).',
        );
        buf.writeln(
          '• How this connects to your vitals: ${s.heartRateBpm > 0 ? 'Resting HR is ${s.heartRateBpm} BPM' : 'Pulse not measured'}${s.estimatedSystolic > 0 ? ' and cuffless BP estimate is ${s.estimatedSystolic}/${s.estimatedDiastolic} mmHg' : ''}. Healthy weight, balanced hydration, and daily walking help reduce resting cardiac workload.',
        );
      } else {
        buf.writeln(
          '• Height and weight are not filled in on this record yet. Open your profile to save Height (cm) and Weight (kg) so BMI and cardiovascular strain context are included automatically.',
        );
      }
    } else if (asksHeart) {
      buf.writeln('Heart Rate & Cardiac Rhythm Analysis:');
      if (s.heartRateBpm > 0) {
        buf.writeln(
          '• Measured Heart Rate: ${s.heartRateBpm} BPM (Normal adult resting range: 60–100 BPM).',
        );
        if (s.heartRateBpm > 100) {
          buf.writeln(
            '• Tachycardia Note: Heart rate is elevated above 100 BPM. Common causes include fever, dehydration, anxiety, physical exertion, or cardiac rhythm irregularities.',
          );
        } else if (s.heartRateBpm < 50) {
          buf.writeln(
            '• Bradycardia Note: Heart rate is below 50 BPM. Common in well-conditioned athletes, but if accompanied by dizziness, syncope, or fatigue, clinical review is recommended.',
          );
        } else {
          buf.writeln(
            '• Rhythm is within standard physiological resting parameters.',
          );
        }
      } else {
        buf.writeln('• Heart Rate: — (not measured yet in this screening).');
      }
      if (s.rrIntervalMs > 0) {
        buf.writeln(
          '• R-R Interval: ${s.rrIntervalMs} ms (ECG signal quality ${(s.ecgSignalQuality * 100).round()}%).',
        );
      }
      buf.writeln(
        '• Recommendation: If experiencing chest discomfort, lightheadedness, or shortness of breath, consult a medical professional immediately.',
      );
    } else if (asksOxygen) {
      buf.writeln('Blood Oxygen (SpO2) & Breathing Assessment:');
      if (s.spo2Percent > 0) {
        buf.writeln(
          '• Current SpO2 Saturation: ${s.spo2Percent}% (Optimal clinical baseline: 95–100%).',
        );
        if (s.spo2Percent < 90) {
          buf.writeln(
            '• CRITICAL HYPOXIA: Oxygen saturation below 90% is a medical red flag requiring prompt clinical intervention and supplemental oxygen evaluation.',
          );
        } else if (s.spo2Percent < 95) {
          buf.writeln(
            '• Mild Desaturation: Value is between 90–94%. Check sensor seating, warm fingers, sit upright, and re-screen in 5 minutes.',
          );
        } else {
          buf.writeln(
            '• Oxygenation is well-maintained and within the healthy therapeutic window.',
          );
        }
      } else {
        buf.writeln('• Current SpO2 Saturation: — (not measured yet).');
      }
      if (assessment.symptoms.contains('Cough') || q.contains('cough')) {
        buf.writeln(
          '• Cough Care: Keep well hydrated with warm fluids, elevate pillows when resting, and get a doctor exam if fever, wheezing, or chest pain accompanies the cough.',
        );
      }
    } else if (asksTemp) {
      buf.writeln('Body Temperature Evaluation:');
      if (s.temperatureC > 0) {
        buf.writeln(
          '• Measured Temperature: ${s.temperatureC.toStringAsFixed(1)}°C / ${(s.temperatureC * 9 / 5 + 32).toStringAsFixed(1)}°F.',
        );
        if (s.temperatureC >= 38.0) {
          buf.writeln(
            '• Pyrexia (Fever) Detected: Ensure adequate hydration with ORS or clean fluids, rest in a cool shaded area, and seek primary health guidance if fever persists or climbs.',
          );
        } else if (s.temperatureC < 35.5) {
          buf.writeln(
            '• Hypothermia Warning: Temperature is subnormal. Keep patient warm with dry blankets and confirm with an axillary thermometer.',
          );
        } else {
          buf.writeln('• Body temperature is normothermic.');
        }
      } else {
        buf.writeln('• Measured Temperature: — (not measured yet).');
      }
    } else if (asksAction) {
      buf.writeln('Recommended Action Plan:');
      buf.writeln(
        _nextSteps(
          assessment,
          retrieved,
          symptomDuration: symptomDuration,
          symptomNotes: symptomNotes,
          profile: profile,
        ),
      );
    } else if (asksUrgent) {
      buf.writeln('Urgent Warning Signs & Escalation Criteria:');
      buf.writeln(_whenToEscalate(assessment.band, assessment));
    } else {
      _writeFullClinicalAnalysis(
        buf,
        assessment: assessment,
        retrieved: retrieved,
        symptomDuration: symptomDuration,
        symptomNotes: symptomNotes,
        profile: profile,
      );
    }

    if (profile != null &&
        !profile.isEmpty &&
        !wantsComprehensiveAnalysis &&
        !asksBmi) {
      buf.writeln('\nPatient Profile Context: ${profile.toPromptSummary()}');
    }

    if (!wantsComprehensiveAnalysis &&
        ((symptomDuration != null && symptomDuration.trim().isNotEmpty) ||
            (symptomNotes != null && symptomNotes.trim().isNotEmpty) ||
            assessment.symptoms.isNotEmpty)) {
      buf.writeln('\nRecorded Symptom & Notes Context:');
      if (assessment.symptoms.isNotEmpty) {
        buf.writeln('• Symptoms: ${assessment.symptoms.join(', ')}');
      }
      if (symptomDuration != null && symptomDuration.trim().isNotEmpty) {
        buf.writeln('• Duration: ${symptomDuration.trim()}');
      }
      if (symptomNotes != null && symptomNotes.trim().isNotEmpty) {
        buf.writeln('• Notes: "${symptomNotes.trim()}"');
      }
    }

    if (!wantsComprehensiveAnalysis && !asksAction && retrieved.isNotEmpty) {
      final hit = retrieved.first;
      buf.writeln(
        '\nReference Guideline (${hit.chunk.citation}): ${hit.chunk.body.trim()}',
      );
    }

    buf.writeln(
      '\nNote: On-device screening guidance based on deterministic ICMR/WHO triage protocols. Not an autonomous clinical diagnosis.',
    );
    return buf.toString().trim();
  }

  static void _writeFullClinicalAnalysis(
    StringBuffer buf, {
    required TriageAssessment assessment,
    List<RetrievedChunk> retrieved = const [],
    String? symptomDuration,
    String? symptomNotes,
    PatientProfileContext? profile,
  }) {
    final s = assessment.sample;
    final ecgLabel = EcgClassifier.classify(
      heartRate: s.heartRateBpm,
      quality: s.ecgSignalQuality,
      rrIntervalMs: s.rrIntervalMs,
    );
    final notesText = (symptomNotes != null && symptomNotes.trim().isNotEmpty)
        ? symptomNotes.trim()
        : profile?.problems?.trim();
    final bandLabel = switch (assessment.band) {
      RiskBand.green => 'Normal (Low Risk)',
      RiskBand.yellow => 'Needs Attention (Moderate Risk)',
      RiskBand.red => 'Urgent (High Risk)',
    };
    buf.writeln('Screening & Health Analysis:');
    buf.writeln('• Overall Status: $bandLabel — Score ${assessment.score}/100');
    if (profile != null && !profile.isEmpty) {
      buf.writeln('• Patient Profile: ${profile.toPromptSummary()}');
    }
    buf.writeln('• Measured Vitals:');
    buf.writeln(
      '  - Pulse / Heart Rate: ${s.heartRateBpm > 0 ? '${s.heartRateBpm} BPM' : '— (not measured)'}',
    );
    buf.writeln(
      '  - Blood Oxygen (SpO2): ${s.spo2Percent > 0 ? '${s.spo2Percent}%' : '— (not measured)'}',
    );
    buf.writeln(
      '  - Body Temperature: ${s.temperatureC > 0 ? '${s.temperatureC.toStringAsFixed(1)}°C (${(s.temperatureC * 9 / 5 + 32).toStringAsFixed(1)}°F)' : '— (not measured)'}',
    );
    buf.writeln(
      '  - ECG Rhythm: ${s.ecgSignalQuality > 0 ? '$ecgLabel (${(s.ecgSignalQuality * 100).round()}% quality${s.rrIntervalMs > 0 ? ', RR ${s.rrIntervalMs} ms' : ''})' : '— (not measured)'}',
    );
    if (s.estimatedSystolic > 0 && s.estimatedDiastolic > 0) {
      buf.writeln(
        '  - Estimated BP: ${s.estimatedSystolic}/${s.estimatedDiastolic} mmHg (${s.bpConfidence})',
      );
    }

    buf.writeln(
      '• Symptoms: ${assessment.symptoms.isEmpty ? 'None selected' : assessment.symptoms.join(', ')}',
    );
    buf.writeln(
      '• How Long (Duration): ${symptomDuration != null && symptomDuration.trim().isNotEmpty ? symptomDuration.trim() : 'Not specified'}',
    );
    if (notesText != null && notesText.isNotEmpty) {
      buf.writeln('• Your Notes & Complaints: "$notesText"');
    }

    buf.writeln('\nClinical Findings & What This Means:');
    buf.writeln(
      _whyThisLevel(
        assessment,
        symptomDuration: symptomDuration,
        symptomNotes: notesText,
        profile: profile,
      ),
    );
    final synthesis = _patternSynthesis(
      assessment,
      symptomDuration: symptomDuration,
      symptomNotes: notesText,
      profile: profile,
    );
    if (synthesis.isNotEmpty) {
      buf.writeln('\nInterpretation: $synthesis');
    }
    buf.writeln('\nRecommended Next Steps:');
    buf.writeln(assessment.recommendedAction);
    if (retrieved.isNotEmpty) {
      buf.writeln('\nRelevant Reference Guidelines:');
      for (final r in retrieved.take(2)) {
        buf.writeln(
          '• ${r.chunk.title}: ${r.chunk.body.trim()} (${r.chunk.citation})',
        );
      }
    }
  }

  /// On-device conversational screening assistant and fallback when Gemini is
  /// unavailable or offline mode is active.
  static String chatFallback({
    Screening? latest,
    TriageAssessment? assessment,
    PatientProfileContext? profile,
    List<Screening> recentHistory = const [],
    bool grounded = false,
    bool onlineAttempted = false,
    String? question,
    List<String> symptoms = const [],
    String? symptomDuration,
    String? symptomNotes,
    List<RetrievedChunk> retrieved = const [],
  }) {
    final buf = StringBuffer();
    final q = question?.toLowerCase() ?? '';
    final hr = latest?.heartRate ?? assessment?.sample.heartRateBpm ?? 0;
    final spo2 = latest?.spo2 ?? assessment?.sample.spo2Percent ?? 0;
    final temp = latest?.temperature ?? assessment?.sample.temperatureC ?? 0.0;
    final sysBp =
        latest?.estimatedSystolic ?? assessment?.sample.estimatedSystolic ?? 0;
    final diaBp =
        latest?.estimatedDiastolic ??
        assessment?.sample.estimatedDiastolic ??
        0;
    final dur = (symptomDuration != null && symptomDuration.trim().isNotEmpty)
        ? symptomDuration.trim()
        : latest?.symptomDuration;
    final notes = (symptomNotes != null && symptomNotes.trim().isNotEmpty)
        ? symptomNotes.trim()
        : (latest?.symptomNotes != null &&
                  latest!.symptomNotes!.trim().isNotEmpty
              ? latest.symptomNotes!.trim()
              : profile?.problems?.trim());
    final allSymptoms = <String>{
      ...symptoms,
      if (latest != null) ...latest.symptoms,
      if (assessment != null) ...assessment.symptoms,
    };

    if (onlineAttempted) {
      buf.writeln('Offline on-device analysis (online AI did not respond):');
    }

    final wantsOverview =
        q.contains('problem') ||
        q.contains('everything') ||
        q.contains('analyze') ||
        q.contains('analyse') ||
        q.contains('overall') ||
        q.contains('how am i');

    if (!wantsOverview &&
        (q.contains('heart') ||
            q.contains('pulse') ||
            q.contains('ecg') ||
            q.contains('palpitat') ||
            q.contains('दिल') ||
            q.contains('धड़कन') ||
            q.contains('হৃদ'))) {
      buf.writeln('Cardiac & Pulse Guidance:');
      if (hr > 0) {
        buf.writeln('• Latest Recorded Heart Rate: $hr BPM.');
      }
      if (latest != null && latest.ecgRhythm != 'UNKNOWN') {
        buf.writeln('• Latest ECG Rhythm: ${latest.ecgRhythm}.');
      }
      buf.writeln('• Normal resting heart rate range is 60–100 BPM.');
      buf.writeln(
        '• Heart rate above 100 at rest is tachycardia; below 50 is bradycardia.',
      );
      buf.writeln(
        '• For persistent palpitations, chest tightness, or irregular beats, consult a physician promptly.\n',
      );
    } else if (!wantsOverview &&
        (q.contains('oxygen') ||
            q.contains('spo2') ||
            q.contains('breath') ||
            q.contains('cough') ||
            q.contains('सांस') ||
            q.contains('শ্বাস'))) {
      buf.writeln('Oxygen Saturation (SpO2) Guidance:');
      if (spo2 > 0) {
        buf.writeln('• Latest Recorded SpO2: $spo2% (Normal baseline: ≥95%).');
      }
      buf.writeln(
        '• SpO2 below 94% indicates hypoxemia; below 90% is a medical emergency requiring oxygen support.\n',
      );
    } else if (!wantsOverview &&
        (q.contains('fever') ||
            q.contains('temp') ||
            q.contains('heat') ||
            q.contains('बुखार') ||
            q.contains('জ্বর'))) {
      buf.writeln('Body Temperature & Fever Guidance:');
      if (temp > 0) {
        buf.writeln(
          '• Latest Recorded Temperature: ${temp.toStringAsFixed(1)}°C.',
        );
      }
      buf.writeln(
        '• Temperatures ≥38.0°C (100.4°F) represent fever. Maintain hydration, rest, and cooling measures.\n',
      );
    } else if (!wantsOverview &&
        (q.contains('bp') ||
            q.contains('blood pressure') ||
            q.contains('pressure'))) {
      buf.writeln('Blood Pressure Context:');
      if (sysBp > 0 && diaBp > 0) {
        buf.writeln(
          '• Latest PTT Cuffless BP Estimate: $sysBp/$diaBp mmHg (confirm with an arm cuff after 5 minutes of rest).',
        );
      } else {
        buf.writeln('• Latest BP Estimate: — (no PTT pair captured yet).');
      }
      buf.writeln();
    } else if (!wantsOverview &&
        (q.contains('bmi') || q.contains('weight') || q.contains('height'))) {
      buf.writeln('Body Mass & Profile Context:');
      if (profile?.bmi != null) {
        buf.writeln(
          '• Height ${profile!.heightCm?.toStringAsFixed(0) ?? '—'} cm, '
          'Weight ${profile.weightKg?.toStringAsFixed(1) ?? '—'} kg → '
          'BMI ${profile.bmi!.toStringAsFixed(1)} (${profile.bmiBand}).',
        );
      } else {
        buf.writeln(
          '• Height and weight are not set on the profile yet; update them to compute BMI.',
        );
      }
      buf.writeln();
    }

    if (assessment != null) {
      _writeFullClinicalAnalysis(
        buf,
        assessment: assessment,
        retrieved: retrieved,
        symptomDuration: dur,
        symptomNotes: notes,
        profile: profile,
      );
      if (recentHistory.length >= 2) {
        final prev = recentHistory[1];
        buf.writeln(
          '\n• Trend vs Earlier Visit: Prev '
          'HR ${prev.heartRate > 0 ? '${prev.heartRate} BPM' : '—'}, '
          'SpO2 ${prev.spo2 > 0 ? '${prev.spo2}%' : '—'}, '
          'Temp ${prev.temperature > 0 ? '${prev.temperature.toStringAsFixed(1)}°C' : '—'} '
          '(${prev.riskLevel} ${prev.riskScore}/100).',
        );
      }
      buf.writeln();
    } else if (latest != null) {
      final reconstructedSample = HealthSample(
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
        bpConfidence: latest.bpConfidence,
        estimatedGlucose: latest.estimatedGlucose,
        glucoseConfidence: latest.glucoseConfidence,
        batteryPercent: 100,
        isDemo: latest.isDemo,
      );
      final synthesizedAssessment = RiskEngine.assess(
        sample: reconstructedSample,
        symptoms: allSymptoms.toList(),
        age: profile?.age ?? 30,
      );
      if (profile != null && !profile.isEmpty) {
        buf.writeln('Patient Profile: ${profile.toPromptSummary()}');
      }
      buf.writeln('Based on the latest screening on file:');
      buf.writeln(
        '• Heart Rate: ${hr > 0 ? '$hr BPM' : '—'}, '
        'SpO2: ${spo2 > 0 ? '$spo2%' : '—'}, '
        'Temperature: ${temp > 0 ? '${temp.toStringAsFixed(1)}°C' : '—'}'
        '${sysBp > 0 && diaBp > 0 ? ', BP est: $sysBp/$diaBp mmHg' : ''}'
        '${latest.ecgRhythm != 'UNKNOWN' ? ', ECG: ${latest.ecgRhythm}' : ''}.',
      );
      buf.writeln(
        '• Risk Band: ${latest.riskLevel} (Score: ${latest.riskScore}/100).',
      );
      if (latest.triggeredRules.isNotEmpty) {
        buf.writeln('• Key Findings: ${latest.triggeredRules.join(', ')}.');
      }
      if (allSymptoms.isNotEmpty) {
        buf.writeln('• Reported Symptoms: ${allSymptoms.join(', ')}.');
      }
      if (dur != null && dur.trim().isNotEmpty) {
        buf.writeln('• Symptom Duration (How long): ${dur.trim()}.');
      }
      if (notes != null && notes.trim().isNotEmpty) {
        buf.writeln('• Your Notes & Complaints: "${notes.trim()}".');
      }
      final synthesis = _patternSynthesis(
        synthesizedAssessment,
        symptomDuration: dur,
        symptomNotes: notes,
        profile: profile,
      );
      if (synthesis.isNotEmpty) {
        buf.writeln('• Pattern Interpretation: $synthesis');
      }
      if (recentHistory.length >= 2) {
        final prev = recentHistory[1];
        buf.writeln(
          '• Trend vs Earlier Visit: Prev '
          'HR ${prev.heartRate > 0 ? '${prev.heartRate} BPM' : '—'}, '
          'SpO2 ${prev.spo2 > 0 ? '${prev.spo2}%' : '—'}, '
          'Temp ${prev.temperature > 0 ? '${prev.temperature.toStringAsFixed(1)}°C' : '—'} '
          '(${prev.riskLevel} ${prev.riskScore}/100).',
        );
      }
      if (latest.recommendedAction.isNotEmpty) {
        buf.writeln('• Recommended Action: ${latest.recommendedAction}');
      }
      if (retrieved.isNotEmpty) {
        buf.writeln('\nRelevant Reference Guidelines:');
        for (final r in retrieved.take(2)) {
          buf.writeln(
            '• ${r.chunk.title}: ${r.chunk.body.trim()} (${r.chunk.citation})',
          );
        }
      }
      buf.writeln();
    } else {
      if (profile != null && !profile.isEmpty) {
        buf.writeln('Patient Profile on File: ${profile.toPromptSummary()}');
      }
      if (allSymptoms.isNotEmpty) {
        buf.writeln('Reported Symptoms: ${allSymptoms.join(', ')}.');
      }
      if (dur != null && dur.isNotEmpty) {
        buf.writeln('Symptom Duration: $dur.');
      }
      if (notes != null && notes.isNotEmpty) {
        buf.writeln('Your Notes: "$notes".');
      }
      if (retrieved.isNotEmpty) {
        buf.writeln('\nRelevant Reference Guidelines:');
        for (final r in retrieved.take(2)) {
          buf.writeln(
            '• ${r.chunk.title}: ${r.chunk.body.trim()} (${r.chunk.citation})',
          );
        }
      }
      buf.write(
        '\nNo vital screening is saved on this device yet. Run "Start Today\'s Check" to measure your pulse, SpO2, and temperature so I can analyze your readings with your symptoms.\n\n',
      );
    }

    buf.write(
      'General clinical advice:\n'
      '- For red-flag signs (chest pain, severe breathlessness, bluish lips, confusion, convulsions) seek immediate hospital care.\n'
      '- Re-screen whenever physical symptoms change.\n'
      '- For medication dosages or diagnostic confirmation, consult a qualified clinician.\n'
      '- Screening aid only — not a medical diagnosis; fixed rules determine triage bands.',
    );
    return buf.toString();
  }
}
