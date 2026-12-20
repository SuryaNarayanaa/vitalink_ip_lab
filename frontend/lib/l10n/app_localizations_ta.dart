// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get pushNewInrReport => 'புதிய INR அறிக்கை';

  @override
  String get pushAPatientUploadedTheirInrReport =>
      'ஒரு நோயாளி தனது INR அறிக்கையை பதிவேற்றினார்.';

  @override
  String get pushReviewDateScheduled => 'மதிப்பாய்வு தேதி திட்டமிடப்பட்டது';

  @override
  String get pushYourReviewDateHasBeenSet =>
      'உங்கள் மதிப்பாய்வு தேதி நிர்ணயிக்கப்பட்டுள்ளது.';

  @override
  String get pushDosagePlanUpdated => 'டோஸ் திட்டம் புதுப்பிக்கப்பட்டது';

  @override
  String get pushYourDoctorUpdatedYourDosageSchedule =>
      'உங்கள் மருத்துவர் உங்கள் டோஸ் அட்டவணையை புதுப்பித்தார்.';

  @override
  String get pushReportReviewed => 'அறிக்கை மதிப்பாய்வு செய்யப்பட்டது';

  @override
  String get pushYourDoctorReviewedYourInrReport =>
      'உங்கள் மருத்துவர் உங்கள் INR அறிக்கையை மதிப்பாய்வு செய்தார்.';

  @override
  String get pushCareInstructionsUpdated =>
      'பராமரிப்பு அறிவுறுத்தல்கள் புதுப்பிக்கப்பட்டன';

  @override
  String get pushYourDoctorUpdatedYourCareInstructions =>
      'உங்கள் மருத்துவர் உங்கள் பராமரிப்பு அறிவுறுத்தல்களைப் புதுப்பித்தார்.';

  @override
  String get pushCareTeamUpdated => 'பராமரிப்புக் குழு புதுப்பிக்கப்பட்டது';

  @override
  String get pushYourAssignedDoctorHasBeenUpdated =>
      'உங்கள் நியமிக்கப்பட்ட மருத்துவர் புதுப்பிக்கப்பட்டுள்ளார்.';

  @override
  String get pushCarePlanUpdate => 'பராமரிப்புத் திட்டம் புதுப்பிப்பு';

  @override
  String get pushYourDoctorSharedANewCareUpdate =>
      'உங்கள் மருத்துவர் ஒரு புதிய பராமரிப்பு புதுப்பிப்பைப் பகிர்ந்து கொண்டார்.';

  @override
  String get pushPatientAssigned => 'நோயாளி நியமிக்கப்பட்டார்';

  @override
  String get pushAPatientHasBeenAssignedToYourRoster =>
      'உங்கள் பட்டியலில் ஒரு நோயாளி நியமிக்கப்பட்டுள்ளார்.';

  @override
  String get pushDosageReminder => 'டோஸ் நினைவூட்டல்';

  @override
  String get pushTimeToTakeAndLogYourScheduledDose =>
      'உங்கள் திட்டமிடப்பட்ட அளவை எடுத்து பதிவு செய்ய வேண்டிய நேரம் இது.';

  @override
  String get pushInrTestReminder => 'INR சோதனை நினைவூட்டல்';

  @override
  String get pushYourNextInrTestIsDueOpenVitalinkToSubmitAReport =>
      'உங்கள் அடுத்த INR சோதனை வரவிருக்கிறது. ஒரு அறிக்கையை சமர்ப்பிக்க VitaLink ஐத் திறக்கவும்.';

  @override
  String get pushUpcomingReview => 'வரவிருக்கும் பரிசோதனை';

  @override
  String get pushYouHaveAnUpcomingClinicReviewScheduled =>
      'உங்களுக்கு வரவிருக்கும் கிளினிக் பரிசோதனை திட்டமிடப்பட்டுள்ளது.';

  @override
  String get pushPatientAdherenceAlert => 'நோயாளி பின்பற்றுதல் எச்சரிக்கை';

  @override
  String get pushAPatientOnYourRosterHasMissedScheduledDoses =>
      'உங்கள் பட்டியலில் உள்ள ஒரு நோயாளி திட்டமிடப்பட்ட அளவைத் தவறவிட்டார்.';

  @override
  String get pushMissedDoseAlert => 'தவறவிட்ட டோஸ் எச்சரிக்கை';

  @override
  String get pushYouHaveMissedScheduledDosesOpenVitalinkToCheckYourPlan =>
      'நீங்கள் திட்டமிடப்பட்ட அளவைத் தவறவிட்டுவிட்டீர்கள். உங்கள் திட்டத்தை சரிபார்க்க VitaLink ஐத் திறக்கவும்.';

  @override
  String get pushVitalinkAnnouncement => 'VitaLink அறிவிப்பு';

  @override
  String get pushANewSystemAnnouncementIsAvailable =>
      'ஒரு புதிய அமைப்பு அறிவிப்பு கிடைக்கிறது.';

  @override
  String get uiChangesAreOutOfDate => 'மாற்றங்கள் காலாவதியானவை';

  @override
  String get uiRefreshResponseDidNotContainValidTokens =>
      'புதுப்பிக்கும் பதிலில் சரியான டோக்கன்கள் இல்லை';

  @override
  String uiAccessTokenRefreshFailedValue1(Object value1) {
    return 'அணுகல் - பேச்சு புதுப்பிப்பு தோல்வியடைந்ததுஃ $value1';
  }

  @override
  String get uiRequestTimedOut => 'கோரிக்கை காலாவதியானது';

  @override
  String get uiCannotReachVitalink => 'VitaLink ஐ அடைய முடியாது';

  @override
  String get uiApiRouteNotFound => 'ஏபிஐ பாதை காணப்படவில்லை';

  @override
  String get uiCancel => 'ரத்து செய்';

  @override
  String get uiDepartment => 'துறை';

  @override
  String get uiContactNumber => 'தொடர்பு எண்';

  @override
  String get ui91IsAddedAutomatically => '+ 91 தானாகவே சேர்க்கப்படுகிறது';

  @override
  String get uiContact => 'தொடர்பு கொள்ளுங்கள்';

  @override
  String get uiUpdate => 'புதுப்பிப்பு';

  @override
  String get uiAge => 'வயது';

  @override
  String get uiGender => 'பாலினம்';

  @override
  String get uiPhoneNumber => 'தொலைபேசி எண்';

  @override
  String get uiPhone => 'தொலைபேசி';

  @override
  String get uiReassign => 'மறுபரிசீலனை செய்யுங்கள்';

  @override
  String get uiLogout => 'வெளியேறு';

  @override
  String uiStatusValue1(Object value1) {
    return 'நிலை $value1';
  }

  @override
  String uiSupportedUntilValue1(Object value1) {
    return '$value1 வரை ஆதரிக்கப்பட்டது';
  }

  @override
  String get uiNotifications => 'அறிவிப்புகள்';

  @override
  String get uiEdit => 'திருத்தவும்';

  @override
  String get uiSaveChanges => 'மாற்றங்களைச் சேமிக்கவும்';

  @override
  String get uiReportFile => 'அறிக்கையிடும் கோப்பு';

  @override
  String get uiClose => 'மூடு';

  @override
  String get uiZoomOut => 'சிறிதாக்கு';

  @override
  String get uiZoomIn => 'பெரிதாக்கு';

  @override
  String get uiOpenExternally => 'வெளிப்புறமாக திறக்கவும்';

  @override
  String get uiThisReportLinkIsInvalidOrExpired =>
      'இந்த அறிக்கை இணைப்பு செல்லாது அல்லது காலாவதியாகிவிட்டது.';

  @override
  String get uiCouldNotLoadThisPdfInTheAppTheLinkMay =>
      'இந்த PDF ஐ பயன்பாட்டில் ஏற்ற முடியவில்லை. இணைப்பு காலாவதியாகி இருக்கலாம், அல்லது கோப்பு கிடைக்காமல் இருக்கலாம்.';

  @override
  String get uiCouldNotLoadThisImageInTheAppTheLinkMa =>
      'இந்தப் படத்தை பயன்பாட்டில் ஏற்ற முடியவில்லை. இணைப்பு காலாவதியாகி இருக்கலாம், அல்லது கோப்பு கிடைக்காமல் இருக்கலாம்.';

  @override
  String get uiFailedToLoadImage => 'படத்தை ஏற்ற முடியவில்லை.';

  @override
  String get uiRetry => 'மீண்டும் முயல்க';

  @override
  String get uiAreYouSureYouWantToLogout =>
      'நீங்கள் கண்டிப்பாக உள்நுழைய விரும்புகிறீர்களா?';

  @override
  String get uiViewPdf => 'பார்வை PDF';

  @override
  String get uiReviewReport => 'அறிக்கையை மறுபரிசீலனை செய்யுங்கள்';

  @override
  String get uiHome => 'முகப்பு';

  @override
  String get uiAdd => 'சேர்க்கவும்';

  @override
  String get uiReports => 'அறிக்கைகள்';

  @override
  String get uiProfile => 'சுயவிவரம்';

  @override
  String get uiPatients => 'நோயாளிகள்';

  @override
  String get uiProfileInformation => 'சுயவிவரத் தகவல்';

  @override
  String get uiName => 'பெயர்';

  @override
  String get uiEditProfile => 'சுயவிவரத்தைத் திருத்து';

  @override
  String get uiNameIsRequired => 'பெயர் தேவை';

  @override
  String get uiViewDetails => 'விவரங்களைக் காண்க';

  @override
  String get uiView => 'பார்வை';

  @override
  String get uiUpdateInr => 'INR புதுப்பிக்கவும்';

  @override
  String get uiDosage => 'மருந்தளவு';

  @override
  String get uiNotes => 'குறிப்புகள்';

  @override
  String get uiTherapyDrug => 'சிகிச்சை மருந்து';

  @override
  String get uiPersonalDetails => 'தனிப்பட்ட விவரங்கள்';

  @override
  String get uiCaregiver => 'பராமரிப்பாளர்';

  @override
  String get uiKinName => 'உறவினர்களின் பெயர்';

  @override
  String get uiKinPhone => 'கைன் தொலைபேசி';

  @override
  String get uiTherapyDetails => 'சிகிச்சை விவரங்கள்';

  @override
  String get uiStartDate => 'தொடங்கும் தேதி';

  @override
  String get uiNextReview => 'அடுத்த பரிசோதனை';

  @override
  String get uiUpdateProfile => 'சுயவிவரத்தைப் புதுப்பிக்கவும்';

  @override
  String get uiChangePassword => 'கடவுச்சொல்லை மாற்றவும்';

  @override
  String get uiKeepYourMedicalAndContactInformationCurren =>
      'உங்கள் மருத்துவ மற்றும் தொடர்புத் தகவலை தற்போதைய நிலையில் வைத்திருங்கள்';

  @override
  String get uiNextOfKinName => 'கின் பெயரின் அடுத்த பகுதி';

  @override
  String get uiKinPhoneNumber => 'உறவினர்களின் தொலைபேசி எண்';

  @override
  String get uiUseA10DigitIndianNumber =>
      '10 இலக்க இந்திய எண்ணைப் பயன்படுத்துங்கள்';

  @override
  String get uiStartDateDdMmYyyy =>
      'தொடக்க தேதி ( டிடி - எம்எம் - ஒய். ஒய். ஒய். ஒய் )';

  @override
  String get uiManagedByYourDoctorNotEditableHere =>
      'உங்கள் மருத்துவரால் நிர்வகிக்கப்படுவது இங்கே திருத்த முடியாதது';

  @override
  String get uiAuthenticatorCode => 'அங்கீகாரக் குறியீடு';

  @override
  String get uiDashboard => 'டாஷ்போர்டு';

  @override
  String get uiAddPatient => 'நோயாளியைச் சேர்க்கவும்';

  @override
  String get uiCurrentPassword => 'தற்போதைய கடவுச்சொல்';

  @override
  String get uiAction => 'நடவடிக்கை';

  @override
  String get uiAll => 'அனைத்தும்';

  @override
  String get uiSelectPatient => 'நோயாளியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get uiPatientAccountCreated => 'நோயாளி கணக்கு உருவாக்கப்பட்டது';

  @override
  String get uiShareThisOneTimePasswordWithThePatientTh =>
      'இந்த ஒரு முறை கடவுச்சொல்லை அங்கீகரிக்கப்பட்ட பாதுகாப்பான சேனல் மூலம் நோயாளியுடன் பகிர்ந்து கொள்ளுங்கள். அது மீண்டும் காட்டப்படாது.';

  @override
  String get uiTemporaryPassword => 'தற்காலிக கடவுச்சொல்';

  @override
  String get uiIHaveRecordedItSecurely =>
      'நான் அதை பாதுகாப்பாக பதிவு செய்துள்ளேன்';

  @override
  String get uiTherapyStartDate => 'சிகிச்சை தொடங்கும் தேதி';

  @override
  String get uiKinContact => 'உறவினர் தொடர்பு';

  @override
  String get uiMedicalHistory => 'மருத்துவ வரலாறு';

  @override
  String get uiAddMedicalHistory => '+ மருத்துவ வரலாற்றைச் சேர்க்கவும்';

  @override
  String uiValue1IsRequired(Object value1) {
    return '$value1 தேவைப்படுகிறது';
  }

  @override
  String uiValue1MustBeAValidNumber(Object value1) {
    return '$value1 ஒரு செல்லுபடியாகும் எண்ணாக இருக்க வேண்டும்';
  }

  @override
  String uiValue1MustBeAWholeNumber(Object value1) {
    return '$value1 ஒரு முழு எண்ணாக இருக்க வேண்டும்';
  }

  @override
  String uiValue1MustBeGreaterThanValue2(Object value1, Object value2) {
    return '$value1 என்பது $value2 ஐ விட அதிகமாக இருக்க வேண்டும்';
  }

  @override
  String uiValue1MustBeAtLeastValue2(Object value1, Object value2) {
    return '$value1 குறைந்தது $value2 ஆக இருக்க வேண்டும்';
  }

  @override
  String uiValue1MustNotExceedValue2(Object value1, Object value2) {
    return '$value1 என்பது $value2 க்கு மிகாமல் இருக்க வேண்டும்';
  }

  @override
  String uiValue1MustBeGreaterThanTargetInrMin(Object value1) {
    return '$value1 இலக்கு INR நிமிடத்தை விட அதிகமாக இருக்க வேண்டும்';
  }

  @override
  String get uiSelect => 'தேர்ந்தெடுக்கவும்';

  @override
  String uiValue1DoseIsRequired(Object value1) {
    return '$value1 டோஸ் தேவைப்படுகிறது';
  }

  @override
  String uiValue1DoseMustBeNumeric(Object value1) {
    return '$value1 டோஸ் எண்ணாக இருக்க வேண்டும்';
  }

  @override
  String uiValue1DoseMustBeGreaterThan0(Object value1) {
    return '$value1 டோஸ் 0 ஐ விட அதிகமாக இருக்க வேண்டும்';
  }

  @override
  String get uiMg => 'mg';

  @override
  String get uiPatientOverview => 'நோயாளி கண்ணோட்டம்';

  @override
  String uiNeedsAttentionValue1(Object value1) {
    return 'கவனம் தேவை ( $value1 )';
  }

  @override
  String uiAllPatientsValue1(Object value1) {
    return 'அனைத்து நோயாளிகளும் ( $value1 )';
  }

  @override
  String get uiRefreshPatientOverview =>
      'நோயாளியின் கண்ணோட்டத்தைப் புதுப்பிக்கவும்';

  @override
  String get uiShowingTheLastLoadedPatientDataRefreshFai =>
      'கடைசியாக ஏற்றப்பட்ட நோயாளியின் தரவைக் காட்டுகிறது. புதுப்பிப்பதில் தோல்வியுற்றது மேலே உள்ள மறுபயன்பாட்டைப் பயன்படுத்தவும்.';

  @override
  String uiSearchValue1PatientsByNameOrOpNumber(Object value1) {
    return '$value1 நோயாளிகளை பெயர் அல்லது OP எண்ணால் தேடுங்கள்';
  }

  @override
  String get uiCards => 'அட்டைகள்';

  @override
  String get uiTable => 'அட்டவணை';

  @override
  String get uiCouldNotLoadProfile => 'சுயவிவரத்தை ஏற்ற முடியவில்லை';

  @override
  String get uiSearchByNameOrOpNumber => 'பெயர் அல்லது OP எண் மூலம் தேடுங்கள்.';

  @override
  String get uiPrevious => 'இதற்கு முன்பு';

  @override
  String get uiNext => 'அடுத்து';

  @override
  String get uiReviewPatientReports =>
      'நோயாளிகளின் அறிக்கைகளை மறுபரிசீலனை செய்யுங்கள்';

  @override
  String uiOpValue1(Object value1) {
    return 'OP # $value1';
  }

  @override
  String uiValue1Yrs(Object value1) {
    return '$value1 ஆண்டுகள்';
  }

  @override
  String get uiQuickActions => 'விரைவான நடவடிக்கைகள்';

  @override
  String get uiUpdateReview => 'புதுப்பித்தல் மதிப்பாய்வு';

  @override
  String get uiUpdateNextReviewDate =>
      'அடுத்த மதிப்பாய்வு தேதியை புதுப்பிக்கவும்';

  @override
  String get uiReassignPatient => 'நோயாளியை மறுபரிசீலனை செய்யுங்கள்';

  @override
  String get uiSelectADoctorToReassignThisPatient =>
      'இந்த நோயாளியை மீண்டும் நியமிக்க ஒரு மருத்துவரைத் தேர்ந்தெடுக்கவும்ஃ';

  @override
  String get uiNotSet => 'அமைக்கப்படவில்லை';

  @override
  String get uiMedicalConfiguration => 'மருத்துவ அமைப்பு';

  @override
  String get uiTargetInr => 'இலக்கு INR';

  @override
  String get uiWeeklyDosage => 'வாராந்திர டோஸ்';

  @override
  String get uiEditDosage => 'அளவைத் திருத்து';

  @override
  String get uiNextOfKin => 'அடுத்த கின்';

  @override
  String get uiNoNextOfKinInformationAvailable =>
      'உறவினர்களின் அடுத்த தகவல் எதுவும் கிடைக்கவில்லை';

  @override
  String get uiRelation => 'உறவு';

  @override
  String get uiNoMedicalHistoryRecorded =>
      'மருத்துவ வரலாறு எதுவும் பதிவு செய்யப்படவில்லை';

  @override
  String get uiSideEffects => 'பக்க விளைவுகள்';

  @override
  String get uiIllness => 'நோய்';

  @override
  String get uiLifestyle => 'வாழ்க்கை முறை';

  @override
  String get uiOtherMedications => 'பிற மருந்துகள்';

  @override
  String get uiMonitoringLogs => 'கண்காணிப்பு பதிவுகள்';

  @override
  String get uiNoMonitoringLogsReportedByThePatientYet =>
      'நோயாளியால் இன்னும் கண்காணிப்பு பதிவுகள் எதுவும் தெரிவிக்கப்படவில்லை';

  @override
  String get uiSomethingWentWrong => 'ஏதோ தவறு நடந்துவிட்டது';

  @override
  String get uiPreviousMonth => 'கடந்த மாதம்';

  @override
  String get uiNextMonth => 'அடுத்த மாதம்';

  @override
  String uiValue1TakenAndValue2NotRecorded(Object value1, Object value2) {
    return '$value1 எடுக்கப்பட்டது மற்றும் $value2 பதிவு செய்யப்படவில்லை';
  }

  @override
  String get uiReadTheReportAddNotesAndExplicitlyRecord =>
      'அறிக்கையைப் படியுங்கள், குறிப்புகளைச் சேர்க்கவும், உங்கள் மதிப்பாய்வை வெளிப்படையாகப் பதிவு செய்யவும்.';

  @override
  String get uiReviewNotes => 'குறிப்புகளை மறுபரிசீலனை செய்யுங்கள்';

  @override
  String get uiClinicalObservationsAndInstructions =>
      'மருத்துவ அவதானிப்புகள் மற்றும் அறிவுறுத்தல்கள்';

  @override
  String get uiRecordReportReview => 'பதிவு அறிக்கை ஆய்வு';

  @override
  String get uiConfirmsYouHaveReviewedThisReport =>
      'இந்த அறிக்கையை நீங்கள் மதிப்பாய்வு செய்துள்ளீர்கள் என்பதை உறுதிப்படுத்துகிறது';

  @override
  String get uiSaveReview => 'மதிப்பாய்வைச் சேமிக்கவும்';

  @override
  String get uiConfirmYourNewPassword =>
      'உங்கள் புதிய கடவுச்சொல்லை உறுதிப்படுத்தவும்';

  @override
  String get uiPasswordsDoNotMatch => 'கடவுச்சொற்கள் பொருந்தாது';

  @override
  String get uiNewPasswordIsRequired => 'புதிய கடவுச்சொல் தேவைப்படுகிறது';

  @override
  String get uiNewPasswordMustDifferFromCurrentPassword =>
      'புதிய கடவுச்சொல் தற்போதைய கடவுச்சொல்லிலிருந்து வேறுபட்டிருக்க வேண்டும்';

  @override
  String get uiCurrentPasswordIsRequired =>
      'தற்போதைய கடவுச்சொல் தேவைப்படுகிறது';

  @override
  String get uiNewPassword => 'புதிய கடவுச்சொல்';

  @override
  String get uiConfirmNewPassword => 'புதிய கடவுச்சொல்லை உறுதிப்படுத்தவும்';

  @override
  String get uiUsername => 'பயனர் பெயர்';

  @override
  String get uiUsernameIsRequired => 'பயனர்பெயர் தேவைப்படுகிறது';

  @override
  String get uiPassword => 'கடவுச்சொல்';

  @override
  String get uiPasswordIsRequired => 'கடவுச்சொல் தேவை';

  @override
  String get uiMustBeAtLeast6Characters =>
      'குறைந்தபட்சம் 6 எழுத்துக்களாக இருக்க வேண்டும்';

  @override
  String get uiOtpCode => 'OTP குறியீடு';

  @override
  String get uiOtpCodeIsRequired => 'OTP குறியீடு தேவைப்படுகிறது';

  @override
  String get uiVerifyOtp => 'வெரிஃபி OTP';

  @override
  String get uiBack => 'பின்னோக்கி';

  @override
  String get uiAuthenticatorCodeIsRequired =>
      'அங்கீகாரக் குறியீடு தேவைப்படுகிறது';

  @override
  String get uiEnterThe6DigitCode => '6 இலக்க குறியீட்டை உள்ளிடவும்';

  @override
  String get uiLoadSetup => 'ஏற்ற செட்அப்';

  @override
  String get uiCopySetupKey => 'அமைப்பு விசையை நகலெடுக்கவும்';

  @override
  String get uiActivateAndSignIn =>
      'செயலில் ஈடுபடுங்கள் மற்றும் உள்நுழையுங்கள்';

  @override
  String get uiUpdating => 'புதுப்பித்தல்';

  @override
  String get uiMarkAllRead => 'அனைத்து வாசிப்புகளையும் குறிக்கவும்';

  @override
  String get uiUnread => 'படிக்கவில்லை';

  @override
  String get uiTotal => 'மொத்த';

  @override
  String get uiUnknownTime => 'அறியப்படாத நேரம்';

  @override
  String get uiJustNow => 'இப்போதுதான்';

  @override
  String uiValue1MAgo(Object value1) {
    return '$value1 நிமிடம் முன்';
  }

  @override
  String uiValue1HAgo(Object value1) {
    return '$value1 மணி முன்';
  }

  @override
  String uiValue1DAgo(Object value1) {
    return '$value1 நாள் முன்';
  }

  @override
  String get uiSmartHealthTracking => 'ஸ்மார்ட் ஹெல்த் டிராக்கிங்';

  @override
  String get uiMonitorYourHealthVitalsAndInrLevelsWithP =>
      'எங்கள் மேம்பட்ட கண்காணிப்பு முறையைப் பயன்படுத்தி உங்கள் சுகாதார முக்கிய அம்சங்கள் மற்றும் INR நிலைகளை துல்லியமாகவும் எளிதாகவும் கண்காணிக்கவும்.';

  @override
  String get uiTeamCollaboration => 'குழு ஒத்துழைப்பு';

  @override
  String get uiWorkTogetherEfficientlyAndManageYourHealth =>
      'திறமையாக ஒன்றிணைந்து, மருத்துவர்கள் மற்றும் பராமரிப்பாளர்களுடன் ஒரு மையப்படுத்தப்பட்ட மேடையில் உங்கள் சுகாதாரப் பயணத்தை நிர்வகிக்கவும்.';

  @override
  String get uiRealTimeAlerts => 'நிகழ்நேர எச்சரிக்கைகள்';

  @override
  String get uiStayInformedWithInstantNotificationsForYou =>
      'உங்கள் டோஸ் அட்டவணைகள் மற்றும் முக்கியமான சுகாதார அறிக்கை புதுப்பிப்புகளுக்கான உடனடி அறிவிப்புகளுடன் தகவல் தெரிவிக்கவும்.';

  @override
  String get uiSkip => 'தவிர்க்கவும்';

  @override
  String get uiNewDoctorUpdates => 'புதிய டாக்டர் அப்டேட்ஸ்';

  @override
  String get uiLater => 'பின்னர்';

  @override
  String get uiViewUpdates => 'புதுப்பிப்புகளைக் காண்க';

  @override
  String get uiDosageManagement => 'டோஸ் மேலாண்மை';

  @override
  String get uiHealthReports => 'சுகாதார அறிக்கைகள்';

  @override
  String get uiMyProfile => 'எனது சுயவிவரம்';

  @override
  String get uiCheckAllThatApply => 'பொருந்தும் அனைத்தையும் சரிபார்க்கவும்ஃ';

  @override
  String get uiDescribeAnyOtherSideEffectsYouAreExperien =>
      'நீங்கள் அனுபவிக்கும் வேறு ஏதேனும் பக்க விளைவுகளை விவரிக்கவும்';

  @override
  String get uiEnterAdditionalDetails => 'கூடுதல் விவரங்களை உள்ளிடவும்...';

  @override
  String get uiSubmitReport => 'அறிக்கையை சமர்ப்பிக்கவும்';

  @override
  String get uiNextReviewDate => 'அடுத்த மதிப்பாய்வு தேதி';

  @override
  String get uiLatestInr => 'கடைசி INR';

  @override
  String get uiInstruction => 'அறிவுறுத்தல்';

  @override
  String get uiNoSpecialInstructionsRecorded =>
      'சிறப்பு அறிவுறுத்தல்கள் எதுவும் பதிவு செய்யப்படவில்லை.';

  @override
  String get uiInrHistoryTrend => 'INR வரலாற்றுப் போக்கு';

  @override
  String get uiCurrentPrescription => 'தற்போதைய பரிந்துரை';

  @override
  String get uiDoseMg => 'மருந்தளவு (mg)';

  @override
  String get uiDoctorUpdates => 'டாக்டர் அப்டேட்ஸ்';

  @override
  String get uiNoRecentDoctorChanges =>
      'சமீபத்திய மருத்துவர் எந்த மாற்றமும் இல்லை.';

  @override
  String get uiViewDosageCalendar => 'அளவீட்டு நாட்காட்டியைக் காண்க';

  @override
  String get uiMissedDoses => 'தவறவிட்ட டோஸ்';

  @override
  String get uiMissedDosesFromTheLast7DaysTapADateTo =>
      'கடந்த 7 நாட்களில் டோஸ்கள் தவறவிட்டன. அதை எடுத்ததாகக் குறிக்க ஒரு தேதியைத் தட்டவும்.';

  @override
  String get uiAreYouSureYouWantToMarkThisDoseAsTaken =>
      'இந்த டோஸ் எடுக்கப்பட்டதைக் குறிக்க நீங்கள் உறுதியாக விரும்புகிறீர்களா?';

  @override
  String get uiConfirm => 'உறுதிப்படுத்தவும்';

  @override
  String get uiInrValue => 'INR மதிப்புஃ';

  @override
  String get uiDateOfTest => 'தேர்வு தேதிஃ';

  @override
  String get uiUploadDocument => 'ஆவணத்தை பதிவேற்றவும்ஃ';

  @override
  String get uiSubmitInrReport => 'INR அறிக்கையை சமர்ப்பிக்கவும்';

  @override
  String get uiCouldNotLoadReports => 'அறிக்கைகளை ஏற்ற முடியவில்லை';

  @override
  String get uiNoReportsYet => 'இதுவரை எந்த அறிக்கையும் இல்லை';

  @override
  String get uiYourSubmittedReportsWillAppearHere =>
      'நீங்கள் சமர்ப்பித்த அறிக்கைகள் இங்கே தோன்றும்';

  @override
  String get uiPreviousReports => 'முந்தைய அறிக்கைகள்';

  @override
  String get uiDoctorSFeedback => 'மருத்துவரின் கருத்து';

  @override
  String get uiViewReport => 'அறிக்கையைக் காண்க';

  @override
  String get uiPleaseEnterInrValue => 'INR மதிப்பை உள்ளிடவும்';

  @override
  String get uiPleaseEnterAValidNumber => 'செல்லுபடியாகும் எண்ணை உள்ளிடவும்';

  @override
  String get uiInrValueMustBeBetween0And20 =>
      'INR மதிப்பு 0 மற்றும் 20 க்கு இடையில் இருக்க வேண்டும்';

  @override
  String get uiUpdatesFromYourCareTeam =>
      'உங்கள் பராமரிப்பு குழுவிலிருந்து புதுப்பிப்புகள்.';

  @override
  String get uiBackToLogin => 'மீண்டும் உள்நுழையுங்கள்';

  @override
  String get uiCheckTheDetails => 'விவரங்களை சரிபார்க்கவும்';

  @override
  String get uiSessionExpired => 'அமர்வு காலாவதியானது';

  @override
  String get uiAccessNotAllowed => 'அணுக அனுமதி இல்லை';

  @override
  String get uiThisServiceIsUnavailable => 'இந்த சேவை கிடைக்கவில்லை';

  @override
  String get uiAccountTemporarilyLocked => 'கணக்கு தற்காலிகமாக முடக்கப்பட்டது';

  @override
  String get uiThisSignInStepExpired => 'இந்த உள்நுழைவு படி காலாவதியாகிவிட்டது';

  @override
  String get uiPleaseSlowDown => 'தயவுசெய்து மெதுவாக்குங்கள்';

  @override
  String get uiFileOrRequestTooLarge => 'கோப்பு அல்லது கோரிக்கை மிகப் பெரியது';

  @override
  String get uiServerProblem => 'சேவையகத்தில் சிக்கல்';

  @override
  String get uiUnexpectedServerResponse => 'எதிர்பாராத சேவையக பதில்';

  @override
  String get uiAppUpdateNeeded => 'பயன்பாட்டு புதுப்பிப்பு தேவை';

  @override
  String get uiUnableToReachTheServerPleaseTryAgainInA =>
      'சேவையகத்தை அணுக முடியவில்லை. தயவுசெய்து ஒரு கணத்தில் மீண்டும் முயற்சிக்கவும்.';

  @override
  String get uiServerConfigurationErrorPleaseContactSuppor =>
      'சேவையக கட்டமைப்பில் பிழை. தயவுசெய்து ஆதரவைத் தொடர்பு கொள்ளுங்கள்.';

  @override
  String get uiOk => 'சரி';

  @override
  String get uiLogin => 'உள்நுழை';

  @override
  String get uiVerify => 'வெரிஃபி';

  @override
  String get uiDay => 'நாள்';

  @override
  String get uiNotificationPushMessage =>
      'உங்களிடம் ஒரு புதிய VitaLink புதுப்பிப்பு உள்ளது';

  @override
  String get uiNotificationDosageTitle => 'உங்கள் மருந்துக்கான நேரம்';

  @override
  String uiNotificationDosageMessage(Object dose, Object drugName) {
    return 'இன்று $drugName $dose mg எடுத்துக்கொள்ளுங்கள்.';
  }

  @override
  String get uiNotificationInrTitle => 'INR சோதனை நிலுவையில் உள்ளது';

  @override
  String get uiNotificationInrMessage =>
      'தயவுசெய்து உங்கள் INR சோதனை முடிவை சமர்ப்பிக்கவும், இதனால் உங்கள் பராமரிப்பு குழு அதை மதிப்பாய்வு செய்யலாம்.';

  @override
  String get uiNotificationReviewTitle =>
      'மருத்துவ பரிசோதனை நாள் நெருங்குகிறது';

  @override
  String uiNotificationReviewMessage(Object date) {
    return 'உங்கள் அடுத்த பராமரிப்பு மதிப்பாய்வு $date க்கு திட்டமிடப்பட்டுள்ளது.';
  }

  @override
  String get uiNotificationMissedTitle => 'மருந்துகளின் அளவுகளில் கவனம் தேவை';

  @override
  String uiNotificationMissedPatient(Object count, Object days) {
    return 'கடந்த $days நாட்களில் நீங்கள் $count டோஸ்களை தவறவிட்டுள்ளீர்கள்.';
  }

  @override
  String uiNotificationMissedDoctor(Object count, Object days) {
    return 'உங்கள் பட்டியலில் உள்ள ஒரு நோயாளி கடந்த $days நாட்களில் $count திட்டமிடப்பட்ட டோஸ்களை தவறவிட்டார்.';
  }

  @override
  String get uiNotificationDosageupdatedTitle => 'டோஸ் புதுப்பிக்கப்பட்டது';

  @override
  String get uiNotificationDosageupdatedMessage =>
      'உங்கள் வாராந்திர டோஸ் திட்டம் உங்கள் மருத்துவரால் புதுப்பிக்கப்பட்டது.';

  @override
  String get uiNotificationReportupdatedTitle =>
      'மருத்துவர் குறிப்பு சேர்க்கப்பட்டது';

  @override
  String get uiNotificationReportupdatedMessage =>
      'உங்கள் மருத்துவர் உங்கள் INR அறிக்கையில் குறிப்புகளைச் சேர்த்துள்ளார்.';

  @override
  String get uiNotificationReviewupdatedTitle =>
      'அடுத்த மதிப்பாய்வு புதுப்பிக்கப்பட்டது';

  @override
  String uiNotificationReviewupdatedMessage(Object date) {
    return 'உங்கள் அடுத்த மதிப்பாய்வு தேதி $date ஆக புதுப்பிக்கப்பட்டது.';
  }

  @override
  String get uiNotificationInstructionsupdatedTitle =>
      'அறிவுறுத்தல்கள் புதுப்பிக்கப்பட்டன';

  @override
  String get uiNotificationInstructionsupdatedMessage =>
      'உங்கள் மருத்துவர் உங்கள் பராமரிப்பு அறிவுறுத்தல்களைப் புதுப்பித்தார்.';

  @override
  String get uiNotificationReassignedTitle => 'மருத்துவர் மாற்றம்';

  @override
  String uiNotificationReassignedMessage(Object doctor) {
    return 'உங்கள் பராமரிப்பு $doctor க்கு மீண்டும் ஒதுக்கப்பட்டுள்ளது.';
  }

  @override
  String uiErrorValue1(Object value1) {
    return 'பிழைஃ $value1';
  }

  @override
  String get uiPatientReassignedSuccessfully =>
      'நோயாளி வெற்றிகரமாக மீண்டும் நியமிக்கப்பட்டார்';

  @override
  String uiTryAgainInValue1(Object value1) {
    return '$value1 இல் மீண்டும் முயற்சிக்கவும்.';
  }

  @override
  String get uiNoDosagePrescribed => 'பரிந்துரைக்கப்பட்ட அளவு இல்லை';

  @override
  String uiValue1Mg(Object value1) {
    return '$value1 mg';
  }

  @override
  String get uiCannotOpenThisFileExternally =>
      'இந்த கோப்பை வெளிப்புறமாக திறக்க முடியவில்லை';

  @override
  String uiErrorOpeningFileValue1(Object value1) {
    return 'கோப்பைத் திறப்பதில் பிழைஃ $value1';
  }

  @override
  String get uiPdfReport => 'PDF அறிக்கை';

  @override
  String get uiFilePreview => 'கோப்பு முன்னோட்டம்';

  @override
  String get uiLoadingPdf => 'PDF ஐ ஏற்றுகிறது';

  @override
  String uiLoadingPdfValue1(Object value1) {
    return 'PDF... $value1% ஏற்றப்படுகிறது';
  }

  @override
  String get uiNoInrReports => 'எண் INR அறிக்கைகள்';

  @override
  String get uiNoInrTestResultsHaveBeenRecordedYetForT =>
      'இந்த நோயாளிக்கு INR சோதனை முடிவுகள் இன்னும் பதிவு செய்யப்படவில்லை.';

  @override
  String get uiNoFileUrlAvailable => 'கோப்பின் URL இல்லை';

  @override
  String uiInvalidUrlFormatValue1(Object value1) {
    return 'செல்லாத URL வடிவம்ஃ $value1';
  }

  @override
  String uiInrValue1(Object value1) {
    return 'INR $value1';
  }

  @override
  String get uiClinicalNotes => 'மருத்துவ குறிப்புகள்';

  @override
  String get uiProfileUpdatedSuccessfully =>
      'சுயவிவரம் வெற்றிகரமாக புதுப்பிக்கப்பட்டது';

  @override
  String get uiUpdateYourProfileInformation =>
      'உங்கள் சுயவிவரத் தகவலைப் புதுப்பிக்கவும்';

  @override
  String get uiPatientName => 'நோயாளியின் பெயர்';

  @override
  String get uiSignOut => 'வெளியேறு';

  @override
  String uiFailedValue1(Object value1) {
    return 'தோல்வியுற்றதுஃ $value1';
  }

  @override
  String uiWelcomeValue1(Object value1) {
    return 'வரவேற்கிறேன், $value1';
  }

  @override
  String get uiOp => 'OP #';

  @override
  String get uiAttention => 'கவனம்';

  @override
  String get uiNoPatientsMatchThisViewTryAllPatientsOr =>
      'எந்த நோயாளியும் இந்த பார்வையுடன் பொருந்தவில்லை. அனைத்து நோயாளிகளையும் முயற்சிக்கவும் அல்லது உங்கள் தேடலை அழிக்கவும்.';

  @override
  String uiOpValue1Alt(Object value1) {
    return 'OP #: $value1';
  }

  @override
  String get uiPatientReports => 'நோயாளி அறிக்கைகள்';

  @override
  String get uiSelectPatientToViewReports =>
      'அறிக்கைகளைக் காண நோயாளியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get uiNoPatientSelected => 'நோயாளி தேர்வு செய்யப்படவில்லை';

  @override
  String get uiPleaseSelectAPatientFromTheDropdownAbove =>
      'நோயாளியின் INR அறிக்கையின் வரலாற்றைப் பார்க்க மேலே உள்ள கீழ்தோன்றலில் இருந்து ஒரு நோயாளியைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get uiPullDownToRefreshAfterAPatientUploadsAN =>
      'ஒரு நோயாளி ஒரு புதிய INR அறிக்கையைப் பதிவேற்றிய பிறகு புத்துணர்ச்சியடைய கீழே இழுக்கவும்.';

  @override
  String get uiReportReviewSaved => 'அறிக்கை மதிப்பாய்வு சேமிக்கப்படுகிறது';

  @override
  String uiValue1OpValue2(Object value1, Object value2) {
    return '$value1·OP # $value2';
  }

  @override
  String get uiTapToSelect => 'தேர்ந்தெடுக்க தட்டவும்';

  @override
  String get uiOpLoginIdUnavailable => 'OP / உள்நுழைவு ID கிடைக்கவில்லை';

  @override
  String get uiInrReports => 'INR அறிக்கைகள்';

  @override
  String get uiPatientDetails => 'நோயாளி விவரங்கள்';

  @override
  String get uiInvalidPatient => 'செல்லாத நோயாளி';

  @override
  String get uiPatientNotFound => 'நோயாளி கண்டுபிடிக்கப்படவில்லை';

  @override
  String get uiSelectDate => 'தேதியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get uiReviewDateUpdatedSuccessfully =>
      'மதிப்பாய்வு தேதி வெற்றிகரமாக புதுப்பிக்கப்பட்டது';

  @override
  String uiIdValue1(Object value1) {
    return 'ID: $value1';
  }

  @override
  String get uiInstructions => 'அறிவுறுத்தல்கள்';

  @override
  String get uiDosageUpdatedSuccessfully =>
      'டோஸ் வெற்றிகரமாக புதுப்பிக்கப்பட்டது';

  @override
  String get uiUnknown => 'அறியாதது';

  @override
  String uiDurationValue1Value2(Object value1, Object value2) {
    return 'காலம்ஃ $value1 $value2';
  }

  @override
  String get uiDoseHistoryUnavailableRefreshThePatientRec =>
      'டோஸ் வரலாறு கிடைக்கவில்லை. மீண்டும் முயற்சிக்க நோயாளியின் பதிவை புதுப்பிக்கவும்.';

  @override
  String get uiDoseHistory => 'டோஸ் வரலாறு';

  @override
  String uiDoseRecordingByDayValue1(Object value1) {
    return 'நாளொன்றுக்கு $value1 டோஸ் பதிவு செய்யப்பட்டது';
  }

  @override
  String get uiMonth => 'மாதம்';

  @override
  String uiLastValue1Days(Object value1) {
    return 'கடந்த $value1 நாட்கள்';
  }

  @override
  String get uiNoAttentionNeeded => 'கவனம் தேவை இல்லை';

  @override
  String get uiReviewReportAlt => 'மறுஆய்வு அறிக்கை';

  @override
  String get uiPasswordUpdatedPleaseSignInWithYourNewPa =>
      'கடவுச்சொல் புதுப்பிக்கப்பட்டது. தயவுசெய்து உங்கள் புதிய கடவுச்சொல்லுடன் உள்நுழையவும்.';

  @override
  String get uiSetANewPassword => 'புதிய கடவுச்சொல்லை அமைக்கவும்';

  @override
  String get uiForSecurityReplaceYourTemporaryPasswordBef =>
      'பாதுகாப்பிற்காக, VitaLink ஐப் பயன்படுத்துவதற்கு முன்பு உங்கள் தற்காலிக கடவுச்சொல்லை மாற்றவும். சேமிப்புக்குப் பிறகு, நீங்கள் மீண்டும் உள்நுழைய வேண்டும்.';

  @override
  String get uiChooseAStrongPasswordAfterSavingAllSessio =>
      'ஒரு வலுவான கடவுச்சொல்லைத் தேர்ந்தெடுக்கவும். சேமித்த பிறகு, அனைத்து அமர்வுகளும் முடிவடையும், நீங்கள் மீண்டும் உள்நுழைய வேண்டும்.';

  @override
  String get uiSaveAndContinue => 'சேமித்து தொடருங்கள்';

  @override
  String get uiUpdatePassword => 'கடவுச்சொல்லை புதுப்பிக்கவும்';

  @override
  String get uiPleaseSetANewPasswordToContinue =>
      'தொடர தயவுசெய்து ஒரு புதிய கடவுச்சொல்லை அமைக்கவும்';

  @override
  String get uiLoginSuccessful => 'உள்நுழைவு வெற்றிகரமாக';

  @override
  String get uiLoginFailedUnknownUserRoleFromServer =>
      'உள்நுழைவு தோல்வியடைந்ததுஃ சேவையகத்திலிருந்து அறியப்படாத பயனர் பங்கு';

  @override
  String uiOtpSentToValue1(Object value1) {
    return '$value1 க்கு OTP அனுப்பப்பட்டது';
  }

  @override
  String get uiSetupKeyCopied => 'செட்அப் விசை நகலெடுக்கப்பட்டது.';

  @override
  String get uiWelcomeBack => 'மீண்டும் வரவேற்கிறேன்';

  @override
  String get uiForgotYourPasswordContactYourAdministrator =>
      'கடவுச்சொல்லை மறந்துவிட்டீர்களா? அதை மீட்டமைக்க உங்கள் நிர்வாகியைத் தொடர்பு கொள்ளுங்கள்.';

  @override
  String get uiVerifyYourPhone => 'உங்கள் தொலைபேசியை சரிபார்க்கவும்';

  @override
  String uiEnterTheOtpSentToValue1(Object value1) {
    return '$value1 க்கு அனுப்பப்பட்ட OTP ஐ உள்ளிடவும்.';
  }

  @override
  String uiValue1AttemptsRemaining(Object value1) {
    return '$value1 முயற்சிகள் எஞ்சியுள்ளன';
  }

  @override
  String get uiAuthenticatorVerification => 'அங்கீகாரச் சரிபார்ப்பு';

  @override
  String get uiEnterThe6DigitCodeFromYourAuthenticatorA =>
      'உங்கள் அங்கீகார பயன்பாட்டிலிருந்து 6 இலக்க குறியீட்டை உள்ளிடவும்.';

  @override
  String get uiSetUpAuthenticator => 'அங்கீகாரத்தை அமைக்கவும்';

  @override
  String get uiYourAdministratorAccountRequiresAnAuthentic =>
      'உங்கள் நிர்வாகக் கணக்கில் உள்நுழைவதற்கு முன்பு ஒரு அங்கீகார பயன்பாடு தேவைப்படுகிறது. QR குறியீட்டை ஸ்கேன் செய்து, பின்னர் 6 இலக்க குறியீட்டை உள்ளிடவும்.';

  @override
  String get uiIfYouCannotScanTheCodeEnterThisSetupKey =>
      'நீங்கள் குறியீட்டை ஸ்கேன் செய்ய முடியாவிட்டால், உங்கள் அங்கீகார பயன்பாட்டில் இந்த அமைப்பு விசையை உள்ளிடவும்.';

  @override
  String get uiNotification => 'அறிவிப்பு';

  @override
  String get uiNew => 'புதியது';

  @override
  String get uiRead => 'படியுங்கள்';

  @override
  String get uiInbox => 'இன்பாக்ஸ்';

  @override
  String get uiYouHave1UnreadDoctorUpdate =>
      'உங்களிடம் 1 படிக்கப்படாத டாக்டர் புதுப்பிப்பு உள்ளது.';

  @override
  String uiYouHaveValue1UnreadDoctorUpdates(Object value1) {
    return 'உங்களிடம் $value1 படிக்கப்படாத மருத்துவர்களின் புதுப்பிப்புகள் உள்ளன.';
  }

  @override
  String get uiSideEffectsReportedSuccessfully =>
      'பக்க விளைவுகள் வெற்றிகரமாக பதிவாகியுள்ளன!';

  @override
  String get uiReportSubmittedSuccessfully =>
      'அறிக்கை வெற்றிகரமாக சமர்ப்பிக்கப்பட்டது!';

  @override
  String get uiPleaseEnterADescription =>
      'தயவுசெய்து ஒரு விளக்கத்தை உள்ளிடவும்';

  @override
  String get uiPleaseSelectAtLeastOneSideEffectOrEnter =>
      'குறைந்தபட்சம் ஒரு பக்க விளைவையாவது தேர்ந்தெடுக்கவும் அல்லது ஒரு விளக்கத்தை உள்ளிடவும்';

  @override
  String get uiGuestPatient => 'விருந்தினர் நோயாளி';

  @override
  String uiAgeValue1GenderValue2(Object value1, Object value2) {
    return '( வயதுஃ $value1, பாலினம்ஃ $value2 )';
  }

  @override
  String uiValue1New(Object value1) {
    return '$value1 புதிய';
  }

  @override
  String get uiDoctorUpdate => 'டாக்டர் புதுப்பிப்பு';

  @override
  String uiInrValue1Alt(Object value1) {
    return 'INR: $value1';
  }

  @override
  String get uiDoseMarkedAsTaken => 'மருந்து எடுத்ததாகப் பதிவு செய்யப்பட்டது';

  @override
  String get uiNoMissedDosesInTheLast7Days =>
      'கடந்த 7 நாட்களில் தவறவிட்ட டோஸ்கள் எதுவும் இல்லை';

  @override
  String get uiMarkDoseAsTaken => 'மருந்து எடுத்ததாகப் பதிவு செய்';

  @override
  String get uiSelectAFile => 'ஒரு கோப்பைத் தேர்ந்தெடுக்கவும்';

  @override
  String get uiNeedsAttention => 'கவனம் தேவை';

  @override
  String get uiNotificationChannelname => 'VitaLink புதுப்பிப்புகள்';

  @override
  String get uiNotificationPushTitle => 'VitaLink புதுப்பிப்பு';

  @override
  String get uiScreensDosagecalendarTitle => 'டோஸ் நாட்காட்டி';

  @override
  String get uiDoctorTableMissingOp => 'OP எண் காணவில்லை';

  @override
  String get uiInrTrendPeriod => 'காலம்';

  @override
  String get uiInrTrendThisMonth => 'இந்த மாதம்';

  @override
  String get uiInrTrendSixMonths => 'கடந்த 6 மாதங்கள்';

  @override
  String get uiInrTrendYear => 'கடந்த 12 மாதங்கள்';

  @override
  String get uiInrTrendEmpty => 'இந்த காலகட்டத்தில் INR முடிவுகள் இல்லை.';

  @override
  String uiInrTrendRange(Object count, Object end, Object start) {
    return '$start முதல் $end வரையிலான முடிவுகள்ஃ $count';
  }

  @override
  String get pushNewInrReportSubmitted =>
      'புதிய INR அறிக்கை சமர்ப்பிக்கப்பட்டது';

  @override
  String
  pushPatientSubmittedAnInrOfValueOpenReportsToReviewAgainstTheirPrescribedT(
    Object patient,
    Object value,
  ) {
    return '$patient சமர்ப்பித்த INR மதிப்பு $value. இலக்கு வரம்புடன் ஒப்பிட அறிக்கைகளைத் திறக்கவும்.';
  }

  @override
  String get pushAPatientCaseHasBeenReassignedToYourRoster =>
      'ஒரு நோயாளி உங்கள் பட்டியலுக்கு மாற்றப்பட்டுள்ளார்.';

  @override
  String get pushPatientAssignedToYourRoster =>
      'உங்கள் பட்டியலில் புதிய நோயாளி';

  @override
  String get labelRetry => 'மீண்டும் முயல்க';

  @override
  String get labelDismiss => 'மூடு';

  @override
  String get labelPasswordHasExpiredChangeYourPasswordBeforeContinuing =>
      'கடவுச்சொல் காலாவதியாகிவிட்டது. தொடர்வதற்கு முன்பு உங்கள் கடவுச்சொல்லை மாற்றவும்.';

  @override
  String get labelPasswordChangeIsRequiredBeforeContinuing =>
      'தொடர்வதற்கு முன் கடவுச்சொல்லை மாற்ற வேண்டும்.';

  @override
  String
  get labelThisAppIsUsingAnOlderApiPathPleaseUpdateTheAppOrContactSupport =>
      'இந்த பயன்பாடு பழைய ஏபிஐ பாதையைப் பயன்படுத்துகிறது. தயவுசெய்து பயன்பாட்டைப் புதுப்பிக்கவும் அல்லது தொடர்பு ஆதரவைப் பெறவும்.';

  @override
  String get labelTheRequestHasInvalidOrMissingDetails =>
      'கோரிக்கையில் செல்லுபடியாகாத அல்லது காணாமல் போன விவரங்கள் உள்ளன.';

  @override
  String get labelYourSessionHasExpiredPleaseSignInAgain =>
      'உங்கள் அமர்வு காலாவதியானது. தயவுசெய்து மீண்டும் உள்நுழையவும்.';

  @override
  String get labelYouDoNotHaveAccessToThisAction =>
      'இந்த நடவடிக்கைக்கு உங்களுக்கு அணுகல் இல்லை.';

  @override
  String get labelThisSignInStepExpiredReturnToLoginAndTryAgain =>
      'இந்த உள்நுழைவு படி காலாவதியாகிவிட்டது. உள்நுழைவதற்குத் திரும்பி மீண்டும் முயற்சிக்கவும்.';

  @override
  String
  get labelThisRecordChangedAfterYouOpenedItReviewTheLatestVersionAndTryAgain =>
      'இந்தப் பதிவை நீங்கள் திறந்த பிறகு அது மாறியது. சமீபத்திய பதிப்பைப் பார்த்து மீண்டும் முயற்சிக்கவும்.';

  @override
  String
  get labelThisScreenIsCallingAnApiRouteThatIsNotAvailablePleaseUpdateTheAppOrCon =>
      'இந்தத் திரை கிடைக்காத ஒரு ஏபிஐ பாதையை அழைக்கிறது. தயவுசெய்து பயன்பாட்டைப் புதுப்பிக்கவும் அல்லது தொடர்பு ஆதரவைப் பெறவும்.';

  @override
  String get labelTheRequestedRecordOrServiceWasNotFound =>
      'கோரப்பட்ட பதிவு அல்லது சேவை கண்டுபிடிக்கப்படவில்லை.';

  @override
  String get labelTheSelectedFileOrRequestIsLargerThanAllowed =>
      'தேர்ந்தெடுக்கப்பட்ட கோப்பு அல்லது கோரிக்கை அனுமதிக்கப்பட்டதை விட பெரியது.';

  @override
  String
  get labelThisAccountIsTemporarilyLockedBecauseOfRepeatedFailedLoginAttemptsTryA =>
      'மீண்டும் மீண்டும் உள்நுழைவு முயற்சிகள் தோல்வியடைந்ததால் இந்தக் கணக்கு தற்காலிகமாக பூட்டப்பட்டுள்ளது. பின்னர் மீண்டும் முயற்சிக்கவும் அல்லது ஒரு நிர்வாகியைத் தொடர்பு கொள்ளவும்.';

  @override
  String get labelTooManyAttemptsPleaseWaitBeforeTryingAgain =>
      'நிறைய முயற்சிகள். தயவுசெய்து மீண்டும் முயற்சி செய்வதற்கு முன்பு காத்திருங்கள்.';

  @override
  String get labelTheServerCouldNotCompleteTheRequestPleaseTryAgainInAMoment =>
      'சேவையகத்தால் கோரிக்கையை முடிக்க முடியவில்லை. தயவுசெய்து ஒரு கணத்தில் மீண்டும் முயற்சிக்கவும்.';

  @override
  String get labelRequestFailed => 'கோரிக்கை தோல்வியடைந்தது';

  @override
  String
  get labelUnableToReachTheServerCheckYourInternetConnectionAndTryAgain =>
      'சேவையகத்தை அணுக முடியவில்லை. உங்கள் இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.';

  @override
  String get labelUse8CharactersWithUpperLowerNumberAndSpecialCharacter =>
      'மேல், கீழ், எண் மற்றும் சிறப்பு எழுத்துக்களைக் கொண்ட 8 + எழுத்துக்களைப் பயன்படுத்துங்கள்';

  @override
  String get labelRequired => 'தேவைப்பட்டது';

  @override
  String get labelPhone => 'தொலைபேசி';

  @override
  String get labelSomethingWentWrong => 'ஏதோ தவறு நடந்துவிட்டது';

  @override
  String get labelPleaseTryAgain => 'தயவுசெய்து மீண்டும் முயற்சிக்கவும்.';

  @override
  String get labelMon => 'திங்';

  @override
  String get labelTue => 'செவ்';

  @override
  String get labelWed => 'புத';

  @override
  String get labelThu => 'வியா';

  @override
  String get labelFri => 'வெள்';

  @override
  String get labelSat => 'சனி';

  @override
  String get labelSun => 'ஞாயி';

  @override
  String labelEnterAValidPositiveDose0MgForValue1(Object value1) {
    return '$value1 க்கு செல்லுபடியாகும் நேர்மறை அளவை ( > 0 mg ) உள்ளிடவும்.';
  }

  @override
  String get labelEnableAtLeastOneDayWithAPositiveDose =>
      'குறைந்தபட்சம் ஒரு நாளாவது ஒரு நேர்மறையான டோஸுடன் இயக்கவும்.';

  @override
  String labelEnableValue1Dosage(Object value1) {
    return '$value1 அளவை இயக்கவும்';
  }

  @override
  String get labelTaken => 'எடுத்தது';

  @override
  String get labelNotRecorded => 'பதிவில்லை';

  @override
  String get labelNotScheduled => 'திட்டமிடப்படவில்லை';

  @override
  String get labelTodayPending => 'இன்று நிலுவையில் உள்ளது';

  @override
  String get labelUpcoming => 'வரவிருக்கும்';

  @override
  String get labelScheduleUnknown => 'அட்டவணை தெரியவில்லை';

  @override
  String get labelClinicTime => 'கிளினிக் நேரம்';

  @override
  String get labelScheduledDaysToDate => 'இன்றுவரை திட்டமிடப்பட்ட நாட்கள்';

  @override
  String labelErrorOpeningFileExternallyValue1(Object value1) {
    return 'கோப்பை வெளிப்புறமாக திறப்பதில் பிழைஃ $value1';
  }

  @override
  String get labelLoadingTimedOutAfter45Seconds =>
      '45 விநாடிகளுக்குப் பிறகு ஏற்றும் நேரம் முடிந்தது.';

  @override
  String get labelLoggingOut => 'உள்நுழையுங்கள்...';

  @override
  String get labelReviewed => 'மதிப்பாய்வு செய்யப்பட்டது';

  @override
  String get labelAwaitingReview => 'மதிப்பாய்வுக்காக காத்திருக்கிறது';

  @override
  String get labelReviewStatusUnknown =>
      'அறியப்படாத நிலையை மதிப்பாய்வு செய்யுங்கள்';

  @override
  String get labelCriticalAttentionRequired => 'முக்கியமான கவனம் தேவை';

  @override
  String get labelBelowPatientTarget => 'இலக்குக்குக் கீழே';

  @override
  String get labelAbovePatientTarget => 'இலக்குக்கு மேலே';

  @override
  String get labelWithinPatientTarget => 'இலக்கு வரம்பில்';

  @override
  String get labelStatusUnavailable => 'நிலை மாறாதது';

  @override
  String get labelNotSet => 'அமைக்கப்படவில்லை';

  @override
  String get labelSelectAPatientFirstToViewTheirReports =>
      'ஒரு நோயாளியின் அறிக்கைகளைப் பார்க்க முதலில் அவரைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get labelSelectAPatientFirstToViewReports =>
      'அறிக்கைகளைப் பார்க்க முதலில் ஒரு நோயாளியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get labelEdit => 'திருத்தவும்';

  @override
  String get labelAccount => 'கணக்கு';

  @override
  String labelMarkMissedDoseForValue1AsTaken(Object value1) {
    return 'தவறவிட்ட $value1 டோஸை எடுத்ததாகக் குறிக்கவும்';
  }

  @override
  String get labelTargetInr => 'இலக்கு INR';

  @override
  String get labelAssignedDoctor => 'நியமிக்கப்பட்ட மருத்துவர்';

  @override
  String get labelFemale => 'பெண்';

  @override
  String get labelMale => 'ஆண்';

  @override
  String get labelOther => 'மற்றவை';

  @override
  String get labelDemographics => 'மக்கள்தொகை';

  @override
  String get labelCaregiverKin => 'பராமரிப்பாளர் & உறவினர்கள்';

  @override
  String get labelNextOfKinCaregiverRelation =>
      'அடுத்தது உறவினர்கள் / பராமரிப்பாளர் உறவு';

  @override
  String get labelTherapyConfiguration => 'சிகிச்சை அமைப்பு';

  @override
  String get labelEnterAWholeNumberAgeBetween1And120 =>
      '1 முதல் 120 வரையிலான முழு எண்ணிக்கையிலான வயதை உள்ளிடவும்';

  @override
  String get labelDays => 'நாட்கள்';

  @override
  String get labelSelectTherapyStartDate =>
      'சிகிச்சை தொடங்கும் தேதியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get labelCopyPassword => 'கடவுச்சொல்லை நகலெடுக்கவும்';

  @override
  String get labelTemporaryPasswordCopiedToClipboard =>
      'தற்காலிக கடவுச்சொல் கிளிப்ப்போர்டில் நகலெடுக்கப்பட்டது';

  @override
  String get labelPatientDetails => 'நோயாளி விவரங்கள்';

  @override
  String get labelName => 'பெயர்';

  @override
  String get labelEnterPatientName => 'நோயாளியின் பெயரை உள்ளிடவும்';

  @override
  String get labelOpNumber => 'OP எண்';

  @override
  String get labelEnterOpNumber => 'OP எண்ணை உள்ளிடவும்';

  @override
  String get labelAge => 'வயது';

  @override
  String get labelEnterPatientAge => 'நோயாளியின் வயதை உள்ளிடவும்';

  @override
  String get labelGender => 'பாலினம்';

  @override
  String get labelTargetInrMin => 'குறைந்தபட்ச இலக்கு INR';

  @override
  String get labelMin => 'குறைந்தபட்சம்';

  @override
  String get labelTargetInrMax => 'அதிகபட்ச இலக்கு INR';

  @override
  String get labelMax => 'அதிகபட்சம்';

  @override
  String get labelTherapy => 'சிகிச்சை';

  @override
  String get labelPrescriptionOptional => 'பரிந்துரை ( விருப்பப்படி )';

  @override
  String get labelContact => 'தொடர்பு கொள்ளுங்கள்';

  @override
  String get label10DigitIndianNumber91Automatic =>
      '10 இலக்க இந்திய எண் ( + 91 தானியங்கி )';

  @override
  String get labelKinName => 'உறவினர்களின் பெயர்';

  @override
  String get labelEnterKinName => 'கின் பெயரை உள்ளிடவும்';

  @override
  String get labelKinContact => 'உறவினர் தொடர்பு';

  @override
  String get label10DigitIndianNumber => '10 இலக்க இந்திய எண்';

  @override
  String labelRemoveMedicalHistoryValue1(Object value1) {
    return 'மருத்துவ வரலாற்றை அகற்றவும் $value1';
  }

  @override
  String get labelDiagnosis => 'நோயறிதல்';

  @override
  String get labelEnterDiagnosis => 'நோயறிதலை உள்ளிடவும்';

  @override
  String get labelDuration => 'காலம்';

  @override
  String get labelUnit => 'அலகு';

  @override
  String get labelWeeks => 'வாரங்கள்';

  @override
  String get labelMonths => 'மாதங்கள்';

  @override
  String get labelYears => 'ஆண்டுகள்';

  @override
  String get labelCriticalAlert => 'முக்கியமான எச்சரிக்கை';

  @override
  String get labelSystemAnnouncement => 'அமைப்பு அறிவிப்பு';

  @override
  String get labelYouHaveANewNotification =>
      'உங்களுக்கு ஒரு புதிய அறிவிப்பு உள்ளது.';

  @override
  String get labelShowingNeedsAttentionShowAllPatients =>
      'கவனம் தேவை என்பதைக் காட்டுங்கள். அனைத்து நோயாளிகளுக்கும் காட்டுங்கள்';

  @override
  String get labelShowingAllPatientsShowNeedsAttention =>
      'அனைத்து நோயாளிகளுக்கும் காட்டுகிறது. காட்டுவதற்கு கவனம் தேவை';

  @override
  String labelAttentionFilterActiveValue1(Object value1) {
    return 'கவனம் வடிகட்டி செயலில் உள்ளது ( $value1 )';
  }

  @override
  String labelShowingAllPatientsValue1(Object value1) {
    return 'அனைத்து நோயாளிகளையும் காட்டுகிறது ( $value1 )';
  }

  @override
  String get labelAll => 'அனைத்தும்';

  @override
  String get labelClearSearch => 'தேடலை அழிக்கவும்';

  @override
  String get labelNameOrOpNumber => 'பெயர் அல்லது OP எண்';

  @override
  String get labelDateUnavailable => 'தேதி கிடைக்கவில்லை';

  @override
  String get labelCouldNotLoadPatientsList =>
      'நோயாளிகளின் பட்டியலை ஏற்ற முடியவில்லை.';

  @override
  String labelReviewedValue1(Object value1) {
    return 'மதிப்பாய்வு செய்யப்பட்டது · $value1';
  }

  @override
  String get labelAllPendingReportsReviewed =>
      'நிலுவையில் உள்ள அனைத்து அறிக்கைகளும் மதிப்பாய்வு செய்யப்பட்டன';

  @override
  String label1OfValue1Pending(Object value1) {
    return '$value1இல் 1 நிலுவையில் உள்ளன';
  }

  @override
  String get labelNextPending => 'அடுத்தது நிலுவையில் உள்ளது';

  @override
  String get labelReportIdentifierIsMissingAndCannotBeUpdated =>
      'அறிக்கை அடையாளங்காட்டி காணவில்லை மற்றும் புதுப்பிக்க முடியாது.';

  @override
  String get labelPatient => 'நோயாளி';

  @override
  String get labelNoPatientsAvailable => 'நோயாளிகள் யாரும் இல்லை.';

  @override
  String get labelNoOtherDoctorsAreAvailableForReassignment =>
      'வேறு எந்த மருத்துவர்களும் மறுசீரமைப்புக்கு கிடைக்கவில்லை.';

  @override
  String get labelUnknown => 'அறியாதது';

  @override
  String get labelNotSpecified => 'குறிப்பிடப்படவில்லை';

  @override
  String get labelNoneReported => 'எதுவும் தெரிவிக்கப்படவில்லை';

  @override
  String get labelStable => 'நிலையானது';

  @override
  String get labelShowPassword => 'கடவுச்சொல்லை காட்டு';

  @override
  String get labelHidePassword => 'கடவுச்சொல்லை மறைக்கவும்';

  @override
  String get labelThisCodeHasExpiredReturnToLoginAndTryAgain =>
      'இந்த குறியீடு காலாவதியாகிவிட்டது. உள்நுழைவதற்குத் திரும்பி மீண்டும் முயற்சிக்கவும்.';

  @override
  String get labelNoVerificationAttemptsRemaining =>
      'சரிபார்ப்பு முயற்சிகள் எதுவும் எஞ்சவில்லை.';

  @override
  String get labelThisVerificationStepExpiredReturnToLoginAndTryAgain =>
      'இந்த சரிபார்ப்பு படி காலாவதியாகிவிட்டது. உள்நுழைவதற்குத் திரும்பி மீண்டும் முயற்சிக்கவும்.';

  @override
  String get labelResendLimitReached => 'அனுப்பும் வரம்பை எட்டியது.';

  @override
  String get labelPleaseWaitBeforeRequestingAnotherCode =>
      'மற்றொரு குறியீட்டைக் கோருவதற்கு முன்பு தயவுசெய்து காத்திருங்கள்.';

  @override
  String get labelThisEnrollmentStepExpiredReturnToLoginAndTryAgain =>
      'இந்த பதிவு படி காலாவதியாகிவிட்டது. உள்நுழைவதற்குத் திரும்பி மீண்டும் முயற்சிக்கவும்.';

  @override
  String labelResendAvailableInValue1S(Object value1) {
    return '$value1 களில் அனுப்பலாம்';
  }

  @override
  String labelResendsUsedValue1OfValue2(Object value1, Object value2) {
    return 'பயன்படுத்தப்படும் அனுப்புதல்கள்ஃ $value2 இல் $value1';
  }

  @override
  String get labelSending => 'அனுப்புதல்';

  @override
  String get labelResendLimitReachedAlt => 'அனுப்பும் வரம்பை எட்டியது';

  @override
  String labelResendInValue1S(Object value1) {
    return '$value1 களில் மீண்டும் அனுப்புங்கள்';
  }

  @override
  String get labelResendOtp => 'OTP ஐ மீண்டும் அனுப்பவும்';

  @override
  String get labelAuthenticatorAppSetupQrCode =>
      'அங்கீகார பயன்பாட்டு அமைப்பு QR குறியீடு';

  @override
  String get labelLoadMore => 'மேலும் ஏற்றவும்';

  @override
  String get labelNoUnreadNotifications =>
      'படிக்கப்படாத அறிவிப்புகள் எதுவும் இல்லை';

  @override
  String get labelAllCaughtUp => 'அனைவரும் பிடிபட்டனர்';

  @override
  String get labelYouWillSeeNewPatientAlertsAndInrReportUpdatesHere =>
      'புதிய நோயாளி எச்சரிக்கைகள் மற்றும் INR அறிக்கை புதுப்பிப்புகளை நீங்கள் இங்கே காண்பீர்கள்.';

  @override
  String get labelYouWillSeeNewUpdatesFromYourCareTeamHere =>
      'உங்கள் பராமரிப்புக் குழுவிலிருந்து புதிய புதுப்பிப்புகளை நீங்கள் இங்கே காண்பீர்கள்.';

  @override
  String get labelPrevious => 'இதற்கு முன்பு';

  @override
  String get labelNext => 'அடுத்து';

  @override
  String get labelFinish => 'முடித்து விடுங்கள்';

  @override
  String get labelYouHaveANewSystemNotification =>
      'உங்களிடம் ஒரு புதிய கணினி அறிவிப்பு உள்ளது.';

  @override
  String get labelHeavyMenstrualBleeding => 'அதிக மாதவிடாய் இரத்தப்போக்கு';

  @override
  String get labelBlackOrBloodyStool =>
      'கருப்பு நிற மலம் அல்லது மலத்தில் இரத்தம்';

  @override
  String get labelSevereHeadache => 'கடுமையான தலைவலி';

  @override
  String get labelSevereStomachPain => 'கடுமையான வயிற்றுவலி';

  @override
  String get labelJointPainDiscomfortOrSwelling =>
      'மூட்டுகளில் வலி, அசௌகரியம் அல்லது வீக்கம்';

  @override
  String get labelVomitingOfBlood => 'இரத்த வாந்தி';

  @override
  String get labelCoughingUpBlood => 'இருமும்போது இரத்தம் வருதல்';

  @override
  String get labelBruisingWithoutInjury => 'அடிபடாமல் தோலில் நீலத் தழும்புகள்';

  @override
  String get labelDizzinessOrWeakness => 'தலைச்சுற்றல் அல்லது பலவீனம்';

  @override
  String get labelVisionChanges => 'பார்வையில் மாற்றங்கள்';

  @override
  String get labelSideEffects => 'பக்க விளைவுகள்';

  @override
  String get labelIllness => 'நோய்';

  @override
  String get labelLifestyle => 'வாழ்க்கை முறை';

  @override
  String get labelOtherMeds => 'பிற மருந்துகள்';

  @override
  String get labelReportAnyIllnessOrHealthCondition =>
      'ஏதேனும் நோய் அல்லது உடல்நிலை இருந்தால் புகாரளிக்கவும்';

  @override
  String get labelDescribeYourIllnessSymptomsAndWhenTheyStarted =>
      'உங்கள் நோய், அறிகுறிகள் மற்றும் அவை எப்போது தொடங்கின என்பதை விவரிக்கவும்.';

  @override
  String get labelReportLifestyleChanges =>
      'வாழ்க்கை முறை மாற்றங்களைப் புகாரளிக்கவும்';

  @override
  String
  get labelDescribeAnyChangesInDietExerciseSleepPatternsStressLevelsEtc =>
      'உணவு முறை, உடற்பயிற்சி, தூக்க முறைகள், மன அழுத்த நிலைகள் போன்றவற்றில் ஏதேனும் மாற்றங்களை விவரிக்கவும்.';

  @override
  String get labelReportOtherMedications => 'பிற மருந்துகளைப் புகாரளிக்கவும்';

  @override
  String
  get labelListAnyNewMedicationsSupplementsOrOverTheCounterDrugsYouAreTaking =>
      'நீங்கள் எடுக்கும் ஏதேனும் புதிய மருந்துகள், கூடுதல் மருந்துகள் அல்லது நேரடி மருந்துகளை பட்டியலிடுங்கள்.';

  @override
  String get labelAssignedDoctorAlt => 'நியமிக்கப்பட்ட மருத்துவர்';

  @override
  String get labelUnassigned => 'ஒதுக்கப்படாத';

  @override
  String get labelPrimaryCaregiver => 'முதன்மை பராமரிப்பாளர்';

  @override
  String get labelAssignedTherapy => 'ஒதுக்கப்பட்ட சிகிச்சை';

  @override
  String get labelNoneReportedAlt => 'எதுவும் தெரிவிக்கப்படவில்லை';

  @override
  String get labelPatientPhone => 'நோயாளியின் தொலைபேசி';

  @override
  String get labelEmergencyKin => 'அவசரகால உறவினர்கள்';

  @override
  String get labelNoInrRecorded => 'பதிவு செய்யப்பட்ட எண் INR';

  @override
  String get labelInrTargetNotAvailable => 'INR இலக்கு கிடைக்கவில்லை';

  @override
  String get labelLatestInrBelowTarget => 'சமீபத்திய INR: இலக்கை விட கீழே';

  @override
  String get labelLatestInrAboveTarget => 'சமீபத்திய INR: இலக்கை விட அதிகமாக';

  @override
  String get labelLatestInrWithinTarget => 'சமீபத்திய INR: இலக்கு வரம்பில்';

  @override
  String get labelMarkAllRead => 'அனைத்து வாசிப்புகளையும் குறிக்கவும்';

  @override
  String get labelViewAll => 'அனைத்தையும் பார்க்கவும்';

  @override
  String get labelNoDoseIsScheduledForToday =>
      'இன்று எந்த டோஸும் திட்டமிடப்படவில்லை.';

  @override
  String get labelRecordingDose => 'பதிவு செய்யப்பட்ட டோஸ்...';

  @override
  String get labelImagePreviewUnavailable => 'பட முன்னோட்டம் கிடைக்கவில்லை';

  @override
  String get labelFileIsTooLargeMaximumAllowedSizeIs10Mb =>
      'கோப்பு மிகப் பெரியது. அதிகபட்சமாக அனுமதிக்கப்பட்ட அளவு 10 MB ஆகும்.';

  @override
  String labelCouldNotSelectFileValue1(Object value1) {
    return 'கோப்பைத் தேர்ந்தெடுக்க முடியவில்லைஃ $value1';
  }

  @override
  String
  get labelUnableToReadTheSelectedFilePleaseChooseAnotherFileOrRemoveTheAttachmen =>
      'தேர்ந்தெடுக்கப்பட்ட கோப்பைப் படிக்க முடியவில்லை. தயவுசெய்து மற்றொரு கோப்பைத் தேர்ந்தெடுக்கவும் அல்லது இணைப்பை அகற்றவும்.';

  @override
  String get labelCouldNotConfirmSubmissionCheckPreviousReportsBeforeRetrying =>
      'சமர்ப்பிப்பை உறுதிப்படுத்த முடியவில்லை. மீண்டும் முயற்சிக்கும் முன் முந்தைய அறிக்கைகளை சரிபார்க்கவும்.';

  @override
  String get labelSubmittingReport => 'அறிக்கையை சமர்ப்பித்தல்';

  @override
  String get labelPreparingUpload => 'பதிவேற்றம் செய்யத் தயாராகி வருகிறது';

  @override
  String get labelSavingReport => 'அறிக்கையை சேமிப்பது';

  @override
  String labelUploadingValue1(Object value1) {
    return '$value1 சதவீதம் பதிவேற்றம் செய்யப்படுகிறது';
  }

  @override
  String get labelRetrySubmission => 'சமர்ப்பிப்பை மீண்டும் முயற்சிக்கவும்';

  @override
  String get labelEnterInrValue => 'INR மதிப்பை உள்ளிடவும்';

  @override
  String labelSelectedFileValue1TapToChange(Object value1) {
    return 'தேர்ந்தெடுக்கப்பட்ட கோப்பு $value1. மாற்றத் தட்டவும்.';
  }

  @override
  String labelPreviewValue1Kb(Object value1) {
    return 'முன்னோட்டம் · $value1 KB';
  }

  @override
  String get labelRemoveFile => 'கோப்பை அகற்று';

  @override
  String get labelUploadSentSavingReport =>
      'அனுப்பப்பட்ட · சேமிப்பு அறிக்கையை பதிவேற்றவும்';

  @override
  String get labelUploadingAttachment => 'இணைப்பைப் பதிவேற்றுகிறது';

  @override
  String get labelHideDetails => 'விவரங்களை மறைக்கவும்';

  @override
  String get labelNotesAndAttachment => 'குறிப்புகள் மற்றும் இணைப்புகள்';

  @override
  String get labelDoctorNotes => 'டாக்டர் குறிப்புகள்';

  @override
  String get labelAttachment => 'இணைப்பு';

  @override
  String get labelPatientsPayloadIsMalformed =>
      'நோயாளிகளின் பேலோட் தவறாக உள்ளது';

  @override
  String get labelPatientDetailPayloadIsIncomplete =>
      'நோயாளியின் விவரங்கள் முழுமையடையவில்லை';

  @override
  String get labelPatientReportsPayloadIsMalformed =>
      'நோயாளி அறிக்கைகள் பேலோட் தவறாக உள்ளது';

  @override
  String get labelDoctorsListPayloadIsMalformed =>
      'மருத்துவர்களின் பட்டியலின் பேலோட் தவறாக உள்ளது';

  @override
  String get labelNotificationsPayloadIsMalformed =>
      'அறிவிப்புகளின் பேலோட் தவறாக உள்ளது';

  @override
  String get labelNotificationsListPayloadIsMalformed =>
      'அறிவிப்புகளின் பட்டியல் பேலோட் தவறாக உள்ளது';

  @override
  String get labelNotification => 'அறிவிப்பு';

  @override
  String get labelGeneral => 'ஜெனரல்';

  @override
  String get labelOutsidePatientTarget => 'இலக்கு வரம்புக்கு வெளியே';

  @override
  String get labelWithinPatientTargetAlt => 'இலக்கு வரம்பில்';

  @override
  String get labelTargetComparisonUnavailable => 'இலக்கு ஒப்பீடு கிடைக்கவில்லை';

  @override
  String get labelReportsAwaitingReview =>
      'அறிக்கைகள் மதிப்பாய்வுக்காக காத்திருக்கின்றன';

  @override
  String get labelReviewOverdue => 'தாமதமானதை மறுபரிசீலனை செய்யுங்கள்';

  @override
  String get labelReviewDueToday => 'இன்று மதிப்பாய்வு செய்ய வேண்டும்';

  @override
  String get labelInrMonitoringGap => 'INR கண்காணிப்பு இடைவெளி';

  @override
  String get labelDoseRecordingGaps => 'டோஸ் பதிவு இடைவெளிகள்';

  @override
  String get labelViewAttachment => 'இணைப்பைக் காண்க';

  @override
  String get labelReportAlreadyReviewed =>
      'ஏற்கனவே மதிப்பாய்வு செய்யப்பட்ட அறிக்கை';

  @override
  String get labelThisReportHasAlreadyBeenRecordedAsReviewed =>
      'இந்த அறிக்கை ஏற்கனவே மதிப்பாய்வு செய்யப்பட்டபடி பதிவு செய்யப்பட்டுள்ளது.';

  @override
  String get labelMalformedOtpChallengeResponse => 'தவறான OTP சவால் பதில்';

  @override
  String get labelMalformedAuthenticatorChallengeResponse =>
      'முறைகேடான அங்கீகார சவால் பதில்';

  @override
  String get labelMalformedAuthenticatorEnrollmentChallengeResponse =>
      'முறைகேடான அங்கீகாரம் சேர்க்கை சவால் பதில்';

  @override
  String get labelMalformedAuthenticatorEnrollmentSetupResponse =>
      'முறைகேடான அங்கீகாரம் சேர்க்கை அமைப்பு பதில்';

  @override
  String get labelMalformedOtpResendResponse => 'தவறான OTP மறுதொடக்கம்';

  @override
  String get labelMalformedAuthMeResponse => 'தவறான / ஆசிரியர் / மீ பதில்';

  @override
  String get labelMalformedLoginResponse => 'தவறான உள்நுழைவு பதில்';

  @override
  String get labelYourRegisteredPhone => 'உங்கள் பதிவு செய்யப்பட்ட தொலைபேசி';

  @override
  String get labelPatientSessionChanged => 'நோயாளி அமர்வு மாற்றப்பட்டது';

  @override
  String get labelProfileDataIsIncomplete => 'சுயவிவரத் தரவு முழுமையடையவில்லை';

  @override
  String
  get labelSelectedFileCouldNotBeReadPleaseChooseAnotherFileOrRemoveTheAttachment =>
      'தேர்ந்தெடுக்கப்பட்ட கோப்பைப் படிக்க முடியவில்லை. தயவுசெய்து மற்றொரு கோப்பைத் தேர்ந்தெடுக்கவும் அல்லது இணைப்பை அகற்றவும்.';

  @override
  String get labelCritical => 'விமர்சன ரீதியாக';

  @override
  String get labelAsPerSchedule => 'கால அட்டவணையின்படி';

  @override
  String get labelFollowDoctorInstructions =>
      'மருத்துவரின் அறிவுரைகளைப் பின்பற்றுங்கள்';

  @override
  String get labelDoctorUpdate => 'டாக்டர் புதுப்பிப்பு';

  @override
  String get labelNormal => 'இயல்பான';

  @override
  String get labelLow => 'குறைந்த அளவில்';

  @override
  String get labelHigh => 'உயர்ந்தது';

  @override
  String get labelRecorded => 'பதிவு செய்யப்பட்டது';

  @override
  String get labelBelowTarget => 'இலக்குக்குக் கீழே';

  @override
  String get labelAboveTarget => 'இலக்குக்கு மேலே';

  @override
  String get labelInTarget => 'இலக்கு வரம்பில்';

  @override
  String labelTherapeuticTargetValue1Value2(Object value1, Object value2) {
    return 'சிகிச்சை இலக்குஃ $value1  $value2';
  }

  @override
  String labelUploadedValue1(Object value1) {
    return 'பதிவேற்றப்பட்டது $value1';
  }

  @override
  String get labelClinicalNotes => 'மருத்துவ குறிப்புகள்';

  @override
  String get labelNoDoctorNotesForThisTest =>
      'இந்த சோதனைக்கு மருத்துவர் குறிப்புகள் எதுவும் இல்லை.';

  @override
  String get labelPreviousTest => 'முந்தைய சோதனை';

  @override
  String get labelNextTest => 'அடுத்த சோதனை';

  @override
  String get labelTestDetails => 'சோதனை விவரங்கள்';

  @override
  String get labelLanguage => 'மொழி';

  @override
  String get labelCouldNotSaveLanguagePleaseTryAgain =>
      'மொழியை சேமிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get labelInvalidLoginIdOrPassword =>
      'செல்லாத உள்நுழைவு ID அல்லது கடவுச்சொல்.';

  @override
  String get labelInvalidVerificationCode => 'செல்லாத சரிபார்ப்பு குறியீடு.';

  @override
  String get labelMonday => 'திங்கள்';

  @override
  String get labelTuesday => 'செவ்வாய்க்கிழமை';

  @override
  String get labelWednesday => 'புதன்கிழமை';

  @override
  String get labelThursday => 'வியாழன்';

  @override
  String get labelFriday => 'வெள்ளிக்கிழமை';

  @override
  String get labelSaturday => 'சனிக்கிழமை';

  @override
  String get labelSunday => 'ஞாயிறு';

  @override
  String get labelNewInrReportAvailable => 'புதிய INR அறிக்கைகள் கிடைக்கின்றன';

  @override
  String labelNoReportsFoundForValue1(Object value1) {
    return '$value1 பேருக்கு எந்த அறிக்கையும் கிடைக்கவில்லை';
  }

  @override
  String get labelFailedToLoadNotifications => 'அறிவிப்புகளை ஏற்ற முடியவில்லை';

  @override
  String get labelCouldNotMarkNotificationAsRead =>
      'அறிவிப்பை படிக்கப்பட்டதாக குறிக்க முடியவில்லை';

  @override
  String get labelCouldNotMarkAllNotificationsAsRead =>
      'அனைத்து அறிவிப்புகளையும் படிக்கப்பட்டதாக குறிக்க முடியவில்லை';

  @override
  String get labelWeek => 'வாரம்';

  @override
  String get labelYes => 'ஆம்';

  @override
  String get labelNo => 'இல்லை';

  @override
  String get labelSave => 'சேமி';

  @override
  String get labelCancel => 'ரத்து செய்';

  @override
  String get labelPatientName => 'நோயாளியின் பெயர்';

  @override
  String get labelDoctor => 'டாக்டர்';

  @override
  String get labelInrReportUploaded => 'INR அறிக்கை பதிவேற்றப்பட்டது';

  @override
  String get labelAPatientHasSubmittedANewInrReport =>
      'ஒரு நோயாளி புதிய INR அறிக்கையை சமர்ப்பித்துள்ளார்.';

  @override
  String get labelSaveChanges => 'மாற்றங்களைச் சேமிக்கவும்';

  @override
  String get labelChangePassword => 'கடவுச்சொல்லை மாற்றவும்';

  @override
  String get labelLogOut => 'வெளியேறு';

  @override
  String get labelHome => 'முகப்பு';

  @override
  String get labelProfile => 'சுயவிவரம்';

  @override
  String get labelReports => 'அறிக்கைகள்';

  @override
  String get labelPatients => 'நோயாளிகள்';

  @override
  String get labelSearch => 'தேடல்';

  @override
  String get labelSubmit => 'சமர்ப்பிக்கவும்';

  @override
  String get labelUpdate => 'புதுப்பிப்பு';

  @override
  String get labelBack => 'பின்னோக்கி';

  @override
  String get labelClose => 'மூடு';

  @override
  String get labelDetails => 'விவரங்கள்';

  @override
  String get labelOpen => 'திறக்கவும்';

  @override
  String get labelSettings => 'அமைப்புகள்';

  @override
  String get labelEditProfile => 'சுயவிவரத்தைத் திருத்து';

  @override
  String get labelPassword => 'கடவுச்சொல்';

  @override
  String get labelLogin => 'உள்நுழை';

  @override
  String get labelSignIn => 'உள்நுழை';

  @override
  String get labelNotifications => 'அறிவிப்புகள்';

  @override
  String get labelToday => 'இன்று';

  @override
  String get labelYesterday => 'நேற்று';

  @override
  String get labelLogout => 'வெளியேறு';

  @override
  String get labelSignOut => 'வெளியேறு';

  @override
  String get labelLoginAlt => 'உள்நுழை';

  @override
  String get labelDosage => 'மருந்தளவு';

  @override
  String get labelDoseMg => 'மருந்தளவு (mg)';

  @override
  String get labelZoomOut => 'சிறிதாக்கு';

  @override
  String get labelZoomIn => 'பெரிதாக்கு';

  @override
  String get labelMarkDoseAsTaken => 'மருந்து எடுத்ததாகப் பதிவு செய்';

  @override
  String labelTakeYourDrugnameDoseDoseMgToday(Object dose, Object drugName) {
    return 'இன்று $drugName $dose mg எடுத்துக்கொள்ளுங்கள்.';
  }

  @override
  String get labelTodaySDose => 'இன்றைய மருந்தளவு';

  @override
  String get labelTodaySDoseIsRecordedAsTaken =>
      'இன்றைய மருந்தை எடுத்ததாகப் பதிவு செய்துள்ளீர்கள்.';

  @override
  String get labelRecordTodaySScheduledDoseAfterTakingIt =>
      'இன்றைய மருந்தை எடுத்த பிறகு பதிவு செய்யுங்கள்.';

  @override
  String get labelTodaySScheduleIsUnavailableRefreshOrContactYourDoctor =>
      'இன்றைய அட்டவணை கிடைக்கவில்லை. புதுப்பிக்கவும் அல்லது மருத்துவரைத் தொடர்புகொள்ளவும்.';

  @override
  String get labelMarkTodaySDoseAsTaken =>
      'இன்றைய மருந்து எடுத்ததாகப் பதிவு செய்';

  @override
  String get labelSwitchToAllToReviewOlderUpdates =>
      'பழைய அறிவிப்புகளுக்கு ‘அனைத்தும்’ என்பதைத் தேர்ந்தெடுக்கவும்.';

  @override
  String labelValue1MAgo(Object value1) {
    return '$value1 நிமிடம் முன்';
  }

  @override
  String labelValue1HAgo(Object value1) {
    return '$value1 மணி முன்';
  }

  @override
  String labelValue1DAgo(Object value1) {
    return '$value1 நாள் முன்';
  }

  @override
  String get labelNextReview => 'அடுத்த பரிசோதனை';

  @override
  String minuteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count நிமிடங்கள்',
      one: '1 நிமிடம்',
    );
    return '$_temp0';
  }

  @override
  String secondCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count விநாடிகள்',
      one: '1 விநாடி',
    );
    return '$_temp0';
  }

  @override
  String get pushDoctorNoteAdded => 'மருத்துவர் குறிப்பு சேர்க்கப்பட்டது';

  @override
  String get pushYourDoctorAddedNotesToYourInrReport =>
      'உங்கள் மருத்துவர் உங்கள் INR அறிக்கையில் குறிப்புகளைச் சேர்த்துள்ளார்.';

  @override
  String get uiNotificationReportreviewedTitle =>
      'அறிக்கை மதிப்பாய்வு செய்யப்பட்டது';

  @override
  String get uiNotificationReportreviewedMessage =>
      'உங்கள் மருத்துவர் உங்கள் INR அறிக்கையை மதிப்பாய்வு செய்துள்ளார்.';

  @override
  String get uxOnePending => '1 நிலுவையில் உள்ளது';

  @override
  String uxCountPending(String value1) {
    return '$value1 நிலுவையில் உள்ளன';
  }

  @override
  String get uxAttachReportOptional =>
      'அறிக்கையை இணைக்கவும் (விருப்பத்திற்குரியது)';

  @override
  String get uxAwaitingDoctorReview =>
      'மருத்துவர் மதிப்பாய்வுக்காகக் காத்திருக்கிறது';

  @override
  String get uxChangeDate => 'தேதியை மாற்றவும்';

  @override
  String get uxChooseDayOnCalendarToSave =>
      'சேமிக்க நாள்காட்டியில் ஒரு நாளைத் தேர்ந்தெடுக்கவும்.';

  @override
  String uxCurrentReviewDateValue(String value1) {
    return 'தற்போதைய மதிப்பாய்வு தேதி: $value1';
  }

  @override
  String get uxDosageHistory => 'மருந்தளவு வரலாறு';

  @override
  String get uxDosesNotRecorded => 'பதிவு செய்யப்படாத மருந்தளவுகள்';

  @override
  String get uxMarkRead => 'படித்ததாகக் குறிக்கவும்';

  @override
  String get uxNoPatientsMatchYourSearch =>
      'உங்கள் தேடலுக்குப் பொருந்தும் நோயாளிகள் இல்லை.';

  @override
  String get uxNoUnrecordedDosesLast7Days =>
      'கடந்த 7 நாட்களில் பதிவு செய்யப்படாத மருந்தளவுகள் இல்லை';

  @override
  String get uxNotesSavedReportStillAwaitsReview =>
      'குறிப்புகள் சேமிக்கப்பட்டன. அறிக்கை இன்னும் மதிப்பாய்வுக்காகக் காத்திருக்கிறது.';

  @override
  String get uxOpenInrForm => 'INR படிவத்தைத் திறக்கவும்';

  @override
  String get uxOpenPatientChart => 'நோயாளி விவரத்தைத் திறக்கவும்';

  @override
  String get uxOpenPatientQueue => 'நோயாளி வரிசையைத் திறக்கவும்';

  @override
  String get uxOpenTodaysDose => 'இன்றைய மருந்தளவைத் திறக்கவும்';

  @override
  String get uxOpenUpdate => 'புதுப்பிப்பைத் திறக்கவும்';

  @override
  String get uxRecordedToday => 'இன்று பதிவு செய்யப்பட்டது';

  @override
  String get uxReportNotesUpdated => 'அறிக்கை குறிப்புகள் புதுப்பிக்கப்பட்டன';

  @override
  String uxReviewReportsCount(String value1) {
    return 'அறிக்கைகளை மதிப்பாய்வு செய் ($value1)';
  }

  @override
  String uxReviewDateShort(String value1) {
    return 'மதிப்பாய்வு $value1';
  }

  @override
  String get uxSaveAndMarkReviewed =>
      'சேமித்து மதிப்பாய்வு செய்ததாகக் குறிக்கவும்';

  @override
  String get uxSaveDate => 'தேதியைச் சேமிக்கவும்';

  @override
  String get uxSaveNotes => 'குறிப்புகளைச் சேமிக்கவும்';

  @override
  String get uxSaveNotesOnly => 'குறிப்புகளை மட்டும் சேமிக்கவும்';

  @override
  String get uxSavingNotesOnlyKeepsPending =>
      'குறிப்புகளை மட்டும் சேமித்தால் இந்த அறிக்கை நிலுவையிலேயே இருக்கும். மதிப்பாய்வை முடிக்க சேமித்து மதிப்பாய்வு செய்ததாகக் குறிக்கவும் என்பதைப் பயன்படுத்தவும்.';

  @override
  String get uxSearchingAllAssignedPatients =>
      'ஒதுக்கப்பட்ட அனைத்து நோயாளிகளிலும் தேடப்படுகிறது';

  @override
  String uxSelectedDateValue(String value1) {
    return 'தேர்ந்தெடுக்கப்பட்ட தேதி: $value1';
  }

  @override
  String get uxUnrecordedDosesLast7DaysSubtitle =>
      'கடந்த 7 நாட்களில் பதிவு செய்யப்படாத மருந்தளவுகள்.\nஎடுத்துக்கொண்டதாகப் பதிவு செய்ய ஒரு தேதியைத் தட்டவும்.';

  @override
  String get uxViewCarePlan => 'பராமரிப்புத் திட்டத்தைப் பார்க்கவும்';

  @override
  String get uxViewCareTeam => 'பராமரிப்புக் குழுவைப் பார்க்கவும்';

  @override
  String get uxViewInstructions => 'அறிவுறுத்தல்களைப் பார்க்கவும்';

  @override
  String get uxViewPrescription => 'மருந்துச்சீட்டைப் பார்க்கவும்';

  @override
  String get uxViewReportFeedback => 'அறிக்கை கருத்தைப் பார்க்கவும்';

  @override
  String get uxViewReviewDate => 'மதிப்பாய்வு தேதியைப் பார்க்கவும்';

  @override
  String uxCountNotRecorded(String value1) {
    return '$value1 பதிவு செய்யப்படவில்லை';
  }
}
