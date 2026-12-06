// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appName => 'স্বাস্থ্যসেতু AI';

  @override
  String get bootstrapping => 'অফলাইন ডেটা প্রস্তুত করা হচ্ছে…';

  @override
  String get actionBack => 'পিছনে';

  @override
  String get actionCancel => 'বাতিল';

  @override
  String get actionContinue => 'এগিয়ে যান';

  @override
  String get actionSave => 'সংরক্ষণ';

  @override
  String get actionRetry => 'আবার চেষ্টা করুন';

  @override
  String get actionClose => 'বন্ধ করুন';

  @override
  String get actionChange => 'বদলান';

  @override
  String get actionDone => 'সম্পন্ন';

  @override
  String get actionAdd => 'যোগ করুন';

  @override
  String get notMeasured => 'মাপা হয়নি';

  @override
  String get loading => 'লোড হচ্ছে…';

  @override
  String get dbUnavailable =>
      'স্থানীয় ডেটাবেস সাড়া দেয়নি। কোনো তথ্য হারায়নি।';

  @override
  String get navHome => 'হোম';

  @override
  String get navPatients => 'রোগী';

  @override
  String get navScreening => 'নতুন স্ক্রিনিং';

  @override
  String get navHistory => 'ইতিহাস';

  @override
  String get navDevices => 'ডিভাইস';

  @override
  String get navSync => 'আপলোড বাকি';

  @override
  String get navCommunity => 'সম্প্রদায়';

  @override
  String get navSettings => 'সেটিংস';

  @override
  String get navSos => 'জরুরি SOS';

  @override
  String get homeOverview => 'সারসংক্ষেপ';

  @override
  String get homeQuickActions => 'দ্রুত কাজ';

  @override
  String get homeStatToday => 'আজ';

  @override
  String get homeStatPending => 'আপলোড বাকি';

  @override
  String get homeStatHighRisk => 'উচ্চ ঝুঁকি';

  @override
  String get homeStatPatients => 'সক্রিয় রোগী';

  @override
  String get homeLastScreening => 'শেষ স্ক্রিনিং';

  @override
  String get homeNoScreeningsYet =>
      'এই ফোনে এখনো কোনো স্ক্রিনিং নথিভুক্ত হয়নি।';

  @override
  String get homeDisclaimer =>
      'এই অ্যাপ স্বাস্থ্যকর্মীর বিচারে সহায়তা করে। এটি রোগ নির্ণয় করে না এবং চিকিৎসকের বিকল্প নয়।';

  @override
  String get patientsTitle => 'রোগী';

  @override
  String get patientsSearchHint => 'নাম, আইডি বা গ্রাম খুঁজুন';

  @override
  String get patientsNoneYet => 'এখনো কোনো রোগী নেই';

  @override
  String get patientsNoneYetBody =>
      'স্ক্রিনিং শুরু করতে প্রথম রোগী যোগ করুন। সবকিছু এই ফোনেই থাকে।';

  @override
  String get patientsNoMatches => 'কিছু মেলেনি';

  @override
  String get patientsAdd => 'রোগী যোগ করুন';

  @override
  String get patientsNeverScreened => 'কখনো স্ক্রিনিং হয়নি';

  @override
  String patientAge(int years) {
    return 'বয়স $years';
  }

  @override
  String get screeningNewTitle => 'নতুন স্ক্রিনিং';

  @override
  String get screeningSelectPatient => 'রোগী বাছুন';

  @override
  String get screeningSelectDevice => 'ডিভাইস বাছুন';

  @override
  String get screeningScanForDevices => 'ডিভাইস খুঁজুন';

  @override
  String get screeningUseDemoDevice => 'ডেমো ডিভাইস ব্যবহার করুন';

  @override
  String get screeningChangeDevice => 'ডিভাইস বদলান';

  @override
  String get screeningDisconnect => 'সংযোগ বিচ্ছিন্ন করুন';

  @override
  String get screeningStart => 'স্ক্রিনিং শুরু করুন';

  @override
  String get screeningStepPlaceFinger => 'সেন্সরে আঙুল রাখুন';

  @override
  String get screeningStepAttachElectrodes => 'ECG ইলেকট্রোড লাগান';

  @override
  String get screeningStepRemainStill => 'স্থির থাকুন';

  @override
  String get screeningStepMeasureTemperature => 'তাপমাত্রা মাপুন';

  @override
  String get screeningLiveTitle => 'লাইভ ভাইটালস';

  @override
  String get screeningEcgTitle => 'ECG লাইভ দৃশ্য';

  @override
  String get screeningWaitingForBoard =>
      'সেন্সর বোর্ড থেকে রিডিংয়ের অপেক্ষায়…';

  @override
  String get screeningNoBoard =>
      'কোনো সেন্সর বোর্ড যুক্ত নেই, তাই এই সংখ্যাগুলো অ্যাপের তৈরি। এগুলো কোনো রোগীর রিডিং নয়।';

  @override
  String get screeningNoSample =>
      'ত্রুটি: কোনো স্বাস্থ্য রিডিং পাওয়া যায়নি। অনুগ্রহ করে আগে স্ক্রিনিং সম্পূর্ণ করুন।';

  @override
  String get screeningDemoBadge => 'ডেমো';

  @override
  String get screeningLiveBadge => 'লাইভ';

  @override
  String get screeningStop => 'থামিয়ে এগিয়ে যান';

  @override
  String get vitalHeartRate => 'হৃৎস্পন্দন';

  @override
  String get vitalSpo2 => 'অক্সিজেন (SpO₂)';

  @override
  String get vitalTemperature => 'তাপমাত্রা';

  @override
  String get vitalBloodPressure => 'রক্তচাপ';

  @override
  String get vitalRespiration => 'শ্বাসের হার';

  @override
  String get vitalEcgRhythm => 'ছন্দ';

  @override
  String get vitalSignalQuality => 'সিগন্যালের মান';

  @override
  String get symptomsTitle => 'উপসর্গ';

  @override
  String get symptomFever => 'জ্বর';

  @override
  String get symptomCough => 'কাশি';

  @override
  String get symptomDizziness => 'মাথা ঘোরা';

  @override
  String get symptomHeadache => 'মাথাব্যথা';

  @override
  String get symptomBreathlessness => 'শ্বাসকষ্ট';

  @override
  String get symptomChestDiscomfort => 'বুকে অস্বস্তি';

  @override
  String get symptomFatigue => 'ক্লান্তি';

  @override
  String get symptomVomiting => 'বমি';

  @override
  String get symptomDiarrhea => 'ডায়রিয়া';

  @override
  String get symptomBodyPain => 'শরীর ব্যথা';

  @override
  String get symptomSoreThroat => 'গলা ব্যথা';

  @override
  String get symptomOther => 'অন্যান্য';

  @override
  String get symptomsSelectTitle => 'উপসর্গ বাছুন';

  @override
  String get symptomsSelectSubtitle =>
      'এই স্ক্রিনিংয়ে রোগী যা যা জানিয়েছেন সব বাছুন';

  @override
  String get symptomsDuration => 'কত দিন ধরে';

  @override
  String get symptomsNotes => 'অন্যান্য মন্তব্য (ঐচ্ছিক)';

  @override
  String get symptomsNotesHint => 'আর কিছু লিখে রাখার মতো…';

  @override
  String get symptomsContinue => 'ট্রায়াজে যান';

  @override
  String get symptomsNoneReported => 'কোনো উপসর্গ জানানো হয়নি';

  @override
  String get durationUnder24h => '২৪ ঘণ্টার কম';

  @override
  String get duration1to3Days => '১–৩ দিন';

  @override
  String get duration4to7Days => '৪–৭ দিন';

  @override
  String get duration1to2Weeks => '১–২ সপ্তাহ';

  @override
  String get durationOver2Weeks => '২ সপ্তাহের বেশি';

  @override
  String get triageTitle => 'ট্রায়াজ ফলাফল';

  @override
  String get triageBandGreen => 'স্বাভাবিক';

  @override
  String get triageBandYellow => 'নজর দেওয়া দরকার';

  @override
  String get triageBandRed => 'জরুরি';

  @override
  String get triageBandGreenShort => 'স্বাভাবিক';

  @override
  String get triageBandYellowShort => 'নজর দিন';

  @override
  String get triageBandRedShort => 'জরুরি';

  @override
  String get triageRecommendedAction => 'এখন কী করবেন';

  @override
  String get triageWhyThisBand => 'কেন এই ফলাফল';

  @override
  String get triageExplainThis => 'ব্যাখ্যা করুন';

  @override
  String get triageSaveScreening => 'স্ক্রিনিং সংরক্ষণ করুন';

  @override
  String get triageSaved => 'স্ক্রিনিং এই ফোনে সংরক্ষিত হয়েছে';

  @override
  String get triageDemoMode => 'ডেমো মোড - অনুকরণ করা ফলাফল';

  @override
  String get triageRiskScore => 'ঝুঁকি স্কোর - 0 থেকে 100';

  @override
  String get triageScoreCaption => 'স্ক্রিনিং স্কোর';

  @override
  String get triageEscalation => 'এস্কেলেশন:';

  @override
  String get triageRulesNone =>
      'কোনো ঝুঁকি নিয়ম সক্রিয় হয়নি। সব ভাইটালস স্বাভাবিক স্ক্রিনিং সীমার মধ্যে আছে।';

  @override
  String get triageRulesTriggered => 'সক্রিয় নিয়ম';

  @override
  String get triageDerivedEstimates => 'অনুমান করা মান';

  @override
  String get triageExperimental => 'পরীক্ষামূলক';

  @override
  String get triageDerivedDisclaimer =>
      'পালস টাইমিং থেকে অনুমান করা - চিকিৎসার আগে ক্যালিব্রেট করা যন্ত্র দিয়ে নিশ্চিত করুন।';

  @override
  String get triageReportedSymptoms => 'জানানো লক্ষণ';

  @override
  String get triageSendSos => 'জরুরি SOS পাঠান';

  @override
  String triageSosCancelNote(int seconds) {
    return 'কিছু পাঠানোর আগে বাতিল করতে আপনি $seconds সেকেন্ড পাবেন।';
  }

  @override
  String get triageDoctorReferral => 'ডাক্তার রেফারেল স্লিপ';

  @override
  String get triageFinish => 'সমাপ্ত';

  @override
  String get vitalEcgQuality => 'ECG মান';

  @override
  String get vitalOutOfRange => 'সীমার বাইরে';

  @override
  String get patientWalkIn => 'ওয়াক-ইন রোগী';

  @override
  String get triageMeasuredVitals => 'মাপা ভাইটালস';

  @override
  String get triageAshaGuidance => 'আশা কর্মীর ভাষায় অডিও নির্দেশনা';

  @override
  String get todayNoCheck => 'আমি কি আজ ঠিক আছি?';

  @override
  String get todayNoCheckBody =>
      'আজ এখনো কোনো পরীক্ষা হয়নি। এক মিনিটের রিডিংয়েই উত্তর পাবেন।';

  @override
  String get todayStartCheck => 'আজকের পরীক্ষা শুরু করুন';

  @override
  String get todayOk => 'আপনি আজ ঠিক আছেন';

  @override
  String get todayAttention => 'আজ কিছু বিষয়ে নজর দেওয়া দরকার';

  @override
  String get todayUrgent => 'আজই সাহায্য নিন';

  @override
  String get todayViewResult => 'সম্পূর্ণ ফলাফল দেখুন';

  @override
  String get patientHomeTitle => 'আমার স্বাস্থ্য';

  @override
  String get aiChat => 'AI চ্যাট';

  @override
  String get greetingMorning => 'সুপ্রভাত';

  @override
  String get greetingAfternoon => 'নমস্কার / শুভ অপরাহ্ণ';

  @override
  String get greetingEvening => 'শুভ সন্ধ্যা';

  @override
  String get patientHomeTagline =>
      'যেকোনো সময় পরীক্ষা করুন — প্রায় এক মিনিট লাগে।';

  @override
  String get deviceConnecting => 'সংযোগ হচ্ছে…';

  @override
  String get deviceNotConnected => 'ডিভাইস সংযুক্ত নয়';

  @override
  String deviceReadyBattery(int percent) {
    return 'প্রস্তুত — ব্যাটারি $percent%';
  }

  @override
  String get deviceKeepNearby => 'ডিভাইসটি কাছেই রাখুন';

  @override
  String get deviceConnectHint => 'শুরু করতে ESP32 সেন্সর সংযুক্ত করুন';

  @override
  String get startHealthCheck => 'স্বাস্থ্য পরীক্ষা শুরু করুন';

  @override
  String get connectMyDevice => 'আমার ডিভাইস সংযুক্ত করুন';

  @override
  String get tryWithDemoData => 'কাছে ডিভাইস নেই? ডেমো ডেটা দিয়ে দেখুন';

  @override
  String get myLatestResult => 'আমার সাম্প্রতিক ফলাফল';

  @override
  String get noChecksYet => 'এখনো কোনো পরীক্ষা নেই';

  @override
  String get noChecksYetBody =>
      'আপনার প্রথম রিডিং এখানে দেখা যাবে, সঙ্গে সহজ ভাষায় অর্থ এবং বাড়িতে নিরাপদ যত্নের পরামর্শ থাকবে।';

  @override
  String get vitalGlucose => 'গ্লুকোজ (অনুমান)';

  @override
  String get explainMeaning => 'আমার জন্য এর অর্থ কী?';

  @override
  String get fullReport => 'সম্পূর্ণ রিপোর্ট';

  @override
  String get shareWithDoctor => 'ডাক্তারের সাথে শেয়ার করুন';

  @override
  String get myTrends => 'আমার প্রবণতা';

  @override
  String get healthGuides => 'স্বাস্থ্য নির্দেশিকা';

  @override
  String get myProfile => 'আমার প্রোফাইল';

  @override
  String get sexFemale => 'মহিলা';

  @override
  String get sexMale => 'পুরুষ';

  @override
  String get sexOther => 'অন্যান্য';

  @override
  String get feelingUnwell => 'খুব বেশি অসুস্থ লাগছে কি?';

  @override
  String get sosExplainer =>
      'আপনার জরুরি যোগাযোগে সতর্কবার্তা পাঠায় এবং দ্রুত সাহায্যের ধাপ দেখায়।';

  @override
  String get patientHomeDisclaimer =>
      'এই অ্যাপ কেবল স্ক্রিনিংয়ে সাহায্য করে — এটি রোগ নির্ণয় করে না। ঘরোয়া পরামর্শ কেবল সাধারণ ফলাফলের ক্ষেত্রে প্রযোজ্য; লাল ফলাফল এলে এখনই নার্স বা ডাক্তারের কাছে যান।';

  @override
  String get profileLoadError => 'আপনার প্রোফাইল লোড করা যায়নি।';

  @override
  String get editMyProfile => 'আমার প্রোফাইল সম্পাদনা করুন';

  @override
  String get signOut => 'সাইন আউট';

  @override
  String get screeningExitTitle => 'এই স্ক্রিনিং ছেড়ে দেবেন?';

  @override
  String get screeningExitBody =>
      'ফলাফল স্ক্রিন পর্যন্ত কিছুই সংরক্ষিত হয় না। এখন বেরিয়ে গেলে মাপা রিডিং মুছে যাবে।';

  @override
  String get screeningExitLeave => 'ছেড়ে দিন';

  @override
  String get screeningExitStay => 'থাকুন';

  @override
  String get triageNotADiagnosis =>
      'এটি নির্দিষ্ট নিয়মভিত্তিক ট্রায়াজ সহায়তা, রোগ নির্ণয় নয়।';

  @override
  String get escalationEmergency => 'এখনই চিকিৎসা নিন';

  @override
  String get escalationClinicVisit => 'ক্লিনিকে দেখান';

  @override
  String get escalationFollowUp => 'পরে আবার দেখুন';

  @override
  String get escalationRoutine => 'নিয়মিত পর্যবেক্ষণ';

  @override
  String get rhythmRegular => 'নিয়মিত ছন্দ';

  @override
  String get rhythmFast => 'দ্রুত ছন্দ';

  @override
  String get rhythmSlow => 'ধীর ছন্দ';

  @override
  String get rhythmIrregular => 'অনিয়মিত ছন্দ';

  @override
  String get rhythmNoisy => 'সিগন্যাল খুব অস্পষ্ট';

  @override
  String get rhythmUnclassified => 'শ্রেণিবদ্ধ নয়';

  @override
  String get bpCalibrated => 'ক্যালিব্রেট করা অনুমান';

  @override
  String get bpEstimated => 'ক্যালিব্রেশন ছাড়া অনুমান';

  @override
  String get bpExperimental => 'পরীক্ষামূলক — চিকিৎসার কাজে নয়';

  @override
  String get syncUploaded => 'আপলোড হয়েছে';

  @override
  String get syncUploading => 'আপলোড হচ্ছে';

  @override
  String get syncFailed => 'আপলোড ব্যর্থ';

  @override
  String get syncWaiting => 'আপলোডের অপেক্ষায়';

  @override
  String get sosTitle => 'জরুরি SOS';

  @override
  String get sosStart => 'SOS শুরু করুন';

  @override
  String get sosSendNow => 'এখনই পাঠান';

  @override
  String get sosSendSms => 'জরুরি SMS পাঠান';

  @override
  String get sosHowItWorks =>
      'ইন্টারনেট ছাড়াই কাজ করে। বাতিল করার জন্য সময় পাবেন, তারপর আপনার মেসেজিং অ্যাপ সতর্কবার্তা নিয়ে খুলবে।';

  @override
  String sosCountdown(int seconds) {
    return '$seconds সেকেন্ডে পাঠানো হবে — থামাতে বাতিল চাপুন';
  }

  @override
  String get sosCancelled => 'SOS বাতিল হয়েছে। কিছুই পাঠানো হয়নি।';

  @override
  String get sosMessagePreview => 'বার্তার প্রাকদর্শন';

  @override
  String sosRecipients(int count) {
    return 'যাদের পাঠানো হবে ($count)';
  }

  @override
  String get sosNoContacts => 'কোনো যোগাযোগ সেট করা নেই।';

  @override
  String get sosNoContactsBody =>
      'পাঠানোর আগে অন্তত একটি জরুরি যোগাযোগ যোগ করুন।';

  @override
  String get sosAddContact => 'যোগাযোগ যোগ করুন';

  @override
  String get sosMessagingAppOpened => 'মেসেজিং অ্যাপ খুলেছে';

  @override
  String get sosPressSendInApp => 'পাঠাতে আপনার মেসেজিং অ্যাপে send চাপুন।';

  @override
  String get sosCouldNotSend => 'পাঠানো গেল না';

  @override
  String get sosRecordedEitherWay =>
      'যাই হোক, এই চেষ্টা SOS লগে নথিভুক্ত থাকে।';

  @override
  String get sosLogReadError => 'SOS লগ পড়া গেল না।';

  @override
  String sosPressSendToRecipients(int count) {
    return 'এটি $count জন পরিচিতির কাছে পৌঁছে দিতে আপনার মেসেজিং অ্যাপে পাঠান চাপুন।';
  }

  @override
  String get sosRecentActivity => 'সাম্প্রতিক SOS কার্যকলাপ';

  @override
  String get sosNoneRaised => 'এই ফোন থেকে কোনো SOS পাঠানো হয়নি।';

  @override
  String get sosLocationShared => 'অবস্থান পাঠানো হয়েছে';

  @override
  String get sosLocationNotShared => 'অবস্থান নেই — সম্মতি বন্ধ';

  @override
  String get sosContactsTitle => 'জরুরি যোগাযোগ';

  @override
  String get sosContactsNoneYet => 'এখনো কেউ নেই — SOS কোথাও যাবে না';

  @override
  String get sosFallDetected => 'পড়ে যাওয়া শনাক্ত হয়েছে';

  @override
  String get sosFallCancel => 'আমি ঠিক আছি, বাতিল';

  @override
  String get consentTitle => 'ডেটা ও গোপনীয়তা';

  @override
  String get consentLocation => 'স্ক্রিনিংয়ের সঙ্গে অবস্থান যোগ করুন';

  @override
  String get consentLocationBody =>
      'সাধারণভাবে বন্ধ। নতুন স্ক্রিনিংয়ে স্থানাঙ্ক যোগ করে যাতে প্রাদুর্ভাবের গুচ্ছ দেখা যায়। যেকোনো সময় বন্ধ করতে পারেন; পুরনো স্ক্রিনিং যেমন সংরক্ষিত হয়েছিল তেমনই থাকে।';

  @override
  String get consentAi => 'রিডিং অনলাইন AI-তে পাঠান';

  @override
  String get consentAiBody =>
      'সাধারণভাবে বন্ধ। চালু থাকলে স্ক্রিনিংয়ের সংখ্যাগুলো ব্যাখ্যা লেখার জন্য Google Gemini-তে যায়। বন্ধ থাকলে ব্যাখ্যা ফোনের ভিতরের নির্দেশিকা থেকে আসে এবং কিছুই ফোনের বাইরে যায় না।';

  @override
  String get consentSync => 'স্বাস্থ্যকেন্দ্রে আপলোড করুন';

  @override
  String get consentSyncBody =>
      'সাধারণভাবে বন্ধ। চালু থাকলে সংরক্ষিত স্ক্রিনিং সারিতে যায় এবং সংযোগ পেলে আপলোড হয়। বন্ধ থাকলে সবকিছু এই ফোনেই থাকে।';

  @override
  String get consentGranted => 'চালু';

  @override
  String get consentDenied => 'বন্ধ';

  @override
  String get consentExportData => 'আমার ডেটা রপ্তানি করুন';

  @override
  String get consentDeleteData => 'এই ফোনের সব ডেটা মুছুন';

  @override
  String get consentDeleteConfirm => 'সব মুছে ফেলবেন?';

  @override
  String get consentDeleteConfirmBody =>
      'এই ফোনে সংরক্ষিত প্রতিটি রোগী, স্ক্রিনিং ও তরঙ্গরেখা মুছে যাবে। যা আগে আপলোড হয়েছে তাতে প্রভাব পড়ে না। এটি ফেরানো যায় না।';

  @override
  String get settingsTitle => 'সেটিংস';

  @override
  String get settingsLanguage => 'অ্যাপের ভাষা';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageHindi => 'हिन्दी (Hindi)';

  @override
  String get settingsLanguageBengali => 'বাংলা (Bengali)';

  @override
  String get settingsDisplay => 'প্রদর্শন';

  @override
  String get settingsHighContrast => 'উচ্চ কনট্রাস্ট';

  @override
  String get settingsHighContrastBody =>
      'রোদে ব্যবহারের জন্য গাঢ় রং ও স্পষ্ট রেখা';

  @override
  String get settingsEmergency => 'জরুরি';

  @override
  String get settingsFallDetection => 'পড়ে যাওয়া শনাক্তকরণ';

  @override
  String get settingsCancelWindow => 'বাতিলের সময়';

  @override
  String get settingsCancelWindowBody =>
      'স্বয়ংক্রিয় SOS থামাতে আপনি কতটা সময় পান';

  @override
  String get timeJustNow => 'এইমাত্র';

  @override
  String timeMinutesAgo(int minutes) {
    return '$minutes মিনিট আগে';
  }

  @override
  String timeHoursAgo(int hours) {
    return '$hours ঘণ্টা আগে';
  }

  @override
  String get settingsWhoUsesApp => 'এই অ্যাপটি কে ব্যবহার করছেন';

  @override
  String get settingsSectionLanguage => 'ভাষা';

  @override
  String settingsKeyBuiltin(String key) {
    return 'এই অ্যাপে বিল্ট-ইন কী ($key) ব্যবহৃত হচ্ছে। পরিবর্তন করতে আপনার নিজের কী পেস্ট করুন।';
  }

  @override
  String settingsKeyCustom(String key) {
    return 'আপনার কী: $key';
  }

  @override
  String get settingsRunDiagnostics => 'ডায়াগনস্টিক্স চালান';

  @override
  String get settingsRunDiagnosticsBody =>
      'প্রতিটি সেন্সর ও BLE সংযোগ পরীক্ষা করুন';

  @override
  String get settingsDemoMode => 'ডেমো মোড';

  @override
  String get settingsDemoModeBody =>
      'অনুকৃত ভাইটালস, যাতে হার্ডওয়্যার ছাড়াই অ্যাপ ব্যবহার করা যায়';

  @override
  String get settingsReduceMotion => 'অ্যানিমেশন কমান';

  @override
  String get settingsReduceMotionBody =>
      'অ্যানিমেটেড ট্রানজিশন ও পালসিং সূচক বন্ধ করে';

  @override
  String get settingsOfferSosOnHighRisk => 'উচ্চ ঝুঁকিতে SOS প্রস্তাব করুন';

  @override
  String get settingsOfferSosOnHighRiskBody =>
      'লাল ট্রায়াজ ব্যান্ডের পরে SOS প্রস্তাব করে — নিজে থেকে কখনো পাঠায় না';

  @override
  String get settingsDataPrivacy => 'ডেটা ও গোপনীয়তা';

  @override
  String get settingsPendingUploads => 'আপলোড বাকি';

  @override
  String get settingsPendingUploadsBody => 'সংযোগের অপেক্ষায় থাকা স্ক্রিনিং';

  @override
  String get settingsUploadScreenings => 'স্ক্রিনিং আপলোড করুন';

  @override
  String get settingsUploadScreeningsBody =>
      'অনলাইন হলে ক্লিনিক্যাল রেকর্ড সার্ভারে পাঠান';

  @override
  String get settingsTagLocation => 'স্ক্রিনিংয়ে অবস্থান যুক্ত করুন';

  @override
  String get settingsTagLocationBody =>
      'সাধারণভাবে বন্ধ থাকে। নতুন স্ক্রিনিং ও পাঠানো যেকোনো SOS-এ স্থানাঙ্ক যোগ করে।';

  @override
  String get settingsOnlineAi => 'অনলাইন AI ব্যাখ্যা';

  @override
  String get settingsOnlineAiBody =>
      'বন্ধ থাকলে ব্যাখ্যা ফোনের অফলাইন নির্দেশিকা লাইব্রেরি থেকে আসে।';

  @override
  String get settingsAbout => 'অ্যাপ সম্পর্কে';

  @override
  String get settingsVersion => 'সংস্করণ';

  @override
  String get settingsTriageThresholds => 'ট্রায়াজ সীমা';

  @override
  String get settingsTriageThresholdsBody =>
      'ঝুঁকির ব্যান্ড নির্ধারণকারী নির্দিষ্ট নিয়মাবলি';

  @override
  String get settingsOpenSourceLicences => 'ওপেন সোর্স লাইসেন্স';

  @override
  String get settingsThirdPartyBody => 'এই বিল্ডের তৃতীয়-পক্ষ প্যাকেজসমূহ';

  @override
  String get settingsFallBody =>
      'অ্যাক্সিলোমিটার নজর রাখে এবং পড়ে যাওয়ার পর SOS চালু করে';

  @override
  String get settingsTheme => 'থিম';

  @override
  String get settingsThemeBody => 'লাইট, ডার্ক, বা ফোনের মতো';

  @override
  String get settingsThemeLight => 'লাইট';

  @override
  String get settingsThemeDark => 'ডার্ক';

  @override
  String get settingsThemeSystem => 'সিস্টেম';

  @override
  String get settingsGeminiKey => 'Gemini API কী';

  @override
  String get settingsNotSet =>
      'সেট করা নেই। ব্যাখ্যা ফোনের গাইডলাইন লাইব্রেরি থেকে আসবে।';

  @override
  String get settingsKeyWorks =>
      'কী কাজ করছে। অনলাইন ব্যাখ্যা ও পরবর্তী প্রশ্ন এখন উপলব্ধ।';

  @override
  String get settingsChangeKey => 'বদলান।';

  @override
  String get settingsOldKeyNotice =>
      'এটি পুরোনো ধাঁচের AIza Standard কী। সেপ্টেম্বর ২০২৬ থেকে Google Gemini API এগুলো গ্রহণ করবে না। aistudio.google.com/apikey থেকে নতুন কী তৈরি করুন (AQ. দিয়ে শুরু) এবং এখানে পেস্ট করুন।';

  @override
  String get settingsPasteKey => 'কী পেস্ট করুন';

  @override
  String get settingsTesting => 'পরীক্ষা হচ্ছে…';

  @override
  String get settingsTestKey => 'কী পরীক্ষা করুন';

  @override
  String get settingsCancelWindowBody2 =>
      'পড়ে যাওয়া শনাক্ত হলে SOS পাঠানোর আগে এতক্ষণ অপেক্ষা করে, যাতে ফোন পড়ে গেলে পরিবারে ভুল সংকেত না যায়।';

  @override
  String get settingsFixedInBuild =>
      'এই বিল্ডে স্থির। নিয়ম ইঞ্জিন ব্যান্ড ঠিক করে; AI কেবল তা বুঝিয়ে বলে।';

  @override
  String get settingsPatientsTitle => 'যুক্ত ডিভাইসসমূহ';

  @override
  String get settingsEmergencyContacts => 'জরুরি যোগাযোগ';

  @override
  String get settingsChecking => 'দেখা হচ্ছে…';

  @override
  String get settingsUnavailable => 'উপলব্ধ নয়';

  @override
  String get settingsWorkerName => 'স্বাস্থ্যকর্মী';

  @override
  String get settingsNameEmpty => 'আপনার নাম যোগ করুন যাতে SOS-এ দেখা যায়';

  @override
  String get settingsEdit => 'সম্পাদনা';

  @override
  String get settingsYourDetails => 'আপনার বিবরণ';

  @override
  String get settingsName => 'নাম';

  @override
  String get settingsWorkerId => 'কর্মী ID';

  @override
  String get settingsFacility => 'স্বাস্থ্যকেন্দ্র';

  @override
  String get settingsStorageDeletion => 'স্টোরেজ, রপ্তানি ও ডেটা মুছা';

  @override
  String get settingsMeasuring => 'মাপা হচ্ছে…';

  @override
  String get settingsUsageUnavailable => 'ব্যবহারের তথ্য উপলব্ধ নয়';

  @override
  String get settingsNonePaired => 'এখনো কোনো ডিভাইস যুক্ত হয়নি';

  @override
  String get settingsCouldNotReadDevices => 'যুক্ত ডিভাইস পড়া যায়নি';

  @override
  String get settingsSosNotArmed => 'SOS সক্রিয় নয়';

  @override
  String get settingsBpCalibration => 'BP ক্যালিব্রেশন';

  @override
  String get settingsToday => 'আজ';

  @override
  String get settingsYesterday => 'গতকাল';

  @override
  String get settingsWhatThisAppIsNot => 'এই অ্যাপটি যা নয়';

  @override
  String get settingsDisclaimerBody =>
      'স্বাস্থ্যসেতু AI একটি স্ক্রিনিং ও সিদ্ধান্ত-সহায়ক টুল। এটি কোনো অনুমোদিত চিকিৎসা যন্ত্র নয় এবং রোগ নির্ণয় করে না। নির্দিষ্ট নিয়ম ইঞ্জিন ঝুঁকির ব্যান্ড ঠিক করে; AI কেবল সেই ফলাফল সহজ ভাষায় বুঝিয়ে বলে। কাফ-বিহীন রক্তচাপ পরীক্ষামূলক এবং ক্লিনিক্যালি যাচাইকৃত নয়। প্রতিটি ফলাফল যোগ্য চিকিৎসকের মাধ্যমে যাচাই করুন।';

  @override
  String settingsContactsSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countটি যোগাযোগ সংরক্ষিত',
      one: '1টি যোগাযোগ সংরক্ষিত',
    );
    return '$_temp0';
  }

  @override
  String settingsLastDoneAgo(String when) {
    return 'শেষবার $when';
  }

  @override
  String settingsDaysAgo(int days) {
    return '$days দিন আগে';
  }

  @override
  String settingsMonthsAgo(int months) {
    return '$months মাস আগে';
  }

  @override
  String get virtualHwConsoleTitle => 'ভার্চুয়াল ESP32 হার্ডওয়্যার';

  @override
  String get virtualHwEmulatorButton => 'ভার্চুয়াল ESP32 হার্ডওয়্যার এমুলেটর';

  @override
  String get virtualHwConsoleButton => 'ভার্চুয়াল ESP32 হার্ডওয়্যার কনসোল';

  @override
  String get virtualHwBannerTitle => 'ভার্চুয়াল হার্ডওয়্যার — শুধুমাত্র ডেমো';

  @override
  String get virtualHwBannerBody =>
      'প্রোটোকল পার্সারের মাধ্যমে আসল ২০-বাইট টেলিমেট্রি/ECG এবং ১৬-বাইট স্ট্যাটাস প্যাকেট স্ট্রিম করে। প্রতিটি স্যাম্পল isDemo=true হিসেবে চিহ্নিত এবং ক্লিনিক্যাল হিসাব থেকে আলাদা থাকে।';

  @override
  String get virtualHwEnableToggle => 'ভার্চুয়াল ESP32 লিংক চালু করুন';

  @override
  String get virtualHwPausedSubtitle =>
      'বিরতি — হার্ডওয়্যার ছাড়া লাইভ স্ক্রিনিং চালাতে চালু করুন';

  @override
  String virtualHwActiveSubtitle(String mode, int tx, int seq) {
    return 'মোড: $mode | Tx: $tx | ECG Seq: $seq';
  }

  @override
  String get virtualHwOpenScreening => 'ভার্চুয়াল বোর্ড দিয়ে স্ক্রিনিং খুলুন';

  @override
  String get virtualHwScenarioHeading =>
      'ক্লিনিক্যাল দৃশ্যকল্প ও সিগন্যাল প্রোফাইল';

  @override
  String get virtualHwScenarioLabel => 'রোগীর দৃশ্যকল্প';

  @override
  String get virtualHwEcgProfileLabel => 'ECG সিগন্যাল / নয়েজ প্রোফাইল';

  @override
  String get virtualHwCommandHeading => 'ফার্মওয়্যার কমান্ড ও ফল্ট ইনজেকশন';

  @override
  String get virtualHwCmdEcg => '0x02 ECG';

  @override
  String get virtualHwCmdSpo2 => '0x01 SpO2';

  @override
  String get virtualHwCmdDual => '0x04 Dual';

  @override
  String get virtualHwCmdIdle => '0x00 Idle';

  @override
  String get virtualHwFaultLeadOff => 'AD8232 লিড-অফ ফল্ট';

  @override
  String get virtualHwFaultFingerOff => 'MAX30102 আঙুল বিচ্ছিন্ন';

  @override
  String get virtualHwFaultLowPerf => 'কম অপটিক্যাল পারফিউশন (PI < 0.1%)';

  @override
  String get virtualHwFaultCharger => 'TP4056 চার্জার যুক্ত (ECG বন্ধ)';

  @override
  String get virtualHwTriggerFall => 'পতন ট্রিগার (0x02)';

  @override
  String get virtualHwTriggerStorm => 'ঝড় -4.2 hPa';

  @override
  String get virtualHwDropFrames => '২টি ECG ফ্রেম বাদ দিন';

  @override
  String virtualHwLastEvent(String note) {
    return 'সর্বশেষ ঘটনা: $note';
  }

  @override
  String get virtualHwWireHeading => 'বাইনারি ওয়্যার ইন্সপেক্টর';

  @override
  String get virtualHwTelemetryLabel => '0x01 টেলিমেট্রি (20B):';

  @override
  String get virtualHwStatusLabel => '0x03 স্ট্যাটাস / ENV (16B):';

  @override
  String get virtualHwNoFrames => 'এখনও কোনো ফ্রেম পাঠানো হয়নি';

  @override
  String get settingsSpo2Calibration => 'SpO₂ ক্যালিব্রেশন';

  @override
  String get settingsSpo2Uncalibrated =>
      'ফ্যাক্টরি ম্যাক্সিম কার্ভ (আনক্যালিব্রেটেড — 1.00x / 0.0%)';

  @override
  String settingsSpo2Calibrated(String scale, String offset) {
    return 'স্কেল ${scale}x, অফসেট $offset%';
  }

  @override
  String get settingsResetToFactory => 'ফ্যাক্টরি কার্ভে রিসেট করুন';

  @override
  String get ecgExportCsv => '২৫০ Hz CSV রপ্তানি করুন';

  @override
  String get ecgNoiseHoldStill =>
      'নয়েজ বা নড়াচড়া ধরা পড়েছে — স্থির থাকুন এবং লিড/আঙুলের সংযোগ দেখুন';

  @override
  String get patientFullName => 'পুরো নাম';

  @override
  String get patientFullNameHint => 'যেমন সুনীতা দেবী';

  @override
  String get patientAgeYears => 'বয়স (বছর)';

  @override
  String get patientSex => 'লিঙ্গ';

  @override
  String get patientHeightOptional => 'উচ্চতা সেমি (ঐচ্ছিক)';

  @override
  String get patientWeightOptional => 'ওজন কেজি (ঐচ্ছিক)';

  @override
  String get patientKnownConditionsOptional => 'জানা রোগ (ঐচ্ছিক)';

  @override
  String get patientKnownConditionsHint =>
      'কোনো দীর্ঘমেয়াদী রোগ নির্বাচন করুন';

  @override
  String get patientProblemsOptional => 'বর্তমান / পূর্বের সমস্যা (ঐচ্ছিক)';

  @override
  String get patientProblemsHint =>
      'যেমন হাঁটতে বুকে অস্বস্তি, ৪ দিন ধরে কাশি...';

  @override
  String get patientLocationOptional => 'অবস্থান (ঐচ্ছিক)';

  @override
  String get patientPhoneOptional => 'ফোন (ঐচ্ছিক)';

  @override
  String get patientNotesOptional => 'অতিরিক্ত নোট (ঐচ্ছিক)';

  @override
  String get patientRegisterButton => 'রোগী নিবন্ধন করুন';

  @override
  String get patientBodyProfile => 'শারীরিক প্রোফাইল';

  @override
  String get patientReportedProblems => 'জানানো সমস্যা';
}
