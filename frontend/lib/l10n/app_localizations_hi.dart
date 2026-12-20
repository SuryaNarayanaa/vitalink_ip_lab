// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get pushNewInrReport => 'नई INR रिपोर्ट';

  @override
  String get pushAPatientUploadedTheirInrReport =>
      'एक मरीज ने अपनी INR रिपोर्ट अपलोड की ।';

  @override
  String get pushReviewDateScheduled => 'समीक्षा तिथि निर्धारित';

  @override
  String get pushYourReviewDateHasBeenSet =>
      'आपकी समीक्षा की तिथि निर्धारित कर दी गई है ।';

  @override
  String get pushDosagePlanUpdated => 'खुराक योजना अद्यतन की गई';

  @override
  String get pushYourDoctorUpdatedYourDosageSchedule =>
      'आपके डॉक्टर ने आपके खुराक कार्यक्रम को अद्यतन किया ।';

  @override
  String get pushReportReviewed => 'रिपोर्ट की समीक्षा की गई';

  @override
  String get pushYourDoctorReviewedYourInrReport =>
      'आपके डॉक्टर ने आपकी INR रिपोर्ट की समीक्षा की ।';

  @override
  String get pushCareInstructionsUpdated => 'देखभाल के निर्देश अद्यतन किए गए';

  @override
  String get pushYourDoctorUpdatedYourCareInstructions =>
      'आपके डॉक्टर ने आपकी देखभाल के निर्देशों को अद्यतन किया ।';

  @override
  String get pushCareTeamUpdated => 'देखभाल दल अद्यतन किया गया';

  @override
  String get pushYourAssignedDoctorHasBeenUpdated =>
      'आपके नियुक्त डॉक्टर को अद्यतन कर दिया गया है ।';

  @override
  String get pushCarePlanUpdate => 'देखभाल योजना अद्यतन';

  @override
  String get pushYourDoctorSharedANewCareUpdate =>
      'आपके डॉक्टर ने एक नई देखभाल जानकारी साझा की ।';

  @override
  String get pushPatientAssigned => 'रोगी को नियुक्त किया गया';

  @override
  String get pushAPatientHasBeenAssignedToYourRoster =>
      'आपके रोस्टर में एक मरीज को नियुक्त किया गया है ।';

  @override
  String get pushDosageReminder => 'खुराक अनुस्मारक';

  @override
  String get pushTimeToTakeAndLogYourScheduledDose =>
      'अपनी निर्धारित खुराक लेने और दर्ज करने का समय आ गया है ।';

  @override
  String get pushInrTestReminder => 'INR परीक्षण अनुस्मारक';

  @override
  String get pushYourNextInrTestIsDueOpenVitalinkToSubmitAReport =>
      'आपका अगला INR परीक्षण होना है । रिपोर्ट जमा करने के लिए VitaLink खोलें ।';

  @override
  String get pushUpcomingReview => 'आगामी जाँच';

  @override
  String get pushYouHaveAnUpcomingClinicReviewScheduled =>
      'आपके पास एक आगामी क्लिनिक समीक्षा निर्धारित है ।';

  @override
  String get pushPatientAdherenceAlert => 'रोगी पालन चेतावनी';

  @override
  String get pushAPatientOnYourRosterHasMissedScheduledDoses =>
      'आपकी सूची में एक रोगी निर्धारित खुराक से चूक गया है ।';

  @override
  String get pushMissedDoseAlert => 'छूटी हुई खुराक की चेतावनी';

  @override
  String get pushYouHaveMissedScheduledDosesOpenVitalinkToCheckYourPlan =>
      'आप निर्धारित खुराक से चूक गए हैं । अपनी योजना की जाँच करने के लिए VitaLink खोलें ।';

  @override
  String get pushVitalinkAnnouncement => 'VitaLink घोषणा';

  @override
  String get pushANewSystemAnnouncementIsAvailable =>
      'एक नई प्रणाली की घोषणा उपलब्ध है ।';

  @override
  String get uiChangesAreOutOfDate => 'बदलाव पुराने हो गए हैं';

  @override
  String get uiRefreshResponseDidNotContainValidTokens =>
      'ताज़ा प्रतिक्रिया में वैध टोकन नहीं थे';

  @override
  String uiAccessTokenRefreshFailedValue1(Object value1) {
    return 'अभिगम - मौखिक ताज़ा विफलः $value1';
  }

  @override
  String get uiRequestTimedOut => 'अनुरोध का समय समाप्त';

  @override
  String get uiCannotReachVitalink => 'VitaLink तक नहीं पहुँच सकता';

  @override
  String get uiApiRouteNotFound => 'एपीआई मार्ग नहीं मिला';

  @override
  String get uiCancel => 'रद्द करें';

  @override
  String get uiDepartment => 'विभाग';

  @override
  String get uiContactNumber => 'संपर्क संख्या';

  @override
  String get ui91IsAddedAutomatically => '+ 91 स्वतः जोड़ा जाता है';

  @override
  String get uiContact => 'संपर्क करें';

  @override
  String get uiUpdate => 'अद्यतन करें';

  @override
  String get uiAge => 'उम्र';

  @override
  String get uiGender => 'लिंग';

  @override
  String get uiPhoneNumber => 'फोन नंबर';

  @override
  String get uiPhone => 'फ़ोन';

  @override
  String get uiReassign => 'फिर से नियुक्त करें';

  @override
  String get uiLogout => 'साइन आउट करें';

  @override
  String uiStatusValue1(Object value1) {
    return 'स्थिति $value1';
  }

  @override
  String uiSupportedUntilValue1(Object value1) {
    return '$value1 तक समर्थित';
  }

  @override
  String get uiNotifications => 'अधिसूचनाएँ';

  @override
  String get uiEdit => 'संपादित करें';

  @override
  String get uiSaveChanges => 'परिवर्तनों को सहेजें';

  @override
  String get uiReportFile => 'रिपोर्ट फ़ाइल';

  @override
  String get uiClose => 'बंद करें';

  @override
  String get uiZoomOut => 'छोटा करें';

  @override
  String get uiZoomIn => 'बड़ा करें';

  @override
  String get uiOpenExternally => 'बाहर से खोलें';

  @override
  String get uiThisReportLinkIsInvalidOrExpired =>
      'यह रिपोर्ट लिंक अमान्य या समाप्त हो गया है ।';

  @override
  String get uiCouldNotLoadThisPdfInTheAppTheLinkMay =>
      'इस PDF को ऐप में लोड नहीं किया जा सका । हो सकता है कि लिंक की अवधि समाप्त हो गई हो, या फ़ाइल अनुपलब्ध हो ।';

  @override
  String get uiCouldNotLoadThisImageInTheAppTheLinkMa =>
      'इस छवि को ऐप में लोड नहीं किया जा सका । हो सकता है कि लिंक की अवधि समाप्त हो गई हो, या फ़ाइल उपलब्ध न हो ।';

  @override
  String get uiFailedToLoadImage => 'छवि लोड करने में विफल ।';

  @override
  String get uiRetry => 'फिर कोशिश करें';

  @override
  String get uiAreYouSureYouWantToLogout =>
      'क्या आप निश्चित रूप से लॉग आउट करना चाहते हैं?';

  @override
  String get uiViewPdf => 'दृश्य PDF';

  @override
  String get uiReviewReport => 'रिपोर्ट की समीक्षा करें';

  @override
  String get uiHome => 'होम';

  @override
  String get uiAdd => 'जोड़ें';

  @override
  String get uiReports => 'रिपोर्ट';

  @override
  String get uiProfile => 'प्रोफ़ाइल';

  @override
  String get uiPatients => 'मरीज';

  @override
  String get uiProfileInformation => 'प्रोफ़ाइल जानकारी';

  @override
  String get uiName => 'नाम';

  @override
  String get uiEditProfile => 'प्रोफ़ाइल संपादित करें';

  @override
  String get uiNameIsRequired => 'नाम की आवश्यकता है';

  @override
  String get uiViewDetails => 'विवरण देखें';

  @override
  String get uiView => 'देखें';

  @override
  String get uiUpdateInr => 'INR अपडेट करें';

  @override
  String get uiDosage => 'खुराक';

  @override
  String get uiNotes => 'टिप्पणियाँ';

  @override
  String get uiTherapyDrug => 'चिकित्सा दवा';

  @override
  String get uiPersonalDetails => 'व्यक्तिगत विवरण';

  @override
  String get uiCaregiver => 'देखभाल करने वाला';

  @override
  String get uiKinName => 'रिश्तेदारों का नाम';

  @override
  String get uiKinPhone => 'किन फोन';

  @override
  String get uiTherapyDetails => 'उपचार विवरण';

  @override
  String get uiStartDate => 'प्रारंभ तिथि';

  @override
  String get uiNextReview => 'अगली जाँच';

  @override
  String get uiUpdateProfile => 'प्रोफ़ाइल अद्यतन करें';

  @override
  String get uiChangePassword => 'कूटशब्द बदलें';

  @override
  String get uiKeepYourMedicalAndContactInformationCurren =>
      'अपनी चिकित्सा और संपर्क जानकारी को वर्तमान में रखें';

  @override
  String get uiNextOfKinName => 'किन नाम का अगला';

  @override
  String get uiKinPhoneNumber => 'रिश्तेदारों का फोन नंबर';

  @override
  String get uiUseA10DigitIndianNumber =>
      '10 अंकों की भारतीय संख्या का उपयोग करें';

  @override
  String get uiStartDateDdMmYyyy =>
      'प्रारंभ तिथि ( डीडी - एमएम - वाईवाईवाईवाई )';

  @override
  String get uiManagedByYourDoctorNotEditableHere =>
      'आपके डॉक्टर द्वारा प्रबंधित यहाँ संपादन योग्य नहीं है';

  @override
  String get uiAuthenticatorCode => 'प्रमाणक कोड';

  @override
  String get uiDashboard => 'डैशबोर्ड';

  @override
  String get uiAddPatient => 'रोगी जोड़ें';

  @override
  String get uiCurrentPassword => 'वर्तमान कूटशब्द';

  @override
  String get uiAction => 'कार्रवाई';

  @override
  String get uiAll => 'सब कुछ';

  @override
  String get uiSelectPatient => 'रोगी का चयन करें';

  @override
  String get uiPatientAccountCreated => 'रोगी खाता बनाया गया';

  @override
  String get uiShareThisOneTimePasswordWithThePatientTh =>
      'इस एकमुश्त कूटशब्द को रोगी के साथ एक स्वीकृत सुरक्षित चैनल के माध्यम से साझा करें । यह फिर से नहीं दिखाया जाएगा ।';

  @override
  String get uiTemporaryPassword => 'अस्थायी कूटशब्द';

  @override
  String get uiIHaveRecordedItSecurely =>
      'मैंने इसे सुरक्षित रूप से रिकॉर्ड किया है';

  @override
  String get uiTherapyStartDate => 'उपचार शुरू होने की तिथि';

  @override
  String get uiKinContact => 'रिश्तेदार संपर्क';

  @override
  String get uiMedicalHistory => 'चिकित्सा इतिहास';

  @override
  String get uiAddMedicalHistory => '+ चिकित्सा इतिहास जोड़ें';

  @override
  String uiValue1IsRequired(Object value1) {
    return '$value1 की आवश्यकता है';
  }

  @override
  String uiValue1MustBeAValidNumber(Object value1) {
    return '$value1 एक वैध संख्या होनी चाहिए';
  }

  @override
  String uiValue1MustBeAWholeNumber(Object value1) {
    return '$value1 एक पूर्ण संख्या होनी चाहिए';
  }

  @override
  String uiValue1MustBeGreaterThanValue2(Object value1, Object value2) {
    return '$value1 $value2 से बड़ा होना चाहिए';
  }

  @override
  String uiValue1MustBeAtLeastValue2(Object value1, Object value2) {
    return '$value1 कम से कम $value2 होना चाहिए';
  }

  @override
  String uiValue1MustNotExceedValue2(Object value1, Object value2) {
    return '$value1 $value2 से अधिक नहीं होना चाहिए';
  }

  @override
  String uiValue1MustBeGreaterThanTargetInrMin(Object value1) {
    return '$value1 लक्ष्य INR मिनट से बड़ा होना चाहिए';
  }

  @override
  String get uiSelect => 'चुनें';

  @override
  String uiValue1DoseIsRequired(Object value1) {
    return '$value1 खुराक की आवश्यकता है';
  }

  @override
  String uiValue1DoseMustBeNumeric(Object value1) {
    return '$value1 खुराक संख्यात्मक होनी चाहिए';
  }

  @override
  String uiValue1DoseMustBeGreaterThan0(Object value1) {
    return '$value1 खुराक 0 से अधिक होनी चाहिए';
  }

  @override
  String get uiMg => 'mg';

  @override
  String get uiPatientOverview => 'रोगी का अवलोकन';

  @override
  String uiNeedsAttentionValue1(Object value1) {
    return 'ध्यान देने की आवश्यकता है ( $value1 )';
  }

  @override
  String uiAllPatientsValue1(Object value1) {
    return 'सभी रोगी ( $value1 )';
  }

  @override
  String get uiRefreshPatientOverview => 'रोगी के अवलोकन को ताज़ा करें';

  @override
  String get uiShowingTheLastLoadedPatientDataRefreshFai =>
      'अंतिम बार लोड किया गया रोगी डेटा दिखा रहा है । ताज़ा करने में विफल. ऊपर पुनः प्रयास करें ।';

  @override
  String uiSearchValue1PatientsByNameOrOpNumber(Object value1) {
    return 'नाम या OP नंबर से $value1 रोगियों को खोजें';
  }

  @override
  String get uiCards => 'कार्ड';

  @override
  String get uiTable => 'टेबल';

  @override
  String get uiCouldNotLoadProfile => 'प्रोफ़ाइल लोड नहीं कर सका';

  @override
  String get uiSearchByNameOrOpNumber => 'नाम या OP नंबर से खोजें ।';

  @override
  String get uiPrevious => 'पिछला';

  @override
  String get uiNext => 'अगला';

  @override
  String get uiReviewPatientReports => 'रोगी की रिपोर्टों की समीक्षा करें';

  @override
  String uiOpValue1(Object value1) {
    return 'OP # $value1';
  }

  @override
  String uiValue1Yrs(Object value1) {
    return '$value1 वर्ष';
  }

  @override
  String get uiQuickActions => 'त्वरित कार्रवाई';

  @override
  String get uiUpdateReview => 'समीक्षा अद्यतन करें';

  @override
  String get uiUpdateNextReviewDate => 'अगली समीक्षा तिथि अद्यतन करें';

  @override
  String get uiReassignPatient => 'रोगी को फिर से नियुक्त करें';

  @override
  String get uiSelectADoctorToReassignThisPatient =>
      'इस रोगी को फिर से नियुक्त करने के लिए एक डॉक्टर का चयन करेंः';

  @override
  String get uiNotSet => 'सेट नहीं किया गया';

  @override
  String get uiMedicalConfiguration => 'चिकित्सा विन्यास';

  @override
  String get uiTargetInr => 'लक्ष्य INR';

  @override
  String get uiWeeklyDosage => 'साप्ताहिक खुराक';

  @override
  String get uiEditDosage => 'खुराक संपादित करें';

  @override
  String get uiNextOfKin => 'किन का अगला';

  @override
  String get uiNoNextOfKinInformationAvailable =>
      'कोई निकट संबंधी जानकारी उपलब्ध नहीं है';

  @override
  String get uiRelation => 'संबंध';

  @override
  String get uiNoMedicalHistoryRecorded =>
      'कोई चिकित्सा इतिहास दर्ज नहीं किया गया है';

  @override
  String get uiSideEffects => 'दुष्प्रभाव';

  @override
  String get uiIllness => 'बीमारी';

  @override
  String get uiLifestyle => 'जीवन शैली';

  @override
  String get uiOtherMedications => 'अन्य दवाएँ';

  @override
  String get uiMonitoringLogs => 'लॉग की निगरानी';

  @override
  String get uiNoMonitoringLogsReportedByThePatientYet =>
      'रोगी द्वारा अभी तक कोई निगरानी लॉग की सूचना नहीं दी गई है';

  @override
  String get uiSomethingWentWrong => 'कुछ गड़बड़ हो गई';

  @override
  String get uiPreviousMonth => 'पिछला महीना';

  @override
  String get uiNextMonth => 'अगले महीने';

  @override
  String uiValue1TakenAndValue2NotRecorded(Object value1, Object value2) {
    return '$value1 लिया गया और $value2 दर्ज नहीं किया गया';
  }

  @override
  String get uiReadTheReportAddNotesAndExplicitlyRecord =>
      'रिपोर्ट पढ़ें, नोट्स जोड़ें और अपनी समीक्षा को स्पष्ट रूप से रिकॉर्ड करें ।';

  @override
  String get uiReviewNotes => 'टिप्पणियों की समीक्षा करें';

  @override
  String get uiClinicalObservationsAndInstructions =>
      'नैदानिक अवलोकन और निर्देश';

  @override
  String get uiRecordReportReview => 'रिकॉर्ड रिपोर्ट समीक्षा';

  @override
  String get uiConfirmsYouHaveReviewedThisReport =>
      'पुष्टि करें कि आपने इस रिपोर्ट की समीक्षा की है';

  @override
  String get uiSaveReview => 'समीक्षा सहेजें';

  @override
  String get uiConfirmYourNewPassword => 'अपने नए कूटशब्द की पुष्टि करें';

  @override
  String get uiPasswordsDoNotMatch => 'कूटशब्द मेल नहीं खाते हैं';

  @override
  String get uiNewPasswordIsRequired => 'नया कूटशब्द आवश्यक है';

  @override
  String get uiNewPasswordMustDifferFromCurrentPassword =>
      'नया कूटशब्द वर्तमान कूटशब्द से अलग होना चाहिए';

  @override
  String get uiCurrentPasswordIsRequired => 'वर्तमान कूटशब्द की आवश्यकता है';

  @override
  String get uiNewPassword => 'नया कूटशब्द';

  @override
  String get uiConfirmNewPassword => 'नए कूटशब्द की पुष्टि करें';

  @override
  String get uiUsername => 'उपयोगकर्ता नाम';

  @override
  String get uiUsernameIsRequired => 'उपयोगकर्ता नाम की आवश्यकता है';

  @override
  String get uiPassword => 'पासवर्ड';

  @override
  String get uiPasswordIsRequired => 'कूटशब्द की आवश्यकता है';

  @override
  String get uiMustBeAtLeast6Characters => 'कम से कम 6 वर्ण होना चाहिए';

  @override
  String get uiOtpCode => 'OTP कोड';

  @override
  String get uiOtpCodeIsRequired => 'OTP कोड की आवश्यकता है';

  @override
  String get uiVerifyOtp => 'वेरिफी OTP';

  @override
  String get uiBack => 'वापस';

  @override
  String get uiAuthenticatorCodeIsRequired => 'प्रमाणीकरण कोड की आवश्यकता है';

  @override
  String get uiEnterThe6DigitCode => '6 अंकों का कोड दर्ज करें';

  @override
  String get uiLoadSetup => 'लोड सेटअप';

  @override
  String get uiCopySetupKey => 'सेटअप कुंजी की प्रतिलिपि बनाएँ';

  @override
  String get uiActivateAndSignIn => 'सक्रिय और साइन इन करें';

  @override
  String get uiUpdating => 'अद्यतन किया जा रहा है';

  @override
  String get uiMarkAllRead => 'सभी पढ़े गए को चिह्नित करें';

  @override
  String get uiUnread => 'अपठित';

  @override
  String get uiTotal => 'कुल';

  @override
  String get uiUnknownTime => 'अज्ञात समय';

  @override
  String get uiJustNow => 'अभी अभी';

  @override
  String uiValue1MAgo(Object value1) {
    return '$value1 मिनट पहले';
  }

  @override
  String uiValue1HAgo(Object value1) {
    return '$value1 घंटे पहले';
  }

  @override
  String uiValue1DAgo(Object value1) {
    return '$value1 दिन पहले';
  }

  @override
  String get uiSmartHealthTracking => 'स्मार्ट स्वास्थ्य ट्रैकिंग';

  @override
  String get uiMonitorYourHealthVitalsAndInrLevelsWithP =>
      'हमारी उन्नत ट्रैकिंग प्रणाली का उपयोग करके सटीकता और आसानी के साथ अपने स्वास्थ्य के महत्वपूर्ण और INR स्तरों की निगरानी करें ।';

  @override
  String get uiTeamCollaboration => 'टीम सहयोग';

  @override
  String get uiWorkTogetherEfficientlyAndManageYourHealth =>
      'एक साथ कुशलता से काम करें और डॉक्टरों और देखभाल करने वालों के साथ एक केंद्रीकृत मंच में अपनी स्वास्थ्य यात्रा का प्रबंधन करें ।';

  @override
  String get uiRealTimeAlerts => 'वास्तविक - समय चेतावनी';

  @override
  String get uiStayInformedWithInstantNotificationsForYou =>
      'अपनी खुराक अनुसूची और महत्वपूर्ण स्वास्थ्य रिपोर्ट अपडेट के लिए तत्काल अधिसूचनाओं के साथ सूचित रहें ।';

  @override
  String get uiSkip => 'छोड़ दें';

  @override
  String get uiNewDoctorUpdates => 'नए डॉक्टर अपडेट';

  @override
  String get uiLater => 'बाद में';

  @override
  String get uiViewUpdates => 'अद्यतन देखें';

  @override
  String get uiDosageManagement => 'खुराक प्रबंधन';

  @override
  String get uiHealthReports => 'स्वास्थ्य रिपोर्ट';

  @override
  String get uiMyProfile => 'मेरी प्रोफ़ाइल';

  @override
  String get uiCheckAllThatApply => 'उन सभी को देखें जो लागू होते हैंः';

  @override
  String get uiDescribeAnyOtherSideEffectsYouAreExperien =>
      'किसी भी अन्य दुष्प्रभाव का वर्णन करें जो आप अनुभव कर रहे हैं';

  @override
  String get uiEnterAdditionalDetails => 'अतिरिक्त विवरण दर्ज करें...';

  @override
  String get uiSubmitReport => 'रिपोर्ट जमा करें';

  @override
  String get uiNextReviewDate => 'अगली समीक्षा तिथि';

  @override
  String get uiLatestInr => 'अंतिम INR';

  @override
  String get uiInstruction => 'निर्देश';

  @override
  String get uiNoSpecialInstructionsRecorded =>
      'कोई विशेष निर्देश दर्ज नहीं किए गए हैं ।';

  @override
  String get uiInrHistoryTrend => 'INR इतिहास का रुझान';

  @override
  String get uiCurrentPrescription => 'वर्तमान प्रिस्क्रिप्शन';

  @override
  String get uiDoseMg => 'खुराक (mg)';

  @override
  String get uiDoctorUpdates => 'डॉक्टर अपडेट';

  @override
  String get uiNoRecentDoctorChanges => 'हाल ही में कोई डॉक्टर नहीं बदला है ।';

  @override
  String get uiViewDosageCalendar => 'खुराक कैलेंडर देखें';

  @override
  String get uiMissedDoses => 'छूट गई खुराक';

  @override
  String get uiMissedDosesFromTheLast7DaysTapADateTo =>
      'पिछले 7 दिनों से खुराक छूट गई है । इसे लिए गए के रूप में चिह्नित करने के लिए एक तारीख पर टैप करें ।';

  @override
  String get uiAreYouSureYouWantToMarkThisDoseAsTaken =>
      'क्या आप सुनिश्चित हैं कि आप इस खुराक को ली गई खुराक के रूप में चिह्नित करना चाहते हैं?';

  @override
  String get uiConfirm => 'पुष्टि करें';

  @override
  String get uiInrValue => 'INR मानः';

  @override
  String get uiDateOfTest => 'परीक्षण की तारीखः';

  @override
  String get uiUploadDocument => 'दस्तावेज़ अपलोड करेंः';

  @override
  String get uiSubmitInrReport => 'INR रिपोर्ट जमा करें';

  @override
  String get uiCouldNotLoadReports => 'रिपोर्ट लोड नहीं कर सका';

  @override
  String get uiNoReportsYet => 'अभी तक कोई रिपोर्ट नहीं';

  @override
  String get uiYourSubmittedReportsWillAppearHere =>
      'आपकी प्रस्तुत रिपोर्ट यहाँ दिखाई देगी';

  @override
  String get uiPreviousReports => 'पिछली रिपोर्टें';

  @override
  String get uiDoctorSFeedback => 'डॉक्टर की प्रतिक्रिया';

  @override
  String get uiViewReport => 'रिपोर्ट देखें';

  @override
  String get uiPleaseEnterInrValue => 'कृपया INR मान दर्ज करें';

  @override
  String get uiPleaseEnterAValidNumber => 'कृपया एक वैध संख्या दर्ज करें';

  @override
  String get uiInrValueMustBeBetween0And20 =>
      'INR का मान 0 और 20 के बीच होना चाहिए';

  @override
  String get uiUpdatesFromYourCareTeam => 'आपकी देखभाल टीम से अपडेट ।';

  @override
  String get uiBackToLogin => 'लॉगिन पर वापस जाएँ';

  @override
  String get uiCheckTheDetails => 'विवरण देखें';

  @override
  String get uiSessionExpired => 'सत्र समाप्त हो गया';

  @override
  String get uiAccessNotAllowed => 'पहुँच की अनुमति नहीं है';

  @override
  String get uiThisServiceIsUnavailable => 'यह सेवा उपलब्ध नहीं है';

  @override
  String get uiAccountTemporarilyLocked =>
      'खाता अस्थायी रूप से बंद कर दिया गया';

  @override
  String get uiThisSignInStepExpired => 'यह साइन - इन चरण समाप्त हो गया';

  @override
  String get uiPleaseSlowDown => 'कृपया धीमा करें';

  @override
  String get uiFileOrRequestTooLarge => 'फाइल या अनुरोध बहुत बड़ा';

  @override
  String get uiServerProblem => 'सर्वर समस्या';

  @override
  String get uiUnexpectedServerResponse => 'सर्वर की अप्रत्याशित प्रतिक्रिया';

  @override
  String get uiAppUpdateNeeded => 'ऐप अद्यतन की आवश्यकता है';

  @override
  String get uiUnableToReachTheServerPleaseTryAgainInA =>
      'सर्वर तक पहुँचने में असमर्थ । कृपया एक पल में फिर से प्रयास करें ।';

  @override
  String get uiServerConfigurationErrorPleaseContactSuppor =>
      'सर्वर विन्यास त्रुटि । कृपया समर्थन से संपर्क करें ।';

  @override
  String get uiOk => 'ठीक है';

  @override
  String get uiLogin => 'साइन इन करें';

  @override
  String get uiVerify => 'वैरीफी';

  @override
  String get uiDay => 'दिन';

  @override
  String get uiNotificationPushMessage => 'आपके पास एक नया VitaLink अद्यतन है';

  @override
  String get uiNotificationDosageTitle => 'आपकी दवा का समय';

  @override
  String uiNotificationDosageMessage(Object dose, Object drugName) {
    return 'आज $drugName की $dose mg खुराक लें।';
  }

  @override
  String get uiNotificationInrTitle => 'INR जाँच देय है';

  @override
  String get uiNotificationInrMessage =>
      'कृपया अपना INR परीक्षण परिणाम जमा करें ताकि आपकी देखभाल टीम इसकी समीक्षा कर सके ।';

  @override
  String get uiNotificationReviewTitle => 'जाँच की तारीख नज़दीक है';

  @override
  String uiNotificationReviewMessage(Object date) {
    return 'आपकी अगली देखभाल समीक्षा $date के लिए निर्धारित है ।';
  }

  @override
  String get uiNotificationMissedTitle =>
      'दवा की खुराक पर ध्यान देने की आवश्यकता है';

  @override
  String uiNotificationMissedPatient(Object count, Object days) {
    return 'आप पिछले $days दिनों में $count निर्धारित खुराकों से चूक गए हैं ।';
  }

  @override
  String uiNotificationMissedDoctor(Object count, Object days) {
    return 'आपके रोस्टर में एक मरीज पिछले $days दिनों में $count निर्धारित खुराकों से चूक गया है ।';
  }

  @override
  String get uiNotificationDosageupdatedTitle => 'खुराक अद्यतन की गई';

  @override
  String get uiNotificationDosageupdatedMessage =>
      'आपकी साप्ताहिक खुराक योजना को आपके डॉक्टर द्वारा अद्यतन किया गया था ।';

  @override
  String get uiNotificationReportupdatedTitle => 'डॉक्टर का नोट जोड़ा गया';

  @override
  String get uiNotificationReportupdatedMessage =>
      'आपके डॉक्टर ने आपकी INR रिपोर्ट में नोट्स जोड़े हैं।';

  @override
  String get uiNotificationReviewupdatedTitle => 'अगली समीक्षा अद्यतन की गई';

  @override
  String uiNotificationReviewupdatedMessage(Object date) {
    return 'आपकी अगली समीक्षा तिथि को $date तक अद्यतन कर दिया गया था ।';
  }

  @override
  String get uiNotificationInstructionsupdatedTitle => 'निर्देश अद्यतन किए गए';

  @override
  String get uiNotificationInstructionsupdatedMessage =>
      'आपके डॉक्टर ने आपकी देखभाल के निर्देशों को अद्यतन किया ।';

  @override
  String get uiNotificationReassignedTitle => 'निर्धारित डॉक्टर बदले गए';

  @override
  String uiNotificationReassignedMessage(Object doctor) {
    return 'आपकी देखभाल को $doctor पर फिर से सौंपा गया है ।';
  }

  @override
  String uiErrorValue1(Object value1) {
    return 'त्रुटिः $value1';
  }

  @override
  String get uiPatientReassignedSuccessfully =>
      'रोगी को सफलतापूर्वक फिर से नियुक्त किया गया';

  @override
  String uiTryAgainInValue1(Object value1) {
    return '$value1 में फिर से प्रयास करें ।';
  }

  @override
  String get uiNoDosagePrescribed => 'कोई निर्धारित खुराक नहीं';

  @override
  String uiValue1Mg(Object value1) {
    return '$value1 mg';
  }

  @override
  String get uiCannotOpenThisFileExternally =>
      'इस फाइल को बाहर से नहीं खोल सकता है';

  @override
  String uiErrorOpeningFileValue1(Object value1) {
    return 'फ़ाइल खोलने में त्रुटिः $value1';
  }

  @override
  String get uiPdfReport => 'PDF रिपोर्ट';

  @override
  String get uiFilePreview => 'फ़ाइल पूर्वावलोकन';

  @override
  String get uiLoadingPdf => 'PDF लोड किया जा रहा है';

  @override
  String uiLoadingPdfValue1(Object value1) {
    return 'PDF... $value1% लोड किया जा रहा है';
  }

  @override
  String get uiNoInrReports => 'संख्या INR रिपोर्ट';

  @override
  String get uiNoInrTestResultsHaveBeenRecordedYetForT =>
      'इस रोगी के लिए अभी तक कोई INR परीक्षण परिणाम दर्ज नहीं किए गए हैं ।';

  @override
  String get uiNoFileUrlAvailable => 'कोई फ़ाइल यूआरएल उपलब्ध नहीं है';

  @override
  String uiInvalidUrlFormatValue1(Object value1) {
    return 'अमान्य यू. आर. एल. प्रारूपः $value1';
  }

  @override
  String uiInrValue1(Object value1) {
    return 'INR $value1';
  }

  @override
  String get uiClinicalNotes => 'नैदानिक टिप्पणियाँ';

  @override
  String get uiProfileUpdatedSuccessfully =>
      'प्रोफ़ाइल सफलतापूर्वक अद्यतन की गई';

  @override
  String get uiUpdateYourProfileInformation =>
      'अपनी प्रोफ़ाइल जानकारी को अद्यतन करें';

  @override
  String get uiPatientName => 'रोगी का नाम';

  @override
  String get uiSignOut => 'साइन आउट करें';

  @override
  String uiFailedValue1(Object value1) {
    return 'असफलः $value1';
  }

  @override
  String uiWelcomeValue1(Object value1) {
    return 'स्वागत है, $value1';
  }

  @override
  String get uiOp => 'OP #';

  @override
  String get uiAttention => 'ध्यान दें';

  @override
  String get uiNoPatientsMatchThisViewTryAllPatientsOr =>
      'कोई भी रोगी इस दृष्टिकोण से मेल नहीं खाता । सभी रोगियों को आज़माएँ या अपनी खोज को साफ़ करें ।';

  @override
  String uiOpValue1Alt(Object value1) {
    return 'OP #: $value1';
  }

  @override
  String get uiPatientReports => 'रोगी की रिपोर्ट';

  @override
  String get uiSelectPatientToViewReports =>
      'रिपोर्ट देखने के लिए रोगी का चयन करें';

  @override
  String get uiNoPatientSelected => 'कोई रोगी नहीं चुना गया';

  @override
  String get uiPleaseSelectAPatientFromTheDropdownAbove =>
      'कृपया ऊपर दिए गए ड्रॉपडाउन में से एक रोगी का चयन करें ताकि उनकी INR रिपोर्ट का इतिहास देखा जा सके ।';

  @override
  String get uiPullDownToRefreshAfterAPatientUploadsAN =>
      'एक मरीज द्वारा एक नई INR रिपोर्ट अपलोड करने के बाद ताज़ा होने के लिए नीचे खींचें ।';

  @override
  String get uiReportReviewSaved => 'रिपोर्ट समीक्षा सहेजी गई';

  @override
  String uiValue1OpValue2(Object value1, Object value2) {
    return '$value1·OP # $value2';
  }

  @override
  String get uiTapToSelect => 'चुनने के लिए दबाएँ';

  @override
  String get uiOpLoginIdUnavailable => 'OP / लॉगइन ID अनुपलब्ध';

  @override
  String get uiInrReports => 'INR रिपोर्ट';

  @override
  String get uiPatientDetails => 'रोगी का विवरण';

  @override
  String get uiInvalidPatient => 'अमान्य रोगी';

  @override
  String get uiPatientNotFound => 'मरीज नहीं मिला';

  @override
  String get uiSelectDate => 'तिथि चुनें';

  @override
  String get uiReviewDateUpdatedSuccessfully =>
      'समीक्षा तिथि सफलतापूर्वक अद्यतन की गई';

  @override
  String uiIdValue1(Object value1) {
    return 'ID: $value1';
  }

  @override
  String get uiInstructions => 'निर्देश';

  @override
  String get uiDosageUpdatedSuccessfully => 'खुराक सफलतापूर्वक अद्यतन की गई';

  @override
  String get uiUnknown => 'अज्ञात';

  @override
  String uiDurationValue1Value2(Object value1, Object value2) {
    return 'अवधिः $value1 $value2';
  }

  @override
  String get uiDoseHistoryUnavailableRefreshThePatientRec =>
      'खुराक का इतिहास उपलब्ध नहीं है । फिर से कोशिश करने के लिए रोगी के रिकॉर्ड को ताज़ा करें ।';

  @override
  String get uiDoseHistory => 'खुराक का इतिहास';

  @override
  String uiDoseRecordingByDayValue1(Object value1) {
    return 'दिन में खुराक रिकॉर्ड करना - $value1';
  }

  @override
  String get uiMonth => 'महीना';

  @override
  String uiLastValue1Days(Object value1) {
    return 'पिछले $value1 दिन';
  }

  @override
  String get uiNoAttentionNeeded => 'ध्यान देने की जरूरत नहीं';

  @override
  String get uiReviewReportAlt => 'समीक्षा रिपोर्ट';

  @override
  String get uiPasswordUpdatedPleaseSignInWithYourNewPa =>
      'कूटशब्द अद्यतन किया गया । कृपया अपने नए कूटशब्द के साथ साइन इन करें ।';

  @override
  String get uiSetANewPassword => 'एक नया कूटशब्द निर्धारित करें';

  @override
  String get uiForSecurityReplaceYourTemporaryPasswordBef =>
      'सुरक्षा के लिए, VitaLink का उपयोग करने से पहले अपना अस्थायी पासवर्ड बदलें । बचत करने के बाद, आपको फिर से साइन इन करना होगा ।';

  @override
  String get uiChooseAStrongPasswordAfterSavingAllSessio =>
      'एक मजबूत कूटशब्द चुनें । सहेजने के बाद, सभी सत्र समाप्त हो जाते हैं और आपको फिर से साइन इन करना होता है ।';

  @override
  String get uiSaveAndContinue => 'सहेजें और जारी रखें';

  @override
  String get uiUpdatePassword => 'कूटशब्द अद्यतन करें';

  @override
  String get uiPleaseSetANewPasswordToContinue =>
      'कृपया जारी रखने के लिए एक नया कूटशब्द निर्धारित करें';

  @override
  String get uiLoginSuccessful => 'लॉग - इन सफल';

  @override
  String get uiLoginFailedUnknownUserRoleFromServer =>
      'लॉगिन विफलः सर्वर से अज्ञात उपयोगकर्ता भूमिका';

  @override
  String uiOtpSentToValue1(Object value1) {
    return 'OTP को $value1 पर भेजा गया';
  }

  @override
  String get uiSetupKeyCopied => 'सेटअप कुंजी की प्रतिलिपि बनाई गई ।';

  @override
  String get uiWelcomeBack => 'आपका स्वागत है';

  @override
  String get uiForgotYourPasswordContactYourAdministrator =>
      'पासवर्ड भूल गए? इसे रीसेट करने के लिए अपने प्रशासक से संपर्क करें ।';

  @override
  String get uiVerifyYourPhone => 'अपने फ़ोन की जाँच करें';

  @override
  String uiEnterTheOtpSentToValue1(Object value1) {
    return '$value1 पर भेजे गए OTP को दर्ज करें ।';
  }

  @override
  String uiValue1AttemptsRemaining(Object value1) {
    return '$value1 प्रयास शेष हैं';
  }

  @override
  String get uiAuthenticatorVerification => 'प्रमाणक सत्यापन';

  @override
  String get uiEnterThe6DigitCodeFromYourAuthenticatorA =>
      'अपने प्रमाणीकरण ऐप से 6 अंकों का कोड दर्ज करें ।';

  @override
  String get uiSetUpAuthenticator => 'प्रमाणीकरणकर्ता स्थापित करें';

  @override
  String get uiYourAdministratorAccountRequiresAnAuthentic =>
      'साइन इन करने से पहले आपके प्रशासक खाते में एक प्रमाणीकरण ऐप की आवश्यकता होती है । QR कोड स्कैन करें, फिर 6 अंकों का कोड दर्ज करें ।';

  @override
  String get uiIfYouCannotScanTheCodeEnterThisSetupKey =>
      'यदि आप कोड को स्कैन नहीं कर सकते हैं, तो अपने प्रमाणीकरण ऐप में इस सेटअप कुंजी को दर्ज करें ।';

  @override
  String get uiNotification => 'अधिसूचना';

  @override
  String get uiNew => 'नया';

  @override
  String get uiRead => 'पढ़ें';

  @override
  String get uiInbox => 'इनबॉक्स';

  @override
  String get uiYouHave1UnreadDoctorUpdate =>
      'आपके पास 1 अपठित डॉक्टर अद्यतन हैं ।';

  @override
  String uiYouHaveValue1UnreadDoctorUpdates(Object value1) {
    return 'आपके पास $value1 अपठित डॉक्टर अपडेट हैं ।';
  }

  @override
  String get uiSideEffectsReportedSuccessfully =>
      'दुष्प्रभावों की रिपोर्ट सफलतापूर्वक की गई!';

  @override
  String get uiReportSubmittedSuccessfully =>
      'रिपोर्ट सफलतापूर्वक प्रस्तुत की गई!';

  @override
  String get uiPleaseEnterADescription => 'कृपया एक विवरण दर्ज करें';

  @override
  String get uiPleaseSelectAtLeastOneSideEffectOrEnter =>
      'कृपया कम से कम एक दुष्प्रभाव का चयन करें या विवरण दर्ज करें';

  @override
  String get uiGuestPatient => 'अतिथि रोगी';

  @override
  String uiAgeValue1GenderValue2(Object value1, Object value2) {
    return '( आयुः $value1, लिंगः $value2 )';
  }

  @override
  String uiValue1New(Object value1) {
    return '$value1 नए';
  }

  @override
  String get uiDoctorUpdate => 'डॉक्टर की जानकारी';

  @override
  String uiInrValue1Alt(Object value1) {
    return 'INR: $value1';
  }

  @override
  String get uiDoseMarkedAsTaken => 'खुराक ली गई के रूप में दर्ज हुई';

  @override
  String get uiNoMissedDosesInTheLast7Days =>
      'पिछले 7 दिनों में कोई चूक खुराक नहीं';

  @override
  String get uiMarkDoseAsTaken => 'खुराक लेने की पुष्टि करें';

  @override
  String get uiSelectAFile => 'एक फ़ाइल चुनें';

  @override
  String get uiNeedsAttention => 'ध्यान देने की जरूरत है';

  @override
  String get uiNotificationChannelname => 'VitaLink अद्यतन';

  @override
  String get uiNotificationPushTitle => 'VitaLink अद्यतन';

  @override
  String get uiScreensDosagecalendarTitle => 'खुराक कैलेंडर';

  @override
  String get uiDoctorTableMissingOp => 'OP नंबर गायब है';

  @override
  String get uiInrTrendPeriod => 'अवधि';

  @override
  String get uiInrTrendThisMonth => 'इस महीने';

  @override
  String get uiInrTrendSixMonths => 'पिछले 6 महीने';

  @override
  String get uiInrTrendYear => 'पिछले 12 महीने';

  @override
  String get uiInrTrendEmpty => 'इस अवधि में INR परिणाम नहीं आए ।';

  @override
  String uiInrTrendRange(Object count, Object end, Object start) {
    return '$start से $end परिणामः $count';
  }

  @override
  String get pushNewInrReportSubmitted => 'नई INR रिपोर्ट जमा हुई';

  @override
  String
  pushPatientSubmittedAnInrOfValueOpenReportsToReviewAgainstTheirPrescribedT(
    Object patient,
    Object value,
  ) {
    return '$patient ने INR मान $value जमा किया है। निर्धारित लक्ष्य से तुलना के लिए रिपोर्ट खोलें।';
  }

  @override
  String get pushAPatientCaseHasBeenReassignedToYourRoster =>
      'एक मरीज़ आपकी सूची में स्थानांतरित किया गया है।';

  @override
  String get pushPatientAssignedToYourRoster => 'आपकी सूची में नया मरीज़';

  @override
  String get labelRetry => 'फिर कोशिश करें';

  @override
  String get labelDismiss => 'बंद करें';

  @override
  String get labelPasswordHasExpiredChangeYourPasswordBeforeContinuing =>
      'कूटशब्द की अवधि समाप्त हो गई है । जारी रखने से पहले अपना कूटशब्द बदलें ।';

  @override
  String get labelPasswordChangeIsRequiredBeforeContinuing =>
      'जारी रखने से पहले पासवर्ड बदलना आवश्यक है ।';

  @override
  String
  get labelThisAppIsUsingAnOlderApiPathPleaseUpdateTheAppOrContactSupport =>
      'यह ऐप एक पुराने एपीआई पथ का उपयोग कर रहा है । कृपया ऐप या संपर्क समर्थन को अद्यतन करें ।';

  @override
  String get labelTheRequestHasInvalidOrMissingDetails =>
      'अनुरोध में अमान्य या गुम विवरण है ।';

  @override
  String get labelYourSessionHasExpiredPleaseSignInAgain =>
      'आपका सत्र समाप्त हो गया है । कृपया फिर से साइन इन करें ।';

  @override
  String get labelYouDoNotHaveAccessToThisAction =>
      'आपके पास इस कार्रवाई तक पहुंच नहीं है ।';

  @override
  String get labelThisSignInStepExpiredReturnToLoginAndTryAgain =>
      'यह साइन - इन चरण समाप्त हो गया है । लॉग - इन पर लौटें और फिर से प्रयास करें ।';

  @override
  String
  get labelThisRecordChangedAfterYouOpenedItReviewTheLatestVersionAndTryAgain =>
      'यह रिकॉर्ड आपके द्वारा इसे खोलने के बाद बदल गया । नवीनतम संस्करण की समीक्षा करें और फिर से प्रयास करें ।';

  @override
  String
  get labelThisScreenIsCallingAnApiRouteThatIsNotAvailablePleaseUpdateTheAppOrCon =>
      'यह स्क्रीन एक ऐसे एपीआई मार्ग पर कॉल कर रही है जो उपलब्ध नहीं है । कृपया ऐप या संपर्क समर्थन को अद्यतन करें ।';

  @override
  String get labelTheRequestedRecordOrServiceWasNotFound =>
      'अनुरोधित अभिलेख या सेवा नहीं मिली ।';

  @override
  String get labelTheSelectedFileOrRequestIsLargerThanAllowed =>
      'चयनित फ़ाइल या अनुरोध अनुमत से बड़ा है ।';

  @override
  String
  get labelThisAccountIsTemporarilyLockedBecauseOfRepeatedFailedLoginAttemptsTryA =>
      'बार - बार असफल लॉगिन प्रयासों के कारण यह खाता अस्थायी रूप से बंद है । बाद में फिर से प्रयास करें या किसी प्रशासक से संपर्क करें ।';

  @override
  String get labelTooManyAttemptsPleaseWaitBeforeTryingAgain =>
      'बहुत सारे प्रयास । कृपया फिर से प्रयास करने से पहले प्रतीक्षा करें ।';

  @override
  String get labelTheServerCouldNotCompleteTheRequestPleaseTryAgainInAMoment =>
      'सर्वर अनुरोध पूरा नहीं कर सका । कृपया एक पल में फिर से प्रयास करें ।';

  @override
  String get labelRequestFailed => 'अनुरोध विफल रहा';

  @override
  String
  get labelUnableToReachTheServerCheckYourInternetConnectionAndTryAgain =>
      'सर्वर तक पहुँचने में असमर्थ । अपने इंटरनेट कनेक्शन की जाँच करें और फिर से प्रयास करें ।';

  @override
  String get labelUse8CharactersWithUpperLowerNumberAndSpecialCharacter =>
      'ऊपरी, निचले, संख्या और विशेष वर्ण वाले 8 + वर्णों का उपयोग करें';

  @override
  String get labelRequired => 'आवश्यक';

  @override
  String get labelPhone => 'फ़ोन';

  @override
  String get labelSomethingWentWrong => 'कुछ गड़बड़ हो गई';

  @override
  String get labelPleaseTryAgain => 'कृपया फिर से प्रयास करें ।';

  @override
  String get labelMon => 'सोम';

  @override
  String get labelTue => 'मंगल';

  @override
  String get labelWed => 'बुध';

  @override
  String get labelThu => 'गुरु';

  @override
  String get labelFri => 'शुक्र';

  @override
  String get labelSat => 'शनि';

  @override
  String get labelSun => 'रवि';

  @override
  String labelEnterAValidPositiveDose0MgForValue1(Object value1) {
    return '$value1 के लिए एक वैध सकारात्मक खुराक ( > 0 mg ) दर्ज करें ।';
  }

  @override
  String get labelEnableAtLeastOneDayWithAPositiveDose =>
      'एक सकारात्मक खुराक के साथ कम से कम एक दिन सक्षम करें ।';

  @override
  String labelEnableValue1Dosage(Object value1) {
    return '$value1 खुराक सक्षम करें';
  }

  @override
  String get labelTaken => 'ली गई';

  @override
  String get labelNotRecorded => 'दर्ज नहीं';

  @override
  String get labelNotScheduled => 'निर्धारित नहीं है';

  @override
  String get labelTodayPending => 'आज लंबित है';

  @override
  String get labelUpcoming => 'आने वाला';

  @override
  String get labelScheduleUnknown => 'अनुसूची अज्ञात';

  @override
  String get labelClinicTime => 'क्लीनिक का समय';

  @override
  String get labelScheduledDaysToDate => 'अब तक के निर्धारित दिन';

  @override
  String labelErrorOpeningFileExternallyValue1(Object value1) {
    return 'फाइल को बाहर से खोलने में त्रुटिः $value1';
  }

  @override
  String get labelLoadingTimedOutAfter45Seconds =>
      '45 सेकंड के बाद लोड करने का समय समाप्त हो गया ।';

  @override
  String get labelLoggingOut => 'लॉग आउट...';

  @override
  String get labelReviewed => 'समीक्षा की गई';

  @override
  String get labelAwaitingReview => 'समीक्षा की प्रतीक्षा';

  @override
  String get labelReviewStatusUnknown => 'समीक्षा स्थिति अज्ञात';

  @override
  String get labelCriticalAttentionRequired =>
      'महत्वपूर्ण ध्यान देने की आवश्यकता';

  @override
  String get labelBelowPatientTarget => 'लक्ष्य से कम';

  @override
  String get labelAbovePatientTarget => 'लक्ष्य से अधिक';

  @override
  String get labelWithinPatientTarget => 'लक्ष्य सीमा में';

  @override
  String get labelStatusUnavailable => 'स्थिति अविश्वसनीय';

  @override
  String get labelNotSet => 'सेट नहीं किया गया';

  @override
  String get labelSelectAPatientFirstToViewTheirReports =>
      'उनकी रिपोर्ट देखने के लिए पहले एक रोगी का चयन करें ।';

  @override
  String get labelSelectAPatientFirstToViewReports =>
      'रिपोर्ट देखने के लिए पहले एक रोगी का चयन करें';

  @override
  String get labelEdit => 'संपादित करें';

  @override
  String get labelAccount => 'खाता';

  @override
  String labelMarkMissedDoseForValue1AsTaken(Object value1) {
    return 'ली गई $value1 खुराक के लिए चिह्नित करें';
  }

  @override
  String get labelTargetInr => 'लक्ष्य INR';

  @override
  String get labelAssignedDoctor => 'नियुक्त डॉक्टर';

  @override
  String get labelFemale => 'महिला';

  @override
  String get labelMale => 'पुरुष';

  @override
  String get labelOther => 'अन्य';

  @override
  String get labelDemographics => 'जनसांख्यिकी';

  @override
  String get labelCaregiverKin => 'देखभाल करने वाला और रिश्तेदार';

  @override
  String get labelNextOfKinCaregiverRelation =>
      'रिश्तेदार / देखभाल करने वाले के संबंध का अगला भाग';

  @override
  String get labelTherapyConfiguration => 'चिकित्सा विन्यास';

  @override
  String get labelEnterAWholeNumberAgeBetween1And120 =>
      '1 और 120 के बीच एक पूर्ण संख्या आयु दर्ज करें';

  @override
  String get labelDays => 'दिन';

  @override
  String get labelSelectTherapyStartDate => 'उपचार शुरू होने की तारीख चुनें';

  @override
  String get labelCopyPassword => 'कूटशब्द की प्रतिलिपि बनाएँ';

  @override
  String get labelTemporaryPasswordCopiedToClipboard =>
      'अस्थायी कूटशब्द क्लिपबोर्ड में नक़ल किया गया';

  @override
  String get labelPatientDetails => 'रोगी का विवरण';

  @override
  String get labelName => 'नाम';

  @override
  String get labelEnterPatientName => 'रोगी का नाम दर्ज करें';

  @override
  String get labelOpNumber => 'OP संख्या';

  @override
  String get labelEnterOpNumber => 'OP नंबर दर्ज करें';

  @override
  String get labelAge => 'उम्र';

  @override
  String get labelEnterPatientAge => 'रोगी की आयु दर्ज करें';

  @override
  String get labelGender => 'लिंग';

  @override
  String get labelTargetInrMin => 'न्यूनतम लक्ष्य INR';

  @override
  String get labelMin => 'न्यूनतम';

  @override
  String get labelTargetInrMax => 'अधिकतम लक्ष्य INR';

  @override
  String get labelMax => 'अधिकतम';

  @override
  String get labelTherapy => 'उपचार';

  @override
  String get labelPrescriptionOptional => 'प्रिस्क्रिप्शन ( वैकल्पिक )';

  @override
  String get labelContact => 'संपर्क करें';

  @override
  String get label10DigitIndianNumber91Automatic =>
      '10 अंकों की भारतीय संख्या ( + 91 स्वचालित )';

  @override
  String get labelKinName => 'रिश्तेदारों का नाम';

  @override
  String get labelEnterKinName => 'परिवार का नाम दर्ज करें';

  @override
  String get labelKinContact => 'रिश्तेदार संपर्क';

  @override
  String get label10DigitIndianNumber => '10 - अंकीय भारतीय संख्या';

  @override
  String labelRemoveMedicalHistoryValue1(Object value1) {
    return 'चिकित्सा इतिहास $value1 हटाएँ';
  }

  @override
  String get labelDiagnosis => 'निदान';

  @override
  String get labelEnterDiagnosis => 'निदान दर्ज करें';

  @override
  String get labelDuration => 'अवधि';

  @override
  String get labelUnit => 'इकाई';

  @override
  String get labelWeeks => 'सप्ताह';

  @override
  String get labelMonths => 'महीने';

  @override
  String get labelYears => 'वर्षों से';

  @override
  String get labelCriticalAlert => 'गंभीर चेतावनी';

  @override
  String get labelSystemAnnouncement => 'प्रणाली की घोषणा';

  @override
  String get labelYouHaveANewNotification => 'आपके पास एक नई अधिसूचना है ।';

  @override
  String get labelShowingNeedsAttentionShowAllPatients =>
      'ध्यान देने की ज़रूरत दिखाना । सभी रोगियों को दिखाएँ';

  @override
  String get labelShowingAllPatientsShowNeedsAttention =>
      'सभी रोगियों को दिखा रहा है । दिखाने के लिए ध्यान देने की आवश्यकता है';

  @override
  String labelAttentionFilterActiveValue1(Object value1) {
    return 'ध्यान फ़िल्टर सक्रिय ( $value1 )';
  }

  @override
  String labelShowingAllPatientsValue1(Object value1) {
    return 'सभी रोगियों को दिखाना ( $value1 )';
  }

  @override
  String get labelAll => 'सब कुछ';

  @override
  String get labelClearSearch => 'खोज साफ़ करें';

  @override
  String get labelNameOrOpNumber => 'नाम या OP संख्या';

  @override
  String get labelDateUnavailable => 'तिथि उपलब्ध नहीं है';

  @override
  String get labelCouldNotLoadPatientsList =>
      'रोगियों की सूची लोड नहीं कर सका ।';

  @override
  String labelReviewedValue1(Object value1) {
    return 'समीक्षा की गई · $value1';
  }

  @override
  String get labelAllPendingReportsReviewed =>
      'सभी लंबित रिपोर्टों की समीक्षा की गई';

  @override
  String label1OfValue1Pending(Object value1) {
    return '$value1 में से 1 लंबित हैं';
  }

  @override
  String get labelNextPending => 'अगला लंबित है';

  @override
  String get labelReportIdentifierIsMissingAndCannotBeUpdated =>
      'रिपोर्ट पहचानकर्ता गायब है और इसे अद्यतन नहीं किया जा सकता है ।';

  @override
  String get labelPatient => 'रोगी';

  @override
  String get labelNoPatientsAvailable => 'कोई मरीज उपलब्ध नहीं है ।';

  @override
  String get labelNoOtherDoctorsAreAvailableForReassignment =>
      'पुनर्वितरण के लिए कोई अन्य डॉक्टर उपलब्ध नहीं हैं ।';

  @override
  String get labelUnknown => 'अज्ञात';

  @override
  String get labelNotSpecified => 'निर्दिष्ट नहीं';

  @override
  String get labelNoneReported => 'कोई सूचना नहीं';

  @override
  String get labelStable => 'स्थिर';

  @override
  String get labelShowPassword => 'कूटशब्द दिखाएँ';

  @override
  String get labelHidePassword => 'कूटशब्द छुपाएँ';

  @override
  String get labelThisCodeHasExpiredReturnToLoginAndTryAgain =>
      'यह कोड समाप्त हो गया है । लॉगिन पर लौटें और फिर से प्रयास करें ।';

  @override
  String get labelNoVerificationAttemptsRemaining =>
      'कोई सत्यापन प्रयास शेष नहीं है ।';

  @override
  String get labelThisVerificationStepExpiredReturnToLoginAndTryAgain =>
      'यह सत्यापन चरण समाप्त हो गया है । लॉगिन पर लौटें और फिर से प्रयास करें ।';

  @override
  String get labelResendLimitReached => 'पुनः भेजने की सीमा तक पहुँच गया ।';

  @override
  String get labelPleaseWaitBeforeRequestingAnotherCode =>
      'कृपया किसी अन्य कोड का अनुरोध करने से पहले प्रतीक्षा करें ।';

  @override
  String get labelThisEnrollmentStepExpiredReturnToLoginAndTryAgain =>
      'यह नामांकन चरण समाप्त हो गया है । लॉगिन पर लौटें और फिर से प्रयास करें ।';

  @override
  String labelResendAvailableInValue1S(Object value1) {
    return '$value1 सेकंड में री - सेंड उपलब्ध';
  }

  @override
  String labelResendsUsedValue1OfValue2(Object value1, Object value2) {
    return 'उपयोग किए गए रीसेन्डः $value2 में से $value1';
  }

  @override
  String get labelSending => 'भेज रहे हैं';

  @override
  String get labelResendLimitReachedAlt => 'री - सेंड सीमा तक पहुँच गया';

  @override
  String labelResendInValue1S(Object value1) {
    return '$value1 सेकंड में फिर से भेजें';
  }

  @override
  String get labelResendOtp => 'OTP फिर से भेजें';

  @override
  String get labelAuthenticatorAppSetupQrCode => 'प्रमाणीकरण ऐप सेटअप QR कोड';

  @override
  String get labelLoadMore => 'अधिक लोड करें';

  @override
  String get labelNoUnreadNotifications => 'कोई अपठित अधिसूचनाएँ नहीं';

  @override
  String get labelAllCaughtUp => 'सब पकड़े गए';

  @override
  String get labelYouWillSeeNewPatientAlertsAndInrReportUpdatesHere =>
      'आप यहाँ नए रोगी अलर्ट और INR रिपोर्ट अपडेट देखेंगे ।';

  @override
  String get labelYouWillSeeNewUpdatesFromYourCareTeamHere =>
      'आप यहाँ अपनी देखभाल टीम से नए अपडेट देखेंगे ।';

  @override
  String get labelPrevious => 'पिछला';

  @override
  String get labelNext => 'अगला';

  @override
  String get labelFinish => 'समाप्त करें';

  @override
  String get labelYouHaveANewSystemNotification =>
      'आपके पास एक नई प्रणाली अधिसूचना है ।';

  @override
  String get labelHeavyMenstrualBleeding => 'मासिक धर्म में अत्यधिक रक्तस्राव';

  @override
  String get labelBlackOrBloodyStool => 'काला मल या मल में खून';

  @override
  String get labelSevereHeadache => 'तेज़ सिरदर्द';

  @override
  String get labelSevereStomachPain => 'पेट में तेज़ दर्द';

  @override
  String get labelJointPainDiscomfortOrSwelling =>
      'जोड़ों में दर्द, असहजता या सूजन';

  @override
  String get labelVomitingOfBlood => 'खून की उल्टी';

  @override
  String get labelCoughingUpBlood => 'खाँसी के साथ खून आना';

  @override
  String get labelBruisingWithoutInjury => 'बिना चोट के त्वचा पर नीले निशान';

  @override
  String get labelDizzinessOrWeakness => 'चक्कर या कमजोरी';

  @override
  String get labelVisionChanges => 'दृष्टि में बदलाव';

  @override
  String get labelSideEffects => 'दुष्प्रभाव';

  @override
  String get labelIllness => 'बीमारी';

  @override
  String get labelLifestyle => 'जीवन शैली';

  @override
  String get labelOtherMeds => 'अन्य दवाएँ';

  @override
  String get labelReportAnyIllnessOrHealthCondition =>
      'किसी भी बीमारी या स्वास्थ्य स्थिति की सूचना दें';

  @override
  String get labelDescribeYourIllnessSymptomsAndWhenTheyStarted =>
      'अपनी बीमारी, लक्षणों और वे कब शुरू हुए, उनका वर्णन करें ।';

  @override
  String get labelReportLifestyleChanges =>
      'जीवन शैली में बदलावों की रिपोर्ट करें';

  @override
  String
  get labelDescribeAnyChangesInDietExerciseSleepPatternsStressLevelsEtc =>
      'आहार, व्यायाम, नींद के तरीके, तनाव के स्तर आदि में किसी भी बदलाव का वर्णन करें ।';

  @override
  String get labelReportOtherMedications => 'अन्य दवाओं की रिपोर्ट करें';

  @override
  String
  get labelListAnyNewMedicationsSupplementsOrOverTheCounterDrugsYouAreTaking =>
      'आप जो भी नई दवाएं, पूरक दवाएं या प्रत्यक्ष दवाएं ले रहे हैं, उनकी सूची बनाएँ ।';

  @override
  String get labelAssignedDoctorAlt => 'नियुक्त डॉक्टर';

  @override
  String get labelUnassigned => 'असंबद्ध';

  @override
  String get labelPrimaryCaregiver => 'प्राथमिक देखभाल करने वाला';

  @override
  String get labelAssignedTherapy => 'उपचार सौंपा गया';

  @override
  String get labelNoneReportedAlt => 'कोई सूचना नहीं दी गई';

  @override
  String get labelPatientPhone => 'रोगी का फ़ोन';

  @override
  String get labelEmergencyKin => 'आपातकालीन रिश्तेदार';

  @override
  String get labelNoInrRecorded => 'INR दर्ज किया गया';

  @override
  String get labelInrTargetNotAvailable => 'INR लक्ष्य उपलब्ध नहीं है';

  @override
  String get labelLatestInrBelowTarget => 'नवीनतम INR: लक्ष्य से नीचे';

  @override
  String get labelLatestInrAboveTarget => 'नवीनतम INR: लक्ष्य से ऊपर';

  @override
  String get labelLatestInrWithinTarget => 'नवीनतम INR: लक्ष्य सीमा में';

  @override
  String get labelMarkAllRead => 'सभी पढ़े गए को चिह्नित करें';

  @override
  String get labelViewAll => 'सब देखें';

  @override
  String get labelNoDoseIsScheduledForToday =>
      'आज के लिए कोई खुराक निर्धारित नहीं है ।';

  @override
  String get labelRecordingDose => 'खुराक रिकॉर्ड करना...';

  @override
  String get labelImagePreviewUnavailable => 'छवि पूर्वावलोकन उपलब्ध नहीं है';

  @override
  String get labelFileIsTooLargeMaximumAllowedSizeIs10Mb =>
      'फ़ाइल बहुत बड़ी है । अधिकतम स्वीकृत आकार 10 MB है ।';

  @override
  String labelCouldNotSelectFileValue1(Object value1) {
    return 'फ़ाइल का चयन नहीं कर सकाः $value1';
  }

  @override
  String
  get labelUnableToReadTheSelectedFilePleaseChooseAnotherFileOrRemoveTheAttachmen =>
      'चयनित फ़ाइल को पढ़ने में असमर्थ । कृपया दूसरी फ़ाइल चुनें या संलग्नक को हटा दें ।';

  @override
  String get labelCouldNotConfirmSubmissionCheckPreviousReportsBeforeRetrying =>
      'जमा करने की पुष्टि नहीं कर सका । फिर से प्रयास करने से पहले पिछली रिपोर्ट देखें ।';

  @override
  String get labelSubmittingReport => 'रिपोर्ट प्रस्तुत करते हुए';

  @override
  String get labelPreparingUpload => 'अपलोड की तैयारी';

  @override
  String get labelSavingReport => 'रिपोर्ट को सहेजना';

  @override
  String labelUploadingValue1(Object value1) {
    return '$value1% अपलोड किया जा रहा है';
  }

  @override
  String get labelRetrySubmission => 'जमा करने का फिर से प्रयास करें';

  @override
  String get labelEnterInrValue => 'INR मान दर्ज करें';

  @override
  String labelSelectedFileValue1TapToChange(Object value1) {
    return 'चयनित फ़ाइल $value1. बदलने के लिए दबाएँ ।';
  }

  @override
  String labelPreviewValue1Kb(Object value1) {
    return 'पूर्वावलोकन · $value1 KB';
  }

  @override
  String get labelRemoveFile => 'फ़ाइल हटाएँ';

  @override
  String get labelUploadSentSavingReport => 'भेजी गई रिपोर्ट अपलोड करें';

  @override
  String get labelUploadingAttachment => 'संलग्नक अपलोड किया जा रहा है';

  @override
  String get labelHideDetails => 'विवरण छुपाएँ';

  @override
  String get labelNotesAndAttachment => 'नोट्स और संलग्नक';

  @override
  String get labelDoctorNotes => 'डॉक्टर ने लिखा';

  @override
  String get labelAttachment => 'संलग्नक';

  @override
  String get labelPatientsPayloadIsMalformed => 'रोगी का पेलोड विकृत है';

  @override
  String get labelPatientDetailPayloadIsIncomplete => 'रोगी का विवरण अपूर्ण है';

  @override
  String get labelPatientReportsPayloadIsMalformed =>
      'रोगी की रिपोर्ट पेलोड विकृत है';

  @override
  String get labelDoctorsListPayloadIsMalformed =>
      'डॉक्टरों की सूची पेलोड विकृत है';

  @override
  String get labelNotificationsPayloadIsMalformed => 'अधिसूचना पेलोड विकृत है';

  @override
  String get labelNotificationsListPayloadIsMalformed =>
      'अधिसूचना सूची पेलोड विकृत है';

  @override
  String get labelNotification => 'अधिसूचना';

  @override
  String get labelGeneral => 'जनरल';

  @override
  String get labelOutsidePatientTarget => 'लक्ष्य सीमा से बाहर';

  @override
  String get labelWithinPatientTargetAlt => 'लक्ष्य सीमा में';

  @override
  String get labelTargetComparisonUnavailable =>
      'लक्ष्य की तुलना उपलब्ध नहीं है';

  @override
  String get labelReportsAwaitingReview => 'रिपोर्टों की समीक्षा की प्रतीक्षा';

  @override
  String get labelReviewOverdue => 'बकाया की समीक्षा करें';

  @override
  String get labelReviewDueToday => 'आज की समीक्षा';

  @override
  String get labelInrMonitoringGap => 'INR निगरानी अंतर';

  @override
  String get labelDoseRecordingGaps => 'खुराक रिकॉर्डिंग अंतराल';

  @override
  String get labelViewAttachment => 'संलग्नक देखें';

  @override
  String get labelReportAlreadyReviewed =>
      'रिपोर्ट की पहले ही समीक्षा की जा चुकी है';

  @override
  String get labelThisReportHasAlreadyBeenRecordedAsReviewed =>
      'इस रिपोर्ट को समीक्षा के रूप में पहले ही दर्ज किया जा चुका है ।';

  @override
  String get labelMalformedOtpChallengeResponse => 'गलत OTP चुनौती प्रतिक्रिया';

  @override
  String get labelMalformedAuthenticatorChallengeResponse =>
      'विकृत प्रमाणीकरणकर्ता चुनौती प्रतिक्रिया';

  @override
  String get labelMalformedAuthenticatorEnrollmentChallengeResponse =>
      'विकृत प्रमाणीकरणकर्ता नामांकन चुनौती प्रतिक्रिया';

  @override
  String get labelMalformedAuthenticatorEnrollmentSetupResponse =>
      'गलत प्रमाणीकरणकर्ता नामांकन सेटअप प्रतिक्रिया';

  @override
  String get labelMalformedOtpResendResponse =>
      'विकृत OTP प्रतिक्रिया पुनः भेजें';

  @override
  String get labelMalformedAuthMeResponse => 'विकृत / लेखक / मी प्रतिक्रिया';

  @override
  String get labelMalformedLoginResponse => 'गलत लॉगिन प्रतिक्रिया';

  @override
  String get labelYourRegisteredPhone => 'आपका पंजीकृत फोन';

  @override
  String get labelPatientSessionChanged => 'रोगी सत्र बदल गया';

  @override
  String get labelProfileDataIsIncomplete => 'प्रोफ़ाइल डेटा अधूरा है';

  @override
  String
  get labelSelectedFileCouldNotBeReadPleaseChooseAnotherFileOrRemoveTheAttachment =>
      'चयनित फ़ाइल को पढ़ा नहीं जा सका । कृपया दूसरी फ़ाइल चुनें या संलग्नक को हटा दें ।';

  @override
  String get labelCritical => 'आलोचनात्मक';

  @override
  String get labelAsPerSchedule => 'कार्यक्रम के अनुसार';

  @override
  String get labelFollowDoctorInstructions =>
      'डॉक्टर के निर्देशों का पालन करें';

  @override
  String get labelDoctorUpdate => 'डॉक्टर की जानकारी';

  @override
  String get labelNormal => 'सामान्य';

  @override
  String get labelLow => 'कम';

  @override
  String get labelHigh => 'ऊँचा';

  @override
  String get labelRecorded => 'रिकॉर्ड किया गया';

  @override
  String get labelBelowTarget => 'लक्ष्य से कम';

  @override
  String get labelAboveTarget => 'लक्ष्य से अधिक';

  @override
  String get labelInTarget => 'लक्ष्य सीमा में';

  @override
  String labelTherapeuticTargetValue1Value2(Object value1, Object value2) {
    return 'चिकित्सीय लक्ष्यः $value1 $value2';
  }

  @override
  String labelUploadedValue1(Object value1) {
    return 'अपलोड किया गया $value1';
  }

  @override
  String get labelClinicalNotes => 'नैदानिक टिप्पणियाँ';

  @override
  String get labelNoDoctorNotesForThisTest =>
      'इस परीक्षण के लिए कोई डॉक्टर नोट नहीं है ।';

  @override
  String get labelPreviousTest => 'पिछला परीक्षण';

  @override
  String get labelNextTest => 'अगला परीक्षण';

  @override
  String get labelTestDetails => 'परीक्षण विवरण';

  @override
  String get labelLanguage => 'भाषा';

  @override
  String get labelCouldNotSaveLanguagePleaseTryAgain =>
      'भाषा को सहेजा नहीं जा सका । कृपया फिर से प्रयास करें ।';

  @override
  String get labelInvalidLoginIdOrPassword => 'अमान्य लॉगइन ID या पासवर्ड ।';

  @override
  String get labelInvalidVerificationCode => 'अमान्य सत्यापन कोड ।';

  @override
  String get labelMonday => 'सोमवार';

  @override
  String get labelTuesday => 'मंगलवार';

  @override
  String get labelWednesday => 'बुधवार';

  @override
  String get labelThursday => 'गुरुवार';

  @override
  String get labelFriday => 'शुक्रवार';

  @override
  String get labelSaturday => 'शनिवार';

  @override
  String get labelSunday => 'रविवार';

  @override
  String get labelNewInrReportAvailable => 'नई INR रिपोर्ट उपलब्ध';

  @override
  String labelNoReportsFoundForValue1(Object value1) {
    return '$value1 के लिए कोई रिपोर्ट नहीं मिली';
  }

  @override
  String get labelFailedToLoadNotifications => 'अधिसूचनाएँ लोड करने में विफल';

  @override
  String get labelCouldNotMarkNotificationAsRead =>
      'अधिसूचना को पढ़ने के रूप में चिह्नित नहीं कर सका';

  @override
  String get labelCouldNotMarkAllNotificationsAsRead =>
      'सभी अधिसूचनाओं को पढ़ने के रूप में चिह्नित नहीं कर सका';

  @override
  String get labelWeek => 'सप्ताह';

  @override
  String get labelYes => 'हां';

  @override
  String get labelNo => 'नहीं';

  @override
  String get labelSave => 'बचाएँ';

  @override
  String get labelCancel => 'रद्द करें';

  @override
  String get labelPatientName => 'रोगी का नाम';

  @override
  String get labelDoctor => 'डॉक्टर';

  @override
  String get labelInrReportUploaded => 'INR रिपोर्ट अपलोड की गई';

  @override
  String get labelAPatientHasSubmittedANewInrReport =>
      'एक मरीज ने एक नई INR रिपोर्ट प्रस्तुत की है ।';

  @override
  String get labelSaveChanges => 'परिवर्तनों को सहेजें';

  @override
  String get labelChangePassword => 'कूटशब्द बदलें';

  @override
  String get labelLogOut => 'साइन आउट करें';

  @override
  String get labelHome => 'होम';

  @override
  String get labelProfile => 'प्रोफ़ाइल';

  @override
  String get labelReports => 'रिपोर्ट';

  @override
  String get labelPatients => 'मरीज';

  @override
  String get labelSearch => 'खोजो';

  @override
  String get labelSubmit => 'जमा करें';

  @override
  String get labelUpdate => 'अद्यतन करें';

  @override
  String get labelBack => 'वापस';

  @override
  String get labelClose => 'बंद करें';

  @override
  String get labelDetails => 'विवरण';

  @override
  String get labelOpen => 'खोलिए';

  @override
  String get labelSettings => 'सेटिंग';

  @override
  String get labelEditProfile => 'प्रोफ़ाइल संपादित करें';

  @override
  String get labelPassword => 'पासवर्ड';

  @override
  String get labelLogin => 'साइन इन करें';

  @override
  String get labelSignIn => 'साइन इन करें';

  @override
  String get labelNotifications => 'अधिसूचनाएँ';

  @override
  String get labelToday => 'आज';

  @override
  String get labelYesterday => 'कल';

  @override
  String get labelLogout => 'साइन आउट करें';

  @override
  String get labelSignOut => 'साइन आउट करें';

  @override
  String get labelLoginAlt => 'साइन इन करें';

  @override
  String get labelDosage => 'खुराक';

  @override
  String get labelDoseMg => 'खुराक (mg)';

  @override
  String get labelZoomOut => 'छोटा करें';

  @override
  String get labelZoomIn => 'बड़ा करें';

  @override
  String get labelMarkDoseAsTaken => 'खुराक लेने की पुष्टि करें';

  @override
  String labelTakeYourDrugnameDoseDoseMgToday(Object dose, Object drugName) {
    return 'आज $drugName की $dose mg खुराक लें।';
  }

  @override
  String get labelTodaySDose => 'आज की खुराक';

  @override
  String get labelTodaySDoseIsRecordedAsTaken => 'आज की खुराक ली गई दर्ज है।';

  @override
  String get labelRecordTodaySScheduledDoseAfterTakingIt =>
      'आज की निर्धारित खुराक लेने के बाद उसे दर्ज करें।';

  @override
  String get labelTodaySScheduleIsUnavailableRefreshOrContactYourDoctor =>
      'आज का कार्यक्रम उपलब्ध नहीं है। रीफ़्रेश करें या अपने डॉक्टर से संपर्क करें।';

  @override
  String get labelMarkTodaySDoseAsTaken => 'आज की खुराक लेने की पुष्टि करें';

  @override
  String get labelSwitchToAllToReviewOlderUpdates =>
      'पुरानी सूचनाओं के लिए ‘सभी’ चुनें।';

  @override
  String labelValue1MAgo(Object value1) {
    return '$value1 मिनट पहले';
  }

  @override
  String labelValue1HAgo(Object value1) {
    return '$value1 घंटे पहले';
  }

  @override
  String labelValue1DAgo(Object value1) {
    return '$value1 दिन पहले';
  }

  @override
  String get labelNextReview => 'अगली जाँच';

  @override
  String minuteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मिनट',
      one: '1 मिनट',
    );
    return '$_temp0';
  }

  @override
  String secondCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सेकंड',
      one: '1 सेकंड',
    );
    return '$_temp0';
  }

  @override
  String get pushDoctorNoteAdded => 'डॉक्टर का नोट जोड़ा गया';

  @override
  String get pushYourDoctorAddedNotesToYourInrReport =>
      'आपके डॉक्टर ने आपकी INR रिपोर्ट में नोट्स जोड़े हैं।';

  @override
  String get uiNotificationReportreviewedTitle => 'रिपोर्ट की समीक्षा हो गई';

  @override
  String get uiNotificationReportreviewedMessage =>
      'आपके डॉक्टर ने आपकी INR रिपोर्ट की समीक्षा की है।';

  @override
  String get uxOnePending => '1 लंबित';

  @override
  String uxCountPending(String value1) {
    return '$value1 लंबित';
  }

  @override
  String get uxAttachReportOptional => 'रिपोर्ट संलग्न करें (वैकल्पिक)';

  @override
  String get uxAwaitingDoctorReview => 'डॉक्टर की समीक्षा की प्रतीक्षा है';

  @override
  String get uxChangeDate => 'तारीख बदलें';

  @override
  String get uxChooseDayOnCalendarToSave =>
      'सहेजने के लिए कैलेंडर पर एक दिन चुनें।';

  @override
  String uxCurrentReviewDateValue(String value1) {
    return 'वर्तमान समीक्षा तिथि: $value1';
  }

  @override
  String get uxDosageHistory => 'खुराक का इतिहास';

  @override
  String get uxDosesNotRecorded => 'दर्ज नहीं की गई खुराकें';

  @override
  String get uxMarkRead => 'पढ़ा हुआ चिह्नित करें';

  @override
  String get uxNoPatientsMatchYourSearch =>
      'आपकी खोज से कोई मरीज़ मेल नहीं खाता।';

  @override
  String get uxNoUnrecordedDosesLast7Days =>
      'पिछले 7 दिनों में कोई बिना दर्ज खुराक नहीं है';

  @override
  String get uxNotesSavedReportStillAwaitsReview =>
      'नोट्स सहेजे गए। रिपोर्ट अभी भी समीक्षा की प्रतीक्षा में है।';

  @override
  String get uxOpenInrForm => 'INR फ़ॉर्म खोलें';

  @override
  String get uxOpenPatientChart => 'मरीज़ का चार्ट खोलें';

  @override
  String get uxOpenPatientQueue => 'मरीज़ सूची खोलें';

  @override
  String get uxOpenTodaysDose => 'आज की खुराक खोलें';

  @override
  String get uxOpenUpdate => 'अपडेट खोलें';

  @override
  String get uxRecordedToday => 'आज दर्ज किया गया';

  @override
  String get uxReportNotesUpdated => 'रिपोर्ट के नोट्स अपडेट किए गए';

  @override
  String uxReviewReportsCount(String value1) {
    return 'रिपोर्ट की समीक्षा करें ($value1)';
  }

  @override
  String uxReviewDateShort(String value1) {
    return 'समीक्षा $value1';
  }

  @override
  String get uxSaveAndMarkReviewed => 'सहेजें और समीक्षित चिह्नित करें';

  @override
  String get uxSaveDate => 'तारीख सहेजें';

  @override
  String get uxSaveNotes => 'नोट्स सहेजें';

  @override
  String get uxSaveNotesOnly => 'केवल नोट्स सहेजें';

  @override
  String get uxSavingNotesOnlyKeepsPending =>
      'केवल नोट्स सहेजने से यह रिपोर्ट लंबित रहती है। समीक्षा पूरी करने के लिए सहेजें और समीक्षित चिह्नित करें का उपयोग करें।';

  @override
  String get uxSearchingAllAssignedPatients =>
      'सभी सौंपे गए मरीज़ों में खोज रहे हैं';

  @override
  String uxSelectedDateValue(String value1) {
    return 'चयनित तिथि: $value1';
  }

  @override
  String get uxUnrecordedDosesLast7DaysSubtitle =>
      'पिछले 7 दिनों की बिना दर्ज खुराकें।\nली गई के रूप में दर्ज करने के लिए किसी तारीख पर टैप करें।';

  @override
  String get uxViewCarePlan => 'देखभाल योजना देखें';

  @override
  String get uxViewCareTeam => 'देखभाल टीम देखें';

  @override
  String get uxViewInstructions => 'निर्देश देखें';

  @override
  String get uxViewPrescription => 'प्रिस्क्रिप्शन देखें';

  @override
  String get uxViewReportFeedback => 'रिपोर्ट प्रतिक्रिया देखें';

  @override
  String get uxViewReviewDate => 'समीक्षा तिथि देखें';

  @override
  String uxCountNotRecorded(String value1) {
    return '$value1 दर्ज नहीं';
  }
}
