import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'SwasthyaSetu AI'**
  String get appName;

  /// No description provided for @bootstrapping.
  ///
  /// In en, this message translates to:
  /// **'Preparing offline data…'**
  String get bootstrapping;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get actionChange;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// No description provided for @notMeasured.
  ///
  /// In en, this message translates to:
  /// **'Not measured'**
  String get notMeasured;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @dbUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The local database did not respond. No data has been lost.'**
  String get dbUnavailable;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navPatients.
  ///
  /// In en, this message translates to:
  /// **'Patients'**
  String get navPatients;

  /// No description provided for @navScreening.
  ///
  /// In en, this message translates to:
  /// **'New screening'**
  String get navScreening;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get navDevices;

  /// No description provided for @navSync.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get navSync;

  /// No description provided for @navCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get navCommunity;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navSos.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS'**
  String get navSos;

  /// No description provided for @homeOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get homeOverview;

  /// No description provided for @homeQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get homeQuickActions;

  /// No description provided for @homeStatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get homeStatToday;

  /// No description provided for @homeStatPending.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get homeStatPending;

  /// No description provided for @homeStatHighRisk.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get homeStatHighRisk;

  /// No description provided for @homeStatPatients.
  ///
  /// In en, this message translates to:
  /// **'Active patients'**
  String get homeStatPatients;

  /// No description provided for @homeLastScreening.
  ///
  /// In en, this message translates to:
  /// **'Last screening'**
  String get homeLastScreening;

  /// No description provided for @homeNoScreeningsYet.
  ///
  /// In en, this message translates to:
  /// **'No screening recorded on this device yet.'**
  String get homeNoScreeningsYet;

  /// No description provided for @homeDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This app supports a health worker\'s judgement. It does not diagnose and does not replace a clinician.'**
  String get homeDisclaimer;

  /// No description provided for @patientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Patients'**
  String get patientsTitle;

  /// No description provided for @patientsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, ID or village'**
  String get patientsSearchHint;

  /// No description provided for @patientsNoneYet.
  ///
  /// In en, this message translates to:
  /// **'No patients yet'**
  String get patientsNoneYet;

  /// No description provided for @patientsNoneYetBody.
  ///
  /// In en, this message translates to:
  /// **'Add the first patient to start screening. Everything is stored on this phone.'**
  String get patientsNoneYetBody;

  /// No description provided for @patientsNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get patientsNoMatches;

  /// No description provided for @patientsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add patient'**
  String get patientsAdd;

  /// No description provided for @patientsNeverScreened.
  ///
  /// In en, this message translates to:
  /// **'Never screened'**
  String get patientsNeverScreened;

  /// No description provided for @patientAge.
  ///
  /// In en, this message translates to:
  /// **'Age {years}'**
  String patientAge(int years);

  /// No description provided for @screeningNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New screening'**
  String get screeningNewTitle;

  /// No description provided for @screeningSelectPatient.
  ///
  /// In en, this message translates to:
  /// **'Select a patient'**
  String get screeningSelectPatient;

  /// No description provided for @screeningSelectDevice.
  ///
  /// In en, this message translates to:
  /// **'Select a device'**
  String get screeningSelectDevice;

  /// No description provided for @screeningScanForDevices.
  ///
  /// In en, this message translates to:
  /// **'Scan for devices'**
  String get screeningScanForDevices;

  /// No description provided for @screeningUseDemoDevice.
  ///
  /// In en, this message translates to:
  /// **'Use demo device'**
  String get screeningUseDemoDevice;

  /// No description provided for @screeningChangeDevice.
  ///
  /// In en, this message translates to:
  /// **'Change device'**
  String get screeningChangeDevice;

  /// No description provided for @screeningDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get screeningDisconnect;

  /// No description provided for @screeningStart.
  ///
  /// In en, this message translates to:
  /// **'Start screening'**
  String get screeningStart;

  /// No description provided for @screeningStepPlaceFinger.
  ///
  /// In en, this message translates to:
  /// **'Place finger on sensor'**
  String get screeningStepPlaceFinger;

  /// No description provided for @screeningStepAttachElectrodes.
  ///
  /// In en, this message translates to:
  /// **'Attach ECG electrodes'**
  String get screeningStepAttachElectrodes;

  /// No description provided for @screeningStepRemainStill.
  ///
  /// In en, this message translates to:
  /// **'Remain still'**
  String get screeningStepRemainStill;

  /// No description provided for @screeningStepMeasureTemperature.
  ///
  /// In en, this message translates to:
  /// **'Measure temperature'**
  String get screeningStepMeasureTemperature;

  /// No description provided for @screeningLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live vitals'**
  String get screeningLiveTitle;

  /// No description provided for @screeningEcgTitle.
  ///
  /// In en, this message translates to:
  /// **'ECG live view'**
  String get screeningEcgTitle;

  /// No description provided for @screeningWaitingForBoard.
  ///
  /// In en, this message translates to:
  /// **'Waiting for readings from the sensor board…'**
  String get screeningWaitingForBoard;

  /// No description provided for @screeningNoBoard.
  ///
  /// In en, this message translates to:
  /// **'No sensor board is connected, so these figures are generated by the app. They are not a reading from any patient.'**
  String get screeningNoBoard;

  /// No description provided for @screeningNoSample.
  ///
  /// In en, this message translates to:
  /// **'Error: no health reading found. Please complete the screening first.'**
  String get screeningNoSample;

  /// No description provided for @screeningDemoBadge.
  ///
  /// In en, this message translates to:
  /// **'DEMO'**
  String get screeningDemoBadge;

  /// No description provided for @screeningLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get screeningLiveBadge;

  /// No description provided for @screeningStop.
  ///
  /// In en, this message translates to:
  /// **'Stop and continue'**
  String get screeningStop;

  /// No description provided for @vitalHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get vitalHeartRate;

  /// No description provided for @vitalSpo2.
  ///
  /// In en, this message translates to:
  /// **'Oxygen (SpO₂)'**
  String get vitalSpo2;

  /// No description provided for @vitalTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get vitalTemperature;

  /// No description provided for @vitalBloodPressure.
  ///
  /// In en, this message translates to:
  /// **'Blood pressure'**
  String get vitalBloodPressure;

  /// No description provided for @vitalRespiration.
  ///
  /// In en, this message translates to:
  /// **'Breathing rate'**
  String get vitalRespiration;

  /// No description provided for @vitalEcgRhythm.
  ///
  /// In en, this message translates to:
  /// **'Rhythm'**
  String get vitalEcgRhythm;

  /// No description provided for @vitalSignalQuality.
  ///
  /// In en, this message translates to:
  /// **'Signal quality'**
  String get vitalSignalQuality;

  /// No description provided for @symptomsTitle.
  ///
  /// In en, this message translates to:
  /// **'Symptoms'**
  String get symptomsTitle;

  /// No description provided for @symptomFever.
  ///
  /// In en, this message translates to:
  /// **'Fever'**
  String get symptomFever;

  /// No description provided for @symptomCough.
  ///
  /// In en, this message translates to:
  /// **'Cough'**
  String get symptomCough;

  /// No description provided for @symptomDizziness.
  ///
  /// In en, this message translates to:
  /// **'Dizziness'**
  String get symptomDizziness;

  /// No description provided for @symptomHeadache.
  ///
  /// In en, this message translates to:
  /// **'Headache'**
  String get symptomHeadache;

  /// No description provided for @symptomBreathlessness.
  ///
  /// In en, this message translates to:
  /// **'Breathlessness'**
  String get symptomBreathlessness;

  /// No description provided for @symptomChestDiscomfort.
  ///
  /// In en, this message translates to:
  /// **'Chest discomfort'**
  String get symptomChestDiscomfort;

  /// No description provided for @symptomFatigue.
  ///
  /// In en, this message translates to:
  /// **'Fatigue'**
  String get symptomFatigue;

  /// No description provided for @symptomVomiting.
  ///
  /// In en, this message translates to:
  /// **'Vomiting'**
  String get symptomVomiting;

  /// No description provided for @symptomDiarrhea.
  ///
  /// In en, this message translates to:
  /// **'Diarrhea'**
  String get symptomDiarrhea;

  /// No description provided for @symptomBodyPain.
  ///
  /// In en, this message translates to:
  /// **'Body pain'**
  String get symptomBodyPain;

  /// No description provided for @symptomSoreThroat.
  ///
  /// In en, this message translates to:
  /// **'Sore throat'**
  String get symptomSoreThroat;

  /// No description provided for @symptomOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get symptomOther;

  /// No description provided for @symptomsSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Select symptoms'**
  String get symptomsSelectTitle;

  /// No description provided for @symptomsSelectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check everything the patient reports for this screening'**
  String get symptomsSelectSubtitle;

  /// No description provided for @symptomsDuration.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get symptomsDuration;

  /// No description provided for @symptomsNotes.
  ///
  /// In en, this message translates to:
  /// **'Other notes (optional)'**
  String get symptomsNotes;

  /// No description provided for @symptomsNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Anything else worth recording…'**
  String get symptomsNotesHint;

  /// No description provided for @symptomsContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to triage'**
  String get symptomsContinue;

  /// No description provided for @symptomsNoneReported.
  ///
  /// In en, this message translates to:
  /// **'No symptoms reported'**
  String get symptomsNoneReported;

  /// No description provided for @durationUnder24h.
  ///
  /// In en, this message translates to:
  /// **'Under 24 hours'**
  String get durationUnder24h;

  /// No description provided for @duration1to3Days.
  ///
  /// In en, this message translates to:
  /// **'1–3 days'**
  String get duration1to3Days;

  /// No description provided for @duration4to7Days.
  ///
  /// In en, this message translates to:
  /// **'4–7 days'**
  String get duration4to7Days;

  /// No description provided for @duration1to2Weeks.
  ///
  /// In en, this message translates to:
  /// **'1–2 weeks'**
  String get duration1to2Weeks;

  /// No description provided for @durationOver2Weeks.
  ///
  /// In en, this message translates to:
  /// **'Over 2 weeks'**
  String get durationOver2Weeks;

  /// No description provided for @triageTitle.
  ///
  /// In en, this message translates to:
  /// **'Triage result'**
  String get triageTitle;

  /// No description provided for @triageBandGreen.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get triageBandGreen;

  /// No description provided for @triageBandYellow.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get triageBandYellow;

  /// No description provided for @triageBandRed.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get triageBandRed;

  /// No description provided for @triageBandGreenShort.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get triageBandGreenShort;

  /// No description provided for @triageBandYellowShort.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get triageBandYellowShort;

  /// No description provided for @triageBandRedShort.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get triageBandRedShort;

  /// No description provided for @triageRecommendedAction.
  ///
  /// In en, this message translates to:
  /// **'What to do now'**
  String get triageRecommendedAction;

  /// No description provided for @triageWhyThisBand.
  ///
  /// In en, this message translates to:
  /// **'Why this result'**
  String get triageWhyThisBand;

  /// No description provided for @triageExplainThis.
  ///
  /// In en, this message translates to:
  /// **'Explain this'**
  String get triageExplainThis;

  /// No description provided for @triageSaveScreening.
  ///
  /// In en, this message translates to:
  /// **'Save screening'**
  String get triageSaveScreening;

  /// No description provided for @triageSaved.
  ///
  /// In en, this message translates to:
  /// **'Screening saved to this phone'**
  String get triageSaved;

  /// No description provided for @triageDemoMode.
  ///
  /// In en, this message translates to:
  /// **'Demo mode - simulated result'**
  String get triageDemoMode;

  /// No description provided for @triageRiskScore.
  ///
  /// In en, this message translates to:
  /// **'Risk score - 0 to 100'**
  String get triageRiskScore;

  /// No description provided for @triageScoreCaption.
  ///
  /// In en, this message translates to:
  /// **'screening score'**
  String get triageScoreCaption;

  /// No description provided for @triageEscalation.
  ///
  /// In en, this message translates to:
  /// **'Escalation:'**
  String get triageEscalation;

  /// No description provided for @triageRulesNone.
  ///
  /// In en, this message translates to:
  /// **'No risk rules triggered. All vitals are within normal screening thresholds.'**
  String get triageRulesNone;

  /// No description provided for @triageRulesTriggered.
  ///
  /// In en, this message translates to:
  /// **'Triggered rules'**
  String get triageRulesTriggered;

  /// No description provided for @triageDerivedEstimates.
  ///
  /// In en, this message translates to:
  /// **'Derived estimates'**
  String get triageDerivedEstimates;

  /// No description provided for @triageExperimental.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get triageExperimental;

  /// No description provided for @triageDerivedDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Estimated from pulse timing - confirm with calibrated devices before treatment decisions.'**
  String get triageDerivedDisclaimer;

  /// No description provided for @triageReportedSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Reported symptoms'**
  String get triageReportedSymptoms;

  /// No description provided for @triageSendSos.
  ///
  /// In en, this message translates to:
  /// **'Send emergency SOS'**
  String get triageSendSos;

  /// No description provided for @triageSosCancelNote.
  ///
  /// In en, this message translates to:
  /// **'You will get {seconds} seconds to cancel before anything is sent.'**
  String triageSosCancelNote(int seconds);

  /// No description provided for @triageDoctorReferral.
  ///
  /// In en, this message translates to:
  /// **'Doctor referral slip'**
  String get triageDoctorReferral;

  /// No description provided for @triageFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get triageFinish;

  /// No description provided for @vitalEcgQuality.
  ///
  /// In en, this message translates to:
  /// **'ECG quality'**
  String get vitalEcgQuality;

  /// No description provided for @vitalOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Out of range'**
  String get vitalOutOfRange;

  /// No description provided for @patientWalkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in patient'**
  String get patientWalkIn;

  /// No description provided for @triageMeasuredVitals.
  ///
  /// In en, this message translates to:
  /// **'Measured vitals'**
  String get triageMeasuredVitals;

  /// No description provided for @triageAshaGuidance.
  ///
  /// In en, this message translates to:
  /// **'ASHA vernacular audio guidance'**
  String get triageAshaGuidance;

  /// No description provided for @todayNoCheck.
  ///
  /// In en, this message translates to:
  /// **'Am I okay today?'**
  String get todayNoCheck;

  /// No description provided for @todayNoCheckBody.
  ///
  /// In en, this message translates to:
  /// **'No check yet today. A one-minute reading answers that.'**
  String get todayNoCheckBody;

  /// No description provided for @todayStartCheck.
  ///
  /// In en, this message translates to:
  /// **'Start today\'s check'**
  String get todayStartCheck;

  /// No description provided for @todayOk.
  ///
  /// In en, this message translates to:
  /// **'You\'re okay today'**
  String get todayOk;

  /// No description provided for @todayAttention.
  ///
  /// In en, this message translates to:
  /// **'Something needs attention today'**
  String get todayAttention;

  /// No description provided for @todayUrgent.
  ///
  /// In en, this message translates to:
  /// **'Get help today'**
  String get todayUrgent;

  /// No description provided for @todayViewResult.
  ///
  /// In en, this message translates to:
  /// **'See full result'**
  String get todayViewResult;

  /// No description provided for @patientHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'My Health'**
  String get patientHomeTitle;

  /// No description provided for @aiChat.
  ///
  /// In en, this message translates to:
  /// **'AI Chat'**
  String get aiChat;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @patientHomeTagline.
  ///
  /// In en, this message translates to:
  /// **'Run a check any time - it takes about a minute.'**
  String get patientHomeTagline;

  /// No description provided for @deviceConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting.'**
  String get deviceConnecting;

  /// No description provided for @deviceNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Device not connected'**
  String get deviceNotConnected;

  /// No description provided for @deviceReadyBattery.
  ///
  /// In en, this message translates to:
  /// **'Ready - battery {percent}%'**
  String deviceReadyBattery(int percent);

  /// No description provided for @deviceKeepNearby.
  ///
  /// In en, this message translates to:
  /// **'Keep the device nearby'**
  String get deviceKeepNearby;

  /// No description provided for @deviceConnectHint.
  ///
  /// In en, this message translates to:
  /// **'Connect the ESP32 sensor to start'**
  String get deviceConnectHint;

  /// No description provided for @startHealthCheck.
  ///
  /// In en, this message translates to:
  /// **'Start health check'**
  String get startHealthCheck;

  /// No description provided for @connectMyDevice.
  ///
  /// In en, this message translates to:
  /// **'Connect my device'**
  String get connectMyDevice;

  /// No description provided for @tryWithDemoData.
  ///
  /// In en, this message translates to:
  /// **'No device handy? Try with demo data'**
  String get tryWithDemoData;

  /// No description provided for @myLatestResult.
  ///
  /// In en, this message translates to:
  /// **'My latest result'**
  String get myLatestResult;

  /// No description provided for @noChecksYet.
  ///
  /// In en, this message translates to:
  /// **'No checks yet'**
  String get noChecksYet;

  /// No description provided for @noChecksYetBody.
  ///
  /// In en, this message translates to:
  /// **'Your first reading appears here, with a plain-words explanation of what it means - and what you can safely do at home.'**
  String get noChecksYetBody;

  /// No description provided for @vitalGlucose.
  ///
  /// In en, this message translates to:
  /// **'Glucose'**
  String get vitalGlucose;

  /// No description provided for @explainMeaning.
  ///
  /// In en, this message translates to:
  /// **'What does this mean for me?'**
  String get explainMeaning;

  /// No description provided for @fullReport.
  ///
  /// In en, this message translates to:
  /// **'Full report'**
  String get fullReport;

  /// No description provided for @shareWithDoctor.
  ///
  /// In en, this message translates to:
  /// **'Share with doctor'**
  String get shareWithDoctor;

  /// No description provided for @myTrends.
  ///
  /// In en, this message translates to:
  /// **'My trends'**
  String get myTrends;

  /// No description provided for @healthGuides.
  ///
  /// In en, this message translates to:
  /// **'Health guides'**
  String get healthGuides;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @sexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get sexFemale;

  /// No description provided for @sexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get sexMale;

  /// No description provided for @sexOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get sexOther;

  /// No description provided for @feelingUnwell.
  ///
  /// In en, this message translates to:
  /// **'Feeling seriously unwell?'**
  String get feelingUnwell;

  /// No description provided for @sosExplainer.
  ///
  /// In en, this message translates to:
  /// **'Alerts your emergency contact and shows the fastest help steps.'**
  String get sosExplainer;

  /// No description provided for @patientHomeDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This app screens - it does not diagnose. Home-care suggestions apply only when your result is not serious; a red result means seek a nurse or doctor now.'**
  String get patientHomeDisclaimer;

  /// No description provided for @profileLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your profile.'**
  String get profileLoadError;

  /// No description provided for @editMyProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit my profile'**
  String get editMyProfile;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @screeningExitTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this screening?'**
  String get screeningExitTitle;

  /// No description provided for @screeningExitBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved until the result screen. Leaving now discards the captured readings.'**
  String get screeningExitBody;

  /// No description provided for @screeningExitLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get screeningExitLeave;

  /// No description provided for @screeningExitStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get screeningExitStay;

  /// No description provided for @triageNotADiagnosis.
  ///
  /// In en, this message translates to:
  /// **'This is a triage aid based on fixed rules, not a diagnosis.'**
  String get triageNotADiagnosis;

  /// No description provided for @escalationEmergency.
  ///
  /// In en, this message translates to:
  /// **'Seek care now'**
  String get escalationEmergency;

  /// No description provided for @escalationClinicVisit.
  ///
  /// In en, this message translates to:
  /// **'Clinic review'**
  String get escalationClinicVisit;

  /// No description provided for @escalationFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow up'**
  String get escalationFollowUp;

  /// No description provided for @escalationRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine monitoring'**
  String get escalationRoutine;

  /// No description provided for @rhythmRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular rhythm'**
  String get rhythmRegular;

  /// No description provided for @rhythmFast.
  ///
  /// In en, this message translates to:
  /// **'Fast rhythm'**
  String get rhythmFast;

  /// No description provided for @rhythmSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow rhythm'**
  String get rhythmSlow;

  /// No description provided for @rhythmIrregular.
  ///
  /// In en, this message translates to:
  /// **'Irregular rhythm'**
  String get rhythmIrregular;

  /// No description provided for @rhythmNoisy.
  ///
  /// In en, this message translates to:
  /// **'Signal too noisy'**
  String get rhythmNoisy;

  /// No description provided for @rhythmUnclassified.
  ///
  /// In en, this message translates to:
  /// **'Not classified'**
  String get rhythmUnclassified;

  /// No description provided for @bpCalibrated.
  ///
  /// In en, this message translates to:
  /// **'Calibrated estimate'**
  String get bpCalibrated;

  /// No description provided for @bpEstimated.
  ///
  /// In en, this message translates to:
  /// **'Uncalibrated estimate'**
  String get bpEstimated;

  /// No description provided for @bpExperimental.
  ///
  /// In en, this message translates to:
  /// **'Experimental — not for clinical use'**
  String get bpExperimental;

  /// No description provided for @syncUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get syncUploaded;

  /// No description provided for @syncUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get syncUploading;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get syncFailed;

  /// No description provided for @syncWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to upload'**
  String get syncWaiting;

  /// No description provided for @sosTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency SOS'**
  String get sosTitle;

  /// No description provided for @sosStart.
  ///
  /// In en, this message translates to:
  /// **'Start SOS'**
  String get sosStart;

  /// No description provided for @sosSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sosSendNow;

  /// No description provided for @sosSendSms.
  ///
  /// In en, this message translates to:
  /// **'Send emergency SMS'**
  String get sosSendSms;

  /// No description provided for @sosHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'Works without internet. You get a countdown to cancel, then your messaging app opens with the alert ready to send.'**
  String get sosHowItWorks;

  /// No description provided for @sosCountdown.
  ///
  /// In en, this message translates to:
  /// **'Sending in {seconds} s — tap cancel to stop'**
  String sosCountdown(int seconds);

  /// No description provided for @sosCancelled.
  ///
  /// In en, this message translates to:
  /// **'SOS cancelled. Nothing was sent.'**
  String get sosCancelled;

  /// No description provided for @sosMessagePreview.
  ///
  /// In en, this message translates to:
  /// **'Message preview'**
  String get sosMessagePreview;

  /// No description provided for @sosRecipients.
  ///
  /// In en, this message translates to:
  /// **'Will be messaged ({count})'**
  String sosRecipients(int count);

  /// No description provided for @sosNoContacts.
  ///
  /// In en, this message translates to:
  /// **'No contacts configured.'**
  String get sosNoContacts;

  /// No description provided for @sosNoContactsBody.
  ///
  /// In en, this message translates to:
  /// **'Add at least one emergency contact before you can send.'**
  String get sosNoContactsBody;

  /// No description provided for @sosAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add a contact'**
  String get sosAddContact;

  /// No description provided for @sosMessagingAppOpened.
  ///
  /// In en, this message translates to:
  /// **'Messaging app opened'**
  String get sosMessagingAppOpened;

  /// No description provided for @sosPressSendInApp.
  ///
  /// In en, this message translates to:
  /// **'Press send in your messaging app to deliver it.'**
  String get sosPressSendInApp;

  /// No description provided for @sosCouldNotSend.
  ///
  /// In en, this message translates to:
  /// **'Could not send'**
  String get sosCouldNotSend;

  /// No description provided for @sosRecordedEitherWay.
  ///
  /// In en, this message translates to:
  /// **'This attempt is recorded in the SOS log either way.'**
  String get sosRecordedEitherWay;

  /// No description provided for @sosLogReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the SOS log.'**
  String get sosLogReadError;

  /// No description provided for @sosPressSendToRecipients.
  ///
  /// In en, this message translates to:
  /// **'Press send in your messaging app to deliver it to {count} contact(s).'**
  String sosPressSendToRecipients(int count);

  /// No description provided for @sosRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent SOS activity'**
  String get sosRecentActivity;

  /// No description provided for @sosNoneRaised.
  ///
  /// In en, this message translates to:
  /// **'No SOS has been raised on this device.'**
  String get sosNoneRaised;

  /// No description provided for @sosLocationShared.
  ///
  /// In en, this message translates to:
  /// **'Location shared'**
  String get sosLocationShared;

  /// No description provided for @sosLocationNotShared.
  ///
  /// In en, this message translates to:
  /// **'No location — consent is off'**
  String get sosLocationNotShared;

  /// No description provided for @sosContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get sosContactsTitle;

  /// No description provided for @sosContactsNoneYet.
  ///
  /// In en, this message translates to:
  /// **'None yet — an SOS has nowhere to go'**
  String get sosContactsNoneYet;

  /// No description provided for @sosFallDetected.
  ///
  /// In en, this message translates to:
  /// **'A fall was detected'**
  String get sosFallDetected;

  /// No description provided for @sosFallCancel.
  ///
  /// In en, this message translates to:
  /// **'I\'m fine, cancel'**
  String get sosFallCancel;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Data and privacy'**
  String get consentTitle;

  /// No description provided for @consentLocation.
  ///
  /// In en, this message translates to:
  /// **'Tag screenings with location'**
  String get consentLocation;

  /// No description provided for @consentLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Adds a coordinate to new screenings so outbreak clusters can be seen. You can turn this off at any time, and past screenings keep whatever they were saved with.'**
  String get consentLocationBody;

  /// No description provided for @consentAi.
  ///
  /// In en, this message translates to:
  /// **'Send readings to online AI'**
  String get consentAi;

  /// No description provided for @consentAiBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. When on, a screening\'s numbers are sent to Google Gemini to write the explanation. When off, explanations come from the on-device guideline library and nothing leaves this phone.'**
  String get consentAiBody;

  /// No description provided for @consentSync.
  ///
  /// In en, this message translates to:
  /// **'Upload to the health facility'**
  String get consentSync;

  /// No description provided for @consentSyncBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. When on, saved screenings are queued and uploaded when there is a connection. When off, everything stays on this phone.'**
  String get consentSyncBody;

  /// No description provided for @consentGranted.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get consentGranted;

  /// No description provided for @consentDenied.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get consentDenied;

  /// No description provided for @consentExportData.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get consentExportData;

  /// No description provided for @consentDeleteData.
  ///
  /// In en, this message translates to:
  /// **'Delete all data on this phone'**
  String get consentDeleteData;

  /// No description provided for @consentDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything?'**
  String get consentDeleteConfirm;

  /// No description provided for @consentDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Every patient, screening and waveform stored on this phone is removed. Anything already uploaded is not affected. This cannot be undone.'**
  String get consentDeleteConfirmBody;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी (Hindi)'**
  String get settingsLanguageHindi;

  /// No description provided for @settingsLanguageBengali.
  ///
  /// In en, this message translates to:
  /// **'বাংলা (Bengali)'**
  String get settingsLanguageBengali;

  /// No description provided for @settingsDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get settingsDisplay;

  /// No description provided for @settingsHighContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingsHighContrast;

  /// No description provided for @settingsHighContrastBody.
  ///
  /// In en, this message translates to:
  /// **'Stronger colours and outlines for use in sunlight'**
  String get settingsHighContrastBody;

  /// No description provided for @settingsEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get settingsEmergency;

  /// No description provided for @settingsFallDetection.
  ///
  /// In en, this message translates to:
  /// **'Fall detection'**
  String get settingsFallDetection;

  /// No description provided for @settingsCancelWindow.
  ///
  /// In en, this message translates to:
  /// **'Cancel window'**
  String get settingsCancelWindow;

  /// No description provided for @settingsCancelWindowBody.
  ///
  /// In en, this message translates to:
  /// **'How long you get to stop an automatic SOS'**
  String get settingsCancelWindowBody;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String timeMinutesAgo(int minutes);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours} h ago'**
  String timeHoursAgo(int hours);

  /// No description provided for @settingsWhoUsesApp.
  ///
  /// In en, this message translates to:
  /// **'Who is using this app'**
  String get settingsWhoUsesApp;

  /// No description provided for @settingsSectionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsSectionLanguage;

  /// No description provided for @settingsKeyBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Using the key built into this app ({key}). Paste your own to replace it.'**
  String settingsKeyBuiltin(String key);

  /// No description provided for @settingsKeyCustom.
  ///
  /// In en, this message translates to:
  /// **'Your key: {key}'**
  String settingsKeyCustom(String key);

  /// No description provided for @settingsRunDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Run diagnostics'**
  String get settingsRunDiagnostics;

  /// No description provided for @settingsRunDiagnosticsBody.
  ///
  /// In en, this message translates to:
  /// **'Check each sensor and the BLE link'**
  String get settingsRunDiagnosticsBody;

  /// No description provided for @settingsDemoMode.
  ///
  /// In en, this message translates to:
  /// **'Demo mode'**
  String get settingsDemoMode;

  /// No description provided for @settingsDemoModeBody.
  ///
  /// In en, this message translates to:
  /// **'Simulated vitals, so the app is usable with no hardware'**
  String get settingsDemoModeBody;

  /// No description provided for @settingsReduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get settingsReduceMotion;

  /// No description provided for @settingsReduceMotionBody.
  ///
  /// In en, this message translates to:
  /// **'Turns off animated transitions and pulsing indicators'**
  String get settingsReduceMotionBody;

  /// No description provided for @settingsOfferSosOnHighRisk.
  ///
  /// In en, this message translates to:
  /// **'Offer SOS on high risk'**
  String get settingsOfferSosOnHighRisk;

  /// No description provided for @settingsOfferSosOnHighRiskBody.
  ///
  /// In en, this message translates to:
  /// **'Suggest - never send - an SOS after a red triage band'**
  String get settingsOfferSosOnHighRiskBody;

  /// No description provided for @settingsDataPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Data & privacy'**
  String get settingsDataPrivacy;

  /// No description provided for @settingsPendingUploads.
  ///
  /// In en, this message translates to:
  /// **'Pending uploads'**
  String get settingsPendingUploads;

  /// No description provided for @settingsPendingUploadsBody.
  ///
  /// In en, this message translates to:
  /// **'Screenings waiting for a connection'**
  String get settingsPendingUploadsBody;

  /// No description provided for @settingsUploadScreenings.
  ///
  /// In en, this message translates to:
  /// **'Upload screenings'**
  String get settingsUploadScreenings;

  /// No description provided for @settingsUploadScreeningsBody.
  ///
  /// In en, this message translates to:
  /// **'Send clinical records to the server when online'**
  String get settingsUploadScreeningsBody;

  /// No description provided for @settingsTagLocation.
  ///
  /// In en, this message translates to:
  /// **'Tag screenings with location'**
  String get settingsTagLocation;

  /// No description provided for @settingsTagLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Adds a coordinate to new screenings and to any SOS you send.'**
  String get settingsTagLocationBody;

  /// No description provided for @settingsOnlineAi.
  ///
  /// In en, this message translates to:
  /// **'Online AI explanations'**
  String get settingsOnlineAi;

  /// No description provided for @settingsOnlineAiBody.
  ///
  /// In en, this message translates to:
  /// **'When off, explanations come from the on-device guideline library instead.'**
  String get settingsOnlineAiBody;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsTriageThresholds.
  ///
  /// In en, this message translates to:
  /// **'Triage thresholds'**
  String get settingsTriageThresholds;

  /// No description provided for @settingsTriageThresholdsBody.
  ///
  /// In en, this message translates to:
  /// **'The fixed rules that decide the risk band'**
  String get settingsTriageThresholdsBody;

  /// No description provided for @settingsOpenSourceLicences.
  ///
  /// In en, this message translates to:
  /// **'Open source licences'**
  String get settingsOpenSourceLicences;

  /// No description provided for @settingsThirdPartyBody.
  ///
  /// In en, this message translates to:
  /// **'Third-party packages in this build'**
  String get settingsThirdPartyBody;

  /// No description provided for @settingsFallBody.
  ///
  /// In en, this message translates to:
  /// **'Watch the accelerometer and raise an SOS after a fall'**
  String get settingsFallBody;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeBody.
  ///
  /// In en, this message translates to:
  /// **'Light, dark, or follow the phone'**
  String get settingsThemeBody;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsGeminiKey.
  ///
  /// In en, this message translates to:
  /// **'Gemini API key'**
  String get settingsGeminiKey;

  /// No description provided for @settingsNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set. Explanations will come from the on-device guideline library.'**
  String get settingsNotSet;

  /// No description provided for @settingsKeyWorks.
  ///
  /// In en, this message translates to:
  /// **'Key works. Online explanations and follow-up questions are available.'**
  String get settingsKeyWorks;

  /// No description provided for @settingsChangeKey.
  ///
  /// In en, this message translates to:
  /// **'Replace it.'**
  String get settingsChangeKey;

  /// No description provided for @settingsOldKeyNotice.
  ///
  /// In en, this message translates to:
  /// **'This is an old-style AIza Standard key. Google stops accepting those for the Gemini API in September 2026. Make a replacement at aistudio.google.com/apikey - new keys start AQ. - and paste it here.'**
  String get settingsOldKeyNotice;

  /// No description provided for @settingsPasteKey.
  ///
  /// In en, this message translates to:
  /// **'Paste key'**
  String get settingsPasteKey;

  /// No description provided for @settingsTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing.'**
  String get settingsTesting;

  /// No description provided for @settingsTestKey.
  ///
  /// In en, this message translates to:
  /// **'Test key'**
  String get settingsTestKey;

  /// No description provided for @settingsCancelWindowBody2.
  ///
  /// In en, this message translates to:
  /// **'A detected fall waits this long before the SOS goes out, so a dropped phone does not alarm the family.'**
  String get settingsCancelWindowBody2;

  /// No description provided for @settingsFixedInBuild.
  ///
  /// In en, this message translates to:
  /// **'Fixed in this build. The rules engine decides the band; the AI only explains it.'**
  String get settingsFixedInBuild;

  /// No description provided for @settingsPatientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Paired devices'**
  String get settingsPatientsTitle;

  /// No description provided for @settingsEmergencyContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get settingsEmergencyContacts;

  /// No description provided for @settingsChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking.'**
  String get settingsChecking;

  /// No description provided for @settingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get settingsUnavailable;

  /// No description provided for @settingsWorkerName.
  ///
  /// In en, this message translates to:
  /// **'Health worker'**
  String get settingsWorkerName;

  /// No description provided for @settingsNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add your name so it appears on an SOS'**
  String get settingsNameEmpty;

  /// No description provided for @settingsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get settingsEdit;

  /// No description provided for @settingsYourDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get settingsYourDetails;

  /// No description provided for @settingsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsName;

  /// No description provided for @settingsWorkerId.
  ///
  /// In en, this message translates to:
  /// **'Worker ID'**
  String get settingsWorkerId;

  /// No description provided for @settingsFacility.
  ///
  /// In en, this message translates to:
  /// **'Facility'**
  String get settingsFacility;

  /// No description provided for @settingsStorageDeletion.
  ///
  /// In en, this message translates to:
  /// **'Storage, export & deletion'**
  String get settingsStorageDeletion;

  /// No description provided for @settingsMeasuring.
  ///
  /// In en, this message translates to:
  /// **'Measuring.'**
  String get settingsMeasuring;

  /// No description provided for @settingsUsageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Usage unavailable'**
  String get settingsUsageUnavailable;

  /// No description provided for @settingsNonePaired.
  ///
  /// In en, this message translates to:
  /// **'None paired yet'**
  String get settingsNonePaired;

  /// No description provided for @settingsCouldNotReadDevices.
  ///
  /// In en, this message translates to:
  /// **'Could not read paired devices'**
  String get settingsCouldNotReadDevices;

  /// No description provided for @settingsSosNotArmed.
  ///
  /// In en, this message translates to:
  /// **'SOS not armed'**
  String get settingsSosNotArmed;

  /// No description provided for @settingsBpCalibration.
  ///
  /// In en, this message translates to:
  /// **'BP calibration'**
  String get settingsBpCalibration;

  /// No description provided for @settingsToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get settingsToday;

  /// No description provided for @settingsYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get settingsYesterday;

  /// No description provided for @settingsWhatThisAppIsNot.
  ///
  /// In en, this message translates to:
  /// **'What this app is not'**
  String get settingsWhatThisAppIsNot;

  /// No description provided for @settingsDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'SwasthyaSetu AI is a screening and decision-support tool. It is not a certified medical device and it does not diagnose. The deterministic rules engine decides the risk band; the AI only puts that result into words. Cuffless blood pressure is experimental and is not clinically validated. Every result needs a qualified clinician to confirm it.'**
  String get settingsDisclaimerBody;

  /// No description provided for @settingsContactsSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 contact saved} other{{count} contacts saved}}'**
  String settingsContactsSaved(int count);

  /// No description provided for @settingsLastDoneAgo.
  ///
  /// In en, this message translates to:
  /// **'last done {when}'**
  String settingsLastDoneAgo(String when);

  /// No description provided for @settingsDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String settingsDaysAgo(int days);

  /// No description provided for @settingsMonthsAgo.
  ///
  /// In en, this message translates to:
  /// **'{months} months ago'**
  String settingsMonthsAgo(int months);

  /// No description provided for @virtualHwConsoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Virtual ESP32 Hardware'**
  String get virtualHwConsoleTitle;

  /// No description provided for @virtualHwEmulatorButton.
  ///
  /// In en, this message translates to:
  /// **'Virtual ESP32 Hardware Emulator'**
  String get virtualHwEmulatorButton;

  /// No description provided for @virtualHwConsoleButton.
  ///
  /// In en, this message translates to:
  /// **'Virtual ESP32 Hardware Console'**
  String get virtualHwConsoleButton;

  /// No description provided for @virtualHwBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'VIRTUAL HARDWARE — DEMO ONLY'**
  String get virtualHwBannerTitle;

  /// No description provided for @virtualHwBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Streams real 20-byte telemetry/ECG and 16-byte status packets through the protocol parser. Every sample stays tagged isDemo=true and isolated from clinical statistics.'**
  String get virtualHwBannerBody;

  /// No description provided for @virtualHwEnableToggle.
  ///
  /// In en, this message translates to:
  /// **'Enable Virtual ESP32 Link'**
  String get virtualHwEnableToggle;

  /// No description provided for @virtualHwPausedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paused — toggle on to drive live screening without hardware'**
  String get virtualHwPausedSubtitle;

  /// No description provided for @virtualHwActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mode: {mode} | Tx: {tx} | ECG Seq: {seq}'**
  String virtualHwActiveSubtitle(String mode, int tx, int seq);

  /// No description provided for @virtualHwOpenScreening.
  ///
  /// In en, this message translates to:
  /// **'Open Screening with Virtual Board'**
  String get virtualHwOpenScreening;

  /// No description provided for @virtualHwScenarioHeading.
  ///
  /// In en, this message translates to:
  /// **'Clinical Scenario & Signal Profile'**
  String get virtualHwScenarioHeading;

  /// No description provided for @virtualHwScenarioLabel.
  ///
  /// In en, this message translates to:
  /// **'Patient Scenario'**
  String get virtualHwScenarioLabel;

  /// No description provided for @virtualHwEcgProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'ECG Signal / Noise Profile'**
  String get virtualHwEcgProfileLabel;

  /// No description provided for @virtualHwCommandHeading.
  ///
  /// In en, this message translates to:
  /// **'Firmware Command & Fault Injection'**
  String get virtualHwCommandHeading;

  /// No description provided for @virtualHwCmdEcg.
  ///
  /// In en, this message translates to:
  /// **'0x02 ECG'**
  String get virtualHwCmdEcg;

  /// No description provided for @virtualHwCmdSpo2.
  ///
  /// In en, this message translates to:
  /// **'0x01 SpO2'**
  String get virtualHwCmdSpo2;

  /// No description provided for @virtualHwCmdDual.
  ///
  /// In en, this message translates to:
  /// **'0x04 Dual'**
  String get virtualHwCmdDual;

  /// No description provided for @virtualHwCmdIdle.
  ///
  /// In en, this message translates to:
  /// **'0x00 Idle'**
  String get virtualHwCmdIdle;

  /// No description provided for @virtualHwFaultLeadOff.
  ///
  /// In en, this message translates to:
  /// **'AD8232 Lead-Off Fault'**
  String get virtualHwFaultLeadOff;

  /// No description provided for @virtualHwFaultFingerOff.
  ///
  /// In en, this message translates to:
  /// **'MAX30102 Finger-Off'**
  String get virtualHwFaultFingerOff;

  /// No description provided for @virtualHwFaultLowPerf.
  ///
  /// In en, this message translates to:
  /// **'Low Optical Perfusion (PI < 0.1%)'**
  String get virtualHwFaultLowPerf;

  /// No description provided for @virtualHwFaultCharger.
  ///
  /// In en, this message translates to:
  /// **'TP4056 Charger Connected (Blocks ECG)'**
  String get virtualHwFaultCharger;

  /// No description provided for @virtualHwTriggerFall.
  ///
  /// In en, this message translates to:
  /// **'Trigger Fall (0x02)'**
  String get virtualHwTriggerFall;

  /// No description provided for @virtualHwTriggerStorm.
  ///
  /// In en, this message translates to:
  /// **'Storm -4.2 hPa'**
  String get virtualHwTriggerStorm;

  /// No description provided for @virtualHwDropFrames.
  ///
  /// In en, this message translates to:
  /// **'Drop 2 ECG Frames'**
  String get virtualHwDropFrames;

  /// No description provided for @virtualHwLastEvent.
  ///
  /// In en, this message translates to:
  /// **'Last event: {note}'**
  String virtualHwLastEvent(String note);

  /// No description provided for @virtualHwWireHeading.
  ///
  /// In en, this message translates to:
  /// **'Binary Wire Inspector'**
  String get virtualHwWireHeading;

  /// No description provided for @virtualHwTelemetryLabel.
  ///
  /// In en, this message translates to:
  /// **'0x01 Telemetry (20B):'**
  String get virtualHwTelemetryLabel;

  /// No description provided for @virtualHwStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'0x03 Status / ENV (16B):'**
  String get virtualHwStatusLabel;

  /// No description provided for @virtualHwNoFrames.
  ///
  /// In en, this message translates to:
  /// **'No frames emitted yet'**
  String get virtualHwNoFrames;

  /// No description provided for @settingsSpo2Calibration.
  ///
  /// In en, this message translates to:
  /// **'SpO₂ calibration'**
  String get settingsSpo2Calibration;

  /// No description provided for @settingsSpo2Uncalibrated.
  ///
  /// In en, this message translates to:
  /// **'Factory Maxim curve (uncalibrated — 1.00x / 0.0%)'**
  String get settingsSpo2Uncalibrated;

  /// No description provided for @settingsSpo2Calibrated.
  ///
  /// In en, this message translates to:
  /// **'Scale {scale}x, offset {offset}% (unverified unless paired with clinical oximeter)'**
  String settingsSpo2Calibrated(String scale, String offset);

  /// No description provided for @settingsResetToFactory.
  ///
  /// In en, this message translates to:
  /// **'Reset to factory curve'**
  String get settingsResetToFactory;

  /// No description provided for @ecgExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export 250 Hz CSV'**
  String get ecgExportCsv;

  /// No description provided for @ecgNoiseHoldStill.
  ///
  /// In en, this message translates to:
  /// **'Noise or motion detected — hold still and check leads/finger contact'**
  String get ecgNoiseHoldStill;

  /// No description provided for @patientFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get patientFullName;

  /// No description provided for @patientFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunita Devi'**
  String get patientFullNameHint;

  /// No description provided for @patientAgeYears.
  ///
  /// In en, this message translates to:
  /// **'Age (years)'**
  String get patientAgeYears;

  /// No description provided for @patientSex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get patientSex;

  /// No description provided for @patientHeightOptional.
  ///
  /// In en, this message translates to:
  /// **'Height cm (Optional)'**
  String get patientHeightOptional;

  /// No description provided for @patientWeightOptional.
  ///
  /// In en, this message translates to:
  /// **'Weight kg (Optional)'**
  String get patientWeightOptional;

  /// No description provided for @patientKnownConditionsOptional.
  ///
  /// In en, this message translates to:
  /// **'Known Conditions (Optional)'**
  String get patientKnownConditionsOptional;

  /// No description provided for @patientKnownConditionsHint.
  ///
  /// In en, this message translates to:
  /// **'Select any chronic conditions'**
  String get patientKnownConditionsHint;

  /// No description provided for @patientProblemsOptional.
  ///
  /// In en, this message translates to:
  /// **'Current / Previous Problems (Optional)'**
  String get patientProblemsOptional;

  /// No description provided for @patientProblemsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. chest discomfort on walking, cough for 4 days...'**
  String get patientProblemsHint;

  /// No description provided for @patientLocationOptional.
  ///
  /// In en, this message translates to:
  /// **'Location (Optional)'**
  String get patientLocationOptional;

  /// No description provided for @patientPhoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone (Optional)'**
  String get patientPhoneOptional;

  /// No description provided for @patientNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Additional Notes (Optional)'**
  String get patientNotesOptional;

  /// No description provided for @patientRegisterButton.
  ///
  /// In en, this message translates to:
  /// **'Register Patient'**
  String get patientRegisterButton;

  /// No description provided for @patientBodyProfile.
  ///
  /// In en, this message translates to:
  /// **'Body profile'**
  String get patientBodyProfile;

  /// No description provided for @patientReportedProblems.
  ///
  /// In en, this message translates to:
  /// **'Reported problems'**
  String get patientReportedProblems;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
