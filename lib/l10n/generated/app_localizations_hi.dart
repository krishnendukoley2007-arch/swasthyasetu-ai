// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'स्वास्थ्यसेतु AI';

  @override
  String get bootstrapping => 'ऑफ़लाइन डेटा तैयार किया जा रहा है…';

  @override
  String get actionBack => 'वापस';

  @override
  String get actionCancel => 'रद्द करें';

  @override
  String get actionContinue => 'आगे बढ़ें';

  @override
  String get actionSave => 'सहेजें';

  @override
  String get actionRetry => 'फिर कोशिश करें';

  @override
  String get actionClose => 'बंद करें';

  @override
  String get actionChange => 'बदलें';

  @override
  String get actionDone => 'पूरा हुआ';

  @override
  String get actionAdd => 'जोड़ें';

  @override
  String get notMeasured => 'मापा नहीं गया';

  @override
  String get loading => 'लोड हो रहा है…';

  @override
  String get dbUnavailable =>
      'स्थानीय डेटाबेस ने जवाब नहीं दिया। कोई डेटा नहीं खोया है।';

  @override
  String get navHome => 'होम';

  @override
  String get navPatients => 'मरीज़';

  @override
  String get navScreening => 'नई जाँच';

  @override
  String get navHistory => 'इतिहास';

  @override
  String get navDevices => 'उपकरण';

  @override
  String get navSync => 'अपलोड बाकी';

  @override
  String get navCommunity => 'समुदाय';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get navSos => 'आपातकालीन SOS';

  @override
  String get homeOverview => 'सारांश';

  @override
  String get homeQuickActions => 'त्वरित कार्य';

  @override
  String get homeStatToday => 'आज';

  @override
  String get homeStatPending => 'अपलोड बाकी';

  @override
  String get homeStatHighRisk => 'उच्च जोखिम';

  @override
  String get homeStatPatients => 'सक्रिय मरीज़';

  @override
  String get homeLastScreening => 'पिछली जाँच';

  @override
  String get homeNoScreeningsYet => 'इस फ़ोन पर अभी तक कोई जाँच दर्ज नहीं है।';

  @override
  String get homeDisclaimer =>
      'यह ऐप स्वास्थ्यकर्मी के निर्णय में सहायता करता है। यह रोग की पहचान नहीं करता और डॉक्टर का विकल्प नहीं है।';

  @override
  String get patientsTitle => 'मरीज़';

  @override
  String get patientsSearchHint => 'नाम, आईडी या गाँव खोजें';

  @override
  String get patientsNoneYet => 'अभी कोई मरीज़ नहीं';

  @override
  String get patientsNoneYetBody =>
      'जाँच शुरू करने के लिए पहला मरीज़ जोड़ें। सब कुछ इसी फ़ोन में रहता है।';

  @override
  String get patientsNoMatches => 'कोई मेल नहीं';

  @override
  String get patientsAdd => 'मरीज़ जोड़ें';

  @override
  String get patientsNeverScreened => 'कभी जाँच नहीं हुई';

  @override
  String patientAge(int years) {
    return 'उम्र $years';
  }

  @override
  String get screeningNewTitle => 'नई जाँच';

  @override
  String get screeningSelectPatient => 'मरीज़ चुनें';

  @override
  String get screeningSelectDevice => 'उपकरण चुनें';

  @override
  String get screeningScanForDevices => 'उपकरण खोजें';

  @override
  String get screeningUseDemoDevice => 'डेमो उपकरण चुनें';

  @override
  String get screeningChangeDevice => 'उपकरण बदलें';

  @override
  String get screeningDisconnect => 'कनेक्शन हटाएँ';

  @override
  String get screeningStart => 'जाँच शुरू करें';

  @override
  String get screeningStepPlaceFinger => 'सेंसर पर उंगली रखें';

  @override
  String get screeningStepAttachElectrodes => 'ECG इलेक्ट्रोड लगाएँ';

  @override
  String get screeningStepRemainStill => 'स्थिर रहें';

  @override
  String get screeningStepMeasureTemperature => 'तापमान मापें';

  @override
  String get screeningLiveTitle => 'लाइव वाइटल्स';

  @override
  String get screeningEcgTitle => 'ECG लाइव दृश्य';

  @override
  String get screeningWaitingForBoard => 'सेंसर बोर्ड से रीडिंग का इंतज़ार…';

  @override
  String get screeningNoBoard =>
      'कोई सेंसर बोर्ड जुड़ा नहीं है, इसलिए ये आँकड़े ऐप ने बनाए हैं। ये किसी मरीज़ की रीडिंग नहीं हैं।';

  @override
  String get screeningNoSample =>
      'त्रुटि: कोई स्वास्थ्य रीडिंग नहीं मिली। कृपया पहले स्क्रीनिंग पूरी करें।';

  @override
  String get screeningDemoBadge => 'डेमो';

  @override
  String get screeningLiveBadge => 'लाइव';

  @override
  String get screeningStop => 'रोकें और आगे बढ़ें';

  @override
  String get vitalHeartRate => 'हृदय गति';

  @override
  String get vitalSpo2 => 'ऑक्सीजन (SpO₂)';

  @override
  String get vitalTemperature => 'तापमान';

  @override
  String get vitalBloodPressure => 'रक्तचाप';

  @override
  String get vitalRespiration => 'साँस की दर';

  @override
  String get vitalEcgRhythm => 'लय';

  @override
  String get vitalSignalQuality => 'सिग्नल गुणवत्ता';

  @override
  String get symptomsTitle => 'लक्षण';

  @override
  String get symptomFever => 'बुखार';

  @override
  String get symptomCough => 'खांसी';

  @override
  String get symptomDizziness => 'चक्कर';

  @override
  String get symptomHeadache => 'सिरदर्द';

  @override
  String get symptomBreathlessness => 'सांस फूलना';

  @override
  String get symptomChestDiscomfort => 'छाती में बेचैनी';

  @override
  String get symptomFatigue => 'थकान';

  @override
  String get symptomVomiting => 'उल्टी';

  @override
  String get symptomDiarrhea => 'दस्त';

  @override
  String get symptomBodyPain => 'बदन दर्द';

  @override
  String get symptomSoreThroat => 'गले में दर्द';

  @override
  String get symptomOther => 'अन्य';

  @override
  String get symptomsSelectTitle => 'लक्षण चुनें';

  @override
  String get symptomsSelectSubtitle =>
      'मरीज़ ने इस जाँच में जो भी बताया है, सब चुनें';

  @override
  String get symptomsDuration => 'कितने समय से';

  @override
  String get symptomsNotes => 'अन्य टिप्पणी (वैकल्पिक)';

  @override
  String get symptomsNotesHint => 'और कुछ दर्ज करने योग्य…';

  @override
  String get symptomsContinue => 'ट्राइएज पर जाएँ';

  @override
  String get symptomsNoneReported => 'कोई लक्षण नहीं बताया गया';

  @override
  String get durationUnder24h => '24 घंटे से कम';

  @override
  String get duration1to3Days => '1–3 दिन';

  @override
  String get duration4to7Days => '4–7 दिन';

  @override
  String get duration1to2Weeks => '1–2 सप्ताह';

  @override
  String get durationOver2Weeks => '2 सप्ताह से अधिक';

  @override
  String get triageTitle => 'ट्राइएज परिणाम';

  @override
  String get triageBandGreen => 'सामान्य';

  @override
  String get triageBandYellow => 'ध्यान देने योग्य';

  @override
  String get triageBandRed => 'अत्यावश्यक';

  @override
  String get triageBandGreenShort => 'सामान्य';

  @override
  String get triageBandYellowShort => 'ध्यान दें';

  @override
  String get triageBandRedShort => 'अत्यावश्यक';

  @override
  String get triageRecommendedAction => 'अब क्या करें';

  @override
  String get triageWhyThisBand => 'यह परिणाम क्यों';

  @override
  String get triageExplainThis => 'समझाएँ';

  @override
  String get triageSaveScreening => 'जाँच सहेजें';

  @override
  String get triageSaved => 'जाँच इस फ़ोन में सहेजी गई';

  @override
  String get triageDemoMode => 'डेमो मोड - अनुकरणित परिणाम';

  @override
  String get triageRiskScore => 'जोखिम स्कोर - 0 से 100';

  @override
  String get triageScoreCaption => 'स्क्रीनिंग स्कोर';

  @override
  String get triageEscalation => 'एस्केलेशन:';

  @override
  String get triageRulesNone =>
      'कोई जोखिम नियम सक्रिय नहीं हुआ। सभी विटल्स सामान्य स्क्रीनिंग सीमा के भीतर हैं।';

  @override
  String get triageRulesTriggered => 'सक्रिय नियम';

  @override
  String get triageDerivedEstimates => 'अनुमानित मान';

  @override
  String get triageExperimental => 'प्रयोगात्मक';

  @override
  String get triageDerivedDisclaimer =>
      'पल्स टाइमिंग से अनुमानित - उपचार से पहले कैलिब्रेटेड उपकरणों से पुष्टि करें।';

  @override
  String get triageReportedSymptoms => 'बताए गए लक्षण';

  @override
  String get triageSendSos => 'आपातकालीन SOS भेजें';

  @override
  String triageSosCancelNote(int seconds) {
    return 'कुछ भी भेजे जाने से पहले आपको रद्द करने के लिए $seconds सेकंड मिलेंगे।';
  }

  @override
  String get triageDoctorReferral => 'डॉक्टर रेफरल पर्ची';

  @override
  String get triageFinish => 'समाप्त';

  @override
  String get vitalEcgQuality => 'ECG गुणवत्ता';

  @override
  String get vitalOutOfRange => 'सीमा से बाहर';

  @override
  String get patientWalkIn => 'वॉक-इन मरीज़';

  @override
  String get triageMeasuredVitals => 'मापे गए वाइटल्स';

  @override
  String get triageAshaGuidance =>
      'आशा कार्यकर्ता की भाषा में ऑडियो मार्गदर्शन';

  @override
  String get todayNoCheck => 'क्या मैं आज ठीक हूँ?';

  @override
  String get todayNoCheckBody =>
      'आज अभी तक कोई जाँच नहीं हुई है। एक मिनट की रीडिंग से यह पता चलता है।';

  @override
  String get todayStartCheck => 'आज की जाँच शुरू करें';

  @override
  String get todayOk => 'आप आज ठीक हैं';

  @override
  String get todayAttention => 'आज कुछ ध्यान देने योग्य है';

  @override
  String get todayUrgent => 'आज मदद लें';

  @override
  String get todayViewResult => 'पूरा परिणाम देखें';

  @override
  String get patientHomeTitle => 'मेरा स्वास्थ्य';

  @override
  String get aiChat => 'AI चैट';

  @override
  String get greetingMorning => 'सुप्रभात';

  @override
  String get greetingAfternoon => 'नमस्कार';

  @override
  String get greetingEvening => 'शुभ संध्या';

  @override
  String get patientHomeTagline =>
      'कभी भी जाँच करें — इसमें लगभग एक मिनट लगता है।';

  @override
  String get deviceConnecting => 'जुड़ रहा है…';

  @override
  String get deviceNotConnected => 'उपकरण जुड़ा नहीं है';

  @override
  String deviceReadyBattery(int percent) {
    return 'तैयार — बैटरी $percent%';
  }

  @override
  String get deviceKeepNearby => 'उपकरण को पास रखें';

  @override
  String get deviceConnectHint => 'शुरू करने के लिए ESP32 सेंसर जोड़ें';

  @override
  String get startHealthCheck => 'स्वास्थ्य जाँच शुरू करें';

  @override
  String get connectMyDevice => 'मेरा उपकरण जोड़ें';

  @override
  String get tryWithDemoData => 'उपकरण पास नहीं है? डेमो डेटा से आज़माएँ';

  @override
  String get myLatestResult => 'मेरा ताज़ा परिणाम';

  @override
  String get noChecksYet => 'अभी कोई जाँच नहीं';

  @override
  String get noChecksYetBody =>
      'आपकी पहली रीडिंग यहाँ दिखेगी, साथ ही सरल शब्दों में इसका अर्थ और घर पर सुरक्षित देखभाल की सलाह भी मिलेगी।';

  @override
  String get vitalGlucose => 'ग्लूकोज़ (अनुमान)';

  @override
  String get explainMeaning => 'मेरे लिए इसका क्या मतलब है?';

  @override
  String get fullReport => 'पूरी रिपोर्ट';

  @override
  String get shareWithDoctor => 'डॉक्टर के साथ साझा करें';

  @override
  String get myTrends => 'मेरे रुझान';

  @override
  String get healthGuides => 'स्वास्थ्य मार्गदर्शिका';

  @override
  String get myProfile => 'मेरा प्रोफ़ाइल';

  @override
  String get sexFemale => 'महिला';

  @override
  String get sexMale => 'पुरुष';

  @override
  String get sexOther => 'अन्य';

  @override
  String get feelingUnwell => 'क्या तबीयत ज़्यादा खराब लग रही है?';

  @override
  String get sosExplainer =>
      'आपके आपातकालीन संपर्क को सूचित करता है और तुरंत मदद के कदम दिखाता है।';

  @override
  String get patientHomeDisclaimer =>
      'यह ऐप केवल जाँच में मदद करता है — यह रोग का निदान नहीं करता। घरेलू सलाह केवल सामान्य परिणाम के लिए है; लाल परिणाम आने पर तुरंत नर्स या डॉक्टर से मिलें।';

  @override
  String get profileLoadError => 'आपका प्रोफ़ाइल लोड नहीं हो सका।';

  @override
  String get editMyProfile => 'मेरा प्रोफ़ाइल संपादित करें';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get screeningExitTitle => 'क्या यह जाँच छोड़नी है?';

  @override
  String get screeningExitBody =>
      'परिणाम स्क्रीन तक कुछ भी सहेजा नहीं जाता। अभी बाहर जाने पर ली गई रीडिंग हट जाएगी।';

  @override
  String get screeningExitLeave => 'छोड़ें';

  @override
  String get screeningExitStay => 'यहीं रहें';

  @override
  String get triageNotADiagnosis =>
      'यह तय नियमों पर आधारित ट्राइएज सहायता है, रोग की पहचान नहीं।';

  @override
  String get escalationEmergency => 'तुरंत इलाज कराएँ';

  @override
  String get escalationClinicVisit => 'क्लिनिक में दिखाएँ';

  @override
  String get escalationFollowUp => 'बाद में जाँच करें';

  @override
  String get escalationRoutine => 'नियमित निगरानी';

  @override
  String get rhythmRegular => 'नियमित लय';

  @override
  String get rhythmFast => 'तेज़ लय';

  @override
  String get rhythmSlow => 'धीमी लय';

  @override
  String get rhythmIrregular => 'अनियमित लय';

  @override
  String get rhythmNoisy => 'सिग्नल बहुत अस्पष्ट';

  @override
  String get rhythmUnclassified => 'वर्गीकृत नहीं';

  @override
  String get bpCalibrated => 'कैलिब्रेटेड अनुमान';

  @override
  String get bpEstimated => 'बिना कैलिब्रेशन का अनुमान';

  @override
  String get bpExperimental => 'प्रयोगात्मक — चिकित्सा उपयोग के लिए नहीं';

  @override
  String get syncUploaded => 'अपलोड हो गया';

  @override
  String get syncUploading => 'अपलोड हो रहा है';

  @override
  String get syncFailed => 'अपलोड विफल';

  @override
  String get syncWaiting => 'अपलोड की प्रतीक्षा';

  @override
  String get sosTitle => 'आपातकालीन SOS';

  @override
  String get sosStart => 'SOS शुरू करें';

  @override
  String get sosSendNow => 'अभी भेजें';

  @override
  String get sosSendSms => 'आपातकालीन SMS भेजें';

  @override
  String get sosHowItWorks =>
      'इंटरनेट के बिना काम करता है। रद्द करने के लिए आपको समय मिलता है, फिर आपका मैसेजिंग ऐप अलर्ट के साथ खुलता है।';

  @override
  String sosCountdown(int seconds) {
    return '$seconds सेकंड में भेजा जाएगा — रोकने के लिए रद्द करें';
  }

  @override
  String get sosCancelled => 'SOS रद्द किया गया। कुछ नहीं भेजा गया।';

  @override
  String get sosMessagePreview => 'संदेश का पूर्वावलोकन';

  @override
  String sosRecipients(int count) {
    return 'इन्हें संदेश जाएगा ($count)';
  }

  @override
  String get sosNoContacts => 'कोई संपर्क सेट नहीं है।';

  @override
  String get sosNoContactsBody =>
      'भेजने से पहले कम से कम एक आपातकालीन संपर्क जोड़ें।';

  @override
  String get sosAddContact => 'संपर्क जोड़ें';

  @override
  String get sosMessagingAppOpened => 'मैसेजिंग ऐप खुल गया';

  @override
  String get sosPressSendInApp =>
      'भेजने के लिए अपने मैसेजिंग ऐप में send दबाएँ।';

  @override
  String get sosCouldNotSend => 'भेजा नहीं जा सका';

  @override
  String get sosRecordedEitherWay =>
      'यह प्रयास SOS लॉग में दोनों ही स्थिति में दर्ज है।';

  @override
  String get sosLogReadError => 'SOS लॉग नहीं पढ़ा जा सका।';

  @override
  String sosPressSendToRecipients(int count) {
    return 'इसे $count संपर्क तक पहुंचाने के लिए अपने मैसेजिंग ऐप में भेजें दबाएँ।';
  }

  @override
  String get sosRecentActivity => 'हाल की SOS गतिविधि';

  @override
  String get sosNoneRaised => 'इस फ़ोन से कोई SOS नहीं भेजा गया है।';

  @override
  String get sosLocationShared => 'स्थान साझा किया गया';

  @override
  String get sosLocationNotShared => 'स्थान नहीं — सहमति बंद है';

  @override
  String get sosContactsTitle => 'आपातकालीन संपर्क';

  @override
  String get sosContactsNoneYet => 'अभी कोई नहीं — SOS कहीं नहीं जाएगा';

  @override
  String get sosFallDetected => 'गिरने का पता चला';

  @override
  String get sosFallCancel => 'मैं ठीक हूँ, रद्द करें';

  @override
  String get consentTitle => 'डेटा और निजता';

  @override
  String get consentLocation => 'जाँच के साथ स्थान दर्ज करें';

  @override
  String get consentLocationBody =>
      'डिफ़ॉल्ट रूप से बंद। नई जाँच में निर्देशांक जोड़ता है ताकि प्रकोप के समूह दिखें। आप इसे कभी भी बंद कर सकते हैं; पुरानी जाँच जैसी सहेजी गई थी वैसी ही रहती है।';

  @override
  String get consentAi => 'रीडिंग ऑनलाइन AI को भेजें';

  @override
  String get consentAiBody =>
      'डिफ़ॉल्ट रूप से बंद। चालू होने पर जाँच के आँकड़े व्याख्या लिखने के लिए Google Gemini को भेजे जाते हैं। बंद होने पर व्याख्या फ़ोन में मौजूद दिशानिर्देशों से आती है और कुछ भी फ़ोन से बाहर नहीं जाता।';

  @override
  String get consentSync => 'स्वास्थ्य केंद्र को अपलोड करें';

  @override
  String get consentSyncBody =>
      'डिफ़ॉल्ट रूप से बंद। चालू होने पर सहेजी गई जाँच कतार में जाती है और कनेक्शन मिलने पर अपलोड होती है। बंद होने पर सब कुछ इसी फ़ोन में रहता है।';

  @override
  String get consentGranted => 'चालू';

  @override
  String get consentDenied => 'बंद';

  @override
  String get consentExportData => 'मेरा डेटा निर्यात करें';

  @override
  String get consentDeleteData => 'इस फ़ोन का सारा डेटा मिटाएँ';

  @override
  String get consentDeleteConfirm => 'सब कुछ मिटाएँ?';

  @override
  String get consentDeleteConfirmBody =>
      'इस फ़ोन में सहेजा हर मरीज़, जाँच और तरंग हटा दी जाएगी। जो पहले अपलोड हो चुका है उस पर असर नहीं पड़ता। इसे वापस नहीं लाया जा सकता।';

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get settingsLanguage => 'ऐप की भाषा';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageHindi => 'हिन्दी (Hindi)';

  @override
  String get settingsLanguageBengali => 'বাংলা (Bengali)';

  @override
  String get settingsDisplay => 'प्रदर्शन';

  @override
  String get settingsHighContrast => 'उच्च कंट्रास्ट';

  @override
  String get settingsHighContrastBody =>
      'धूप में उपयोग के लिए गहरे रंग और स्पष्ट किनारे';

  @override
  String get settingsEmergency => 'आपातकाल';

  @override
  String get settingsFallDetection => 'गिरने का पता लगाना';

  @override
  String get settingsCancelWindow => 'रद्द करने का समय';

  @override
  String get settingsCancelWindowBody =>
      'स्वतः SOS रोकने के लिए आपको कितना समय मिलता है';

  @override
  String get timeJustNow => 'अभी';

  @override
  String timeMinutesAgo(int minutes) {
    return '$minutes मिनट पहले';
  }

  @override
  String timeHoursAgo(int hours) {
    return '$hours घंटे पहले';
  }

  @override
  String get settingsWhoUsesApp => 'इस ऐप का उपयोग कौन कर रहा है';

  @override
  String get settingsSectionLanguage => 'भाषा';

  @override
  String settingsKeyBuiltin(String key) {
    return 'इस ऐप की बिल्ट-इन कुंजी ($key) उपयोग हो रही है। बदलने के लिए अपनी कुंजी पेस्ट करें।';
  }

  @override
  String settingsKeyCustom(String key) {
    return 'आपकी कुंजी: $key';
  }

  @override
  String get settingsRunDiagnostics => 'डायग्नोस्टिक्स चलाएँ';

  @override
  String get settingsRunDiagnosticsBody =>
      'प्रत्येक सेंसर और BLE लिंक की जाँच करें';

  @override
  String get settingsDemoMode => 'डेमो मोड';

  @override
  String get settingsDemoModeBody =>
      'नकली वाइटल्स, ताकि बिना हार्डवेयर के ऐप चलाया जा सके';

  @override
  String get settingsReduceMotion => 'एनिमेशन कम करें';

  @override
  String get settingsReduceMotionBody =>
      'एनिमेटेड ट्रांज़िशन और पल्सिंग संकेतक बंद करता है';

  @override
  String get settingsOfferSosOnHighRisk => 'उच्च जोखिम पर SOS का सुझाव दें';

  @override
  String get settingsOfferSosOnHighRiskBody =>
      'लाल ट्राएज बैंड के बाद SOS का सुझाव दें — अपने आप कभी नहीं भेजता';

  @override
  String get settingsDataPrivacy => 'डेटा और गोपनीयता';

  @override
  String get settingsPendingUploads => 'अपलोड की प्रतीक्षा';

  @override
  String get settingsPendingUploadsBody =>
      'इंटरनेट मिलने की प्रतीक्षा कर रही जाँचें';

  @override
  String get settingsUploadScreenings => 'जाँच अपलोड करें';

  @override
  String get settingsUploadScreeningsBody =>
      'ऑनलाइन होने पर क्लिनिकल रिकॉर्ड सर्वर पर भेजें';

  @override
  String get settingsTagLocation => 'जाँच के साथ स्थान जोड़ें';

  @override
  String get settingsTagLocationBody =>
      'डिफ़ॉल्ट रूप से बंद। नई जाँच और भेजे गए किसी भी SOS में निर्देशांक जोड़ता है।';

  @override
  String get settingsOnlineAi => 'ऑनलाइन AI व्याख्या';

  @override
  String get settingsOnlineAiBody =>
      'बंद होने पर व्याख्या फ़ोन में मौजूद गाइडलाइन लाइब्रेरी से आती है।';

  @override
  String get settingsAbout => 'ऐप के बारे में';

  @override
  String get settingsVersion => 'संस्करण';

  @override
  String get settingsTriageThresholds => 'ट्राएज सीमाएँ';

  @override
  String get settingsTriageThresholdsBody =>
      'जोखिम बैंड तय करने वाले निश्चित नियम';

  @override
  String get settingsOpenSourceLicences => 'ओपन सोर्स लाइसेंस';

  @override
  String get settingsThirdPartyBody => 'इस बिल्ड में शामिल तृतीय-पक्ष पैकेज';

  @override
  String get settingsFallBody =>
      'एक्सेलेरोमीटर पर नज़र रखें और गिरने के बाद SOS दिखाएँ';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsThemeBody => 'लाइट, डार्क, या फ़ोन के अनुसार';

  @override
  String get settingsThemeLight => 'लाइट';

  @override
  String get settingsThemeDark => 'डार्क';

  @override
  String get settingsThemeSystem => 'सिस्टम';

  @override
  String get settingsGeminiKey => 'Gemini API कुंजी';

  @override
  String get settingsNotSet =>
      'सेट नहीं है। व्याख्या फ़ोन में मौजूद गाइडलाइन लाइब्रेरी से मिलेगी।';

  @override
  String get settingsKeyWorks =>
      'कुंजी काम कर रही है। ऑनलाइन व्याख्या और आगे के सवाल उपलब्ध हैं।';

  @override
  String get settingsChangeKey => 'बदलें।';

  @override
  String get settingsOldKeyNotice =>
      'यह पुरानी शैली की AIza Standard कुंजी है। सितंबर 2026 से Google Gemini API इन्हें स्वीकार नहीं करेगा। aistudio.google.com/apikey पर नई कुंजी बनाएँ (AQ. से शुरू होती है) और यहाँ पेस्ट करें।';

  @override
  String get settingsPasteKey => 'कुंजी पेस्ट करें';

  @override
  String get settingsTesting => 'जाँच हो रही है…';

  @override
  String get settingsTestKey => 'कुंजी जाँचें';

  @override
  String get settingsCancelWindowBody2 =>
      'गिरने का पता चलने के बाद SOS जाने से पहले इतना इंतज़ार होता है, ताकि फ़ोन गिरने पर परिवार को गलत अलार्म न जाए।';

  @override
  String get settingsFixedInBuild =>
      'इस बिल्ड में निश्चित। नियम इंजन बैंड तय करता है; AI केवल उसे समझाता है।';

  @override
  String get settingsPatientsTitle => 'जुड़े हुए उपकरण';

  @override
  String get settingsEmergencyContacts => 'आपातकालीन संपर्क';

  @override
  String get settingsChecking => 'जाँच हो रही है…';

  @override
  String get settingsUnavailable => 'उपलब्ध नहीं';

  @override
  String get settingsWorkerName => 'स्वास्थ्य कार्यकर्ता';

  @override
  String get settingsNameEmpty => 'अपना नाम जोड़ें ताकि वह SOS पर दिखे';

  @override
  String get settingsEdit => 'संपादित करें';

  @override
  String get settingsYourDetails => 'आपका विवरण';

  @override
  String get settingsName => 'नाम';

  @override
  String get settingsWorkerId => 'कार्यकर्ता ID';

  @override
  String get settingsFacility => 'स्वास्थ्य केंद्र';

  @override
  String get settingsStorageDeletion => 'स्टोरेज, निर्यात और डेटा हटाना';

  @override
  String get settingsMeasuring => 'माप रहा है…';

  @override
  String get settingsUsageUnavailable => 'उपयोग जानकारी उपलब्ध नहीं';

  @override
  String get settingsNonePaired => 'अभी कोई उपकरण जुड़ा नहीं';

  @override
  String get settingsCouldNotReadDevices => 'जुड़े हुए उपकरण पढ़े नहीं जा सके';

  @override
  String get settingsSosNotArmed => 'SOS सक्रिय नहीं है';

  @override
  String get settingsBpCalibration => 'BP कैलिब्रेशन';

  @override
  String get settingsToday => 'आज';

  @override
  String get settingsYesterday => 'कल';

  @override
  String get settingsWhatThisAppIsNot => 'यह ऐप क्या नहीं है';

  @override
  String get settingsDisclaimerBody =>
      'स्वास्थ्यसेतु AI केवल एक जाँच और निर्णय-सहायता उपकरण है। यह प्रमाणित चिकित्सा यंत्र नहीं है और न ही रोग का निदान करता है। निश्चित नियम इंजन जोखिम बैंड तय करता है; AI केवल उसे शब्दों में समझाता है। कफ-रहित रक्तचाप प्रयोगात्मक है और क्लिनिकली सत्यापित नहीं है। हर परिणाम की पुष्टि योग्य चिकित्सक से कराएँ।';

  @override
  String settingsContactsSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count संपर्क सहेजे गए',
      one: '1 संपर्क सहेजा गया',
    );
    return '$_temp0';
  }

  @override
  String settingsLastDoneAgo(String when) {
    return 'अंतिम बार $when';
  }

  @override
  String settingsDaysAgo(int days) {
    return '$days दिन पहले';
  }

  @override
  String settingsMonthsAgo(int months) {
    return '$months महीने पहले';
  }

  @override
  String get virtualHwConsoleTitle => 'वर्चुअल ESP32 हार्डवेयर';

  @override
  String get virtualHwEmulatorButton => 'वर्चुअल ESP32 हार्डवेयर एमुलेटर';

  @override
  String get virtualHwConsoleButton => 'वर्चुअल ESP32 हार्डवेयर कंसोल';

  @override
  String get virtualHwBannerTitle => 'वर्चुअल हार्डवेयर — केवल डेमो';

  @override
  String get virtualHwBannerBody =>
      'प्रोटोकॉल पार्सर के माध्यम से असली 20-बाइट टेलीमेट्री/ECG और 16-बाइट स्टेटस पैकेट स्ट्रीम करता है। हर सैंपल पर isDemo=true रहता है और क्लिनिकल आंकड़ों से अलग रखा जाता है।';

  @override
  String get virtualHwEnableToggle => 'वर्चुअल ESP32 लिंक सक्षम करें';

  @override
  String get virtualHwPausedSubtitle =>
      'रुका हुआ — बिना हार्डवेयर लाइव जाँच के लिए चालू करें';

  @override
  String virtualHwActiveSubtitle(String mode, int tx, int seq) {
    return 'मोड: $mode | Tx: $tx | ECG Seq: $seq';
  }

  @override
  String get virtualHwOpenScreening => 'वर्चुअल बोर्ड के साथ जाँच खोलें';

  @override
  String get virtualHwScenarioHeading =>
      'क्लिनिकल परिदृश्य और सिग्नल प्रोफ़ाइल';

  @override
  String get virtualHwScenarioLabel => 'रोगी परिदृश्य';

  @override
  String get virtualHwEcgProfileLabel => 'ECG सिग्नल / नॉइज़ प्रोफ़ाइल';

  @override
  String get virtualHwCommandHeading => 'फ़र्मवेयर कमांड और फ़ॉल्ट इंजेक्शन';

  @override
  String get virtualHwCmdEcg => '0x02 ECG';

  @override
  String get virtualHwCmdSpo2 => '0x01 SpO2';

  @override
  String get virtualHwCmdDual => '0x04 Dual';

  @override
  String get virtualHwCmdIdle => '0x00 Idle';

  @override
  String get virtualHwFaultLeadOff => 'AD8232 लीड-ऑफ़ फ़ॉल्ट';

  @override
  String get virtualHwFaultFingerOff => 'MAX30102 उंगली अलग';

  @override
  String get virtualHwFaultLowPerf => 'कम ऑप्टिकल परफ़्यूज़न (PI < 0.1%)';

  @override
  String get virtualHwFaultCharger => 'TP4056 चार्जर जुड़ा है (ECG बंद)';

  @override
  String get virtualHwTriggerFall => 'फ़ॉल ट्रिगर (0x02)';

  @override
  String get virtualHwTriggerStorm => 'तूफ़ान -4.2 hPa';

  @override
  String get virtualHwDropFrames => '2 ECG फ़्रेम ड्रॉप करें';

  @override
  String virtualHwLastEvent(String note) {
    return 'अंतिम घटना: $note';
  }

  @override
  String get virtualHwWireHeading => 'बाइनरी वायर इंस्पेक्टर';

  @override
  String get virtualHwTelemetryLabel => '0x01 टेलीमेट्री (20B):';

  @override
  String get virtualHwStatusLabel => '0x03 स्टेटस / ENV (16B):';

  @override
  String get virtualHwNoFrames => 'अभी कोई फ़्रेम नहीं भेजा गया';

  @override
  String get settingsSpo2Calibration => 'SpO₂ कैलिब्रेशन';

  @override
  String get settingsSpo2Uncalibrated =>
      'फ़ैक्टरी मैक्सिम कर्व (अनकैलिब्रेटेड — 1.00x / 0.0%)';

  @override
  String settingsSpo2Calibrated(String scale, String offset) {
    return 'स्केल ${scale}x, ऑफ़सेट $offset%';
  }

  @override
  String get settingsResetToFactory => 'फ़ैक्टरी कर्व पर रीसेट करें';

  @override
  String get ecgExportCsv => '250 Hz CSV निर्यात करें';

  @override
  String get ecgNoiseHoldStill =>
      'शोर या हलचल मिली — स्थिर रहें और लीड/उंगली का संपर्क जाँचें';

  @override
  String get patientFullName => 'पूरा नाम';

  @override
  String get patientFullNameHint => 'उदा. सुनीता देवी';

  @override
  String get patientAgeYears => 'आयु (वर्ष)';

  @override
  String get patientSex => 'लिंग';

  @override
  String get patientHeightOptional => 'ऊंचाई सेमी (वैकल्पिक)';

  @override
  String get patientWeightOptional => 'वजन किग्रा (वैकल्पिक)';

  @override
  String get patientKnownConditionsOptional => 'ज्ञात बीमारियाँ (वैकल्पिक)';

  @override
  String get patientKnownConditionsHint => 'कोई पुरानी बीमारी चुनें';

  @override
  String get patientProblemsOptional => 'वर्तमान / पिछली समस्याएँ (वैकल्पिक)';

  @override
  String get patientProblemsHint =>
      'उदा. चलने पर सीने में भारीपन, 4 दिन से खांसी...';

  @override
  String get patientLocationOptional => 'स्थान (वैकल्पिक)';

  @override
  String get patientPhoneOptional => 'फ़ोन (वैकल्पिक)';

  @override
  String get patientNotesOptional => 'अतिरिक्त टिप्पणियाँ (वैकल्पिक)';

  @override
  String get patientRegisterButton => 'रोगी पंजीकृत करें';

  @override
  String get patientBodyProfile => 'शरीर प्रोफ़ाइल';

  @override
  String get patientReportedProblems => 'बताई गई समस्याएँ';
}
