import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('en'),
    Locale('hi'),
    Locale('kn'),
    Locale('ml'),
    Locale('ta'),
    Locale('te'),
  ];

  /// No description provided for @pushNewInrReport.
  ///
  /// In en, this message translates to:
  /// **'New INR Report'**
  String get pushNewInrReport;

  /// No description provided for @pushAPatientUploadedTheirInrReport.
  ///
  /// In en, this message translates to:
  /// **'A patient uploaded their INR report.'**
  String get pushAPatientUploadedTheirInrReport;

  /// No description provided for @pushReviewDateScheduled.
  ///
  /// In en, this message translates to:
  /// **'Review Date Scheduled'**
  String get pushReviewDateScheduled;

  /// No description provided for @pushYourReviewDateHasBeenSet.
  ///
  /// In en, this message translates to:
  /// **'Your review date has been set.'**
  String get pushYourReviewDateHasBeenSet;

  /// No description provided for @pushDosagePlanUpdated.
  ///
  /// In en, this message translates to:
  /// **'Dosage Plan Updated'**
  String get pushDosagePlanUpdated;

  /// No description provided for @pushYourDoctorUpdatedYourDosageSchedule.
  ///
  /// In en, this message translates to:
  /// **'Your doctor updated your dosage schedule.'**
  String get pushYourDoctorUpdatedYourDosageSchedule;

  /// No description provided for @pushReportReviewed.
  ///
  /// In en, this message translates to:
  /// **'Report Reviewed'**
  String get pushReportReviewed;

  /// No description provided for @pushYourDoctorReviewedYourInrReport.
  ///
  /// In en, this message translates to:
  /// **'Your doctor reviewed your INR report.'**
  String get pushYourDoctorReviewedYourInrReport;

  /// No description provided for @pushCareInstructionsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Care Instructions Updated'**
  String get pushCareInstructionsUpdated;

  /// No description provided for @pushYourDoctorUpdatedYourCareInstructions.
  ///
  /// In en, this message translates to:
  /// **'Your doctor updated your care instructions.'**
  String get pushYourDoctorUpdatedYourCareInstructions;

  /// No description provided for @pushCareTeamUpdated.
  ///
  /// In en, this message translates to:
  /// **'Care Team Updated'**
  String get pushCareTeamUpdated;

  /// No description provided for @pushYourAssignedDoctorHasBeenUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your assigned doctor has been updated.'**
  String get pushYourAssignedDoctorHasBeenUpdated;

  /// No description provided for @pushCarePlanUpdate.
  ///
  /// In en, this message translates to:
  /// **'Care Plan Update'**
  String get pushCarePlanUpdate;

  /// No description provided for @pushYourDoctorSharedANewCareUpdate.
  ///
  /// In en, this message translates to:
  /// **'Your doctor shared a new care update.'**
  String get pushYourDoctorSharedANewCareUpdate;

  /// No description provided for @pushPatientAssigned.
  ///
  /// In en, this message translates to:
  /// **'Patient Assigned'**
  String get pushPatientAssigned;

  /// No description provided for @pushAPatientHasBeenAssignedToYourRoster.
  ///
  /// In en, this message translates to:
  /// **'A patient has been assigned to your roster.'**
  String get pushAPatientHasBeenAssignedToYourRoster;

  /// No description provided for @pushDosageReminder.
  ///
  /// In en, this message translates to:
  /// **'Dosage Reminder'**
  String get pushDosageReminder;

  /// No description provided for @pushTimeToTakeAndLogYourScheduledDose.
  ///
  /// In en, this message translates to:
  /// **'Time to take and log your scheduled dose.'**
  String get pushTimeToTakeAndLogYourScheduledDose;

  /// No description provided for @pushInrTestReminder.
  ///
  /// In en, this message translates to:
  /// **'INR Test Reminder'**
  String get pushInrTestReminder;

  /// No description provided for @pushYourNextInrTestIsDueOpenVitalinkToSubmitAReport.
  ///
  /// In en, this message translates to:
  /// **'Your next INR test is due. Open VitaLink to submit a report.'**
  String get pushYourNextInrTestIsDueOpenVitalinkToSubmitAReport;

  /// No description provided for @pushUpcomingReview.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Review'**
  String get pushUpcomingReview;

  /// No description provided for @pushYouHaveAnUpcomingClinicReviewScheduled.
  ///
  /// In en, this message translates to:
  /// **'You have an upcoming clinic review scheduled.'**
  String get pushYouHaveAnUpcomingClinicReviewScheduled;

  /// No description provided for @pushPatientAdherenceAlert.
  ///
  /// In en, this message translates to:
  /// **'Patient Adherence Alert'**
  String get pushPatientAdherenceAlert;

  /// No description provided for @pushAPatientOnYourRosterHasMissedScheduledDoses.
  ///
  /// In en, this message translates to:
  /// **'A patient on your roster has missed scheduled doses.'**
  String get pushAPatientOnYourRosterHasMissedScheduledDoses;

  /// No description provided for @pushMissedDoseAlert.
  ///
  /// In en, this message translates to:
  /// **'Missed Dose Alert'**
  String get pushMissedDoseAlert;

  /// No description provided for @pushYouHaveMissedScheduledDosesOpenVitalinkToCheckYourPlan.
  ///
  /// In en, this message translates to:
  /// **'You have missed scheduled doses. Open VitaLink to check your plan.'**
  String get pushYouHaveMissedScheduledDosesOpenVitalinkToCheckYourPlan;

  /// No description provided for @pushVitalinkAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'VitaLink Announcement'**
  String get pushVitalinkAnnouncement;

  /// No description provided for @pushANewSystemAnnouncementIsAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new system announcement is available.'**
  String get pushANewSystemAnnouncementIsAvailable;

  /// No description provided for @uiChangesAreOutOfDate.
  ///
  /// In en, this message translates to:
  /// **'Changes are out of date'**
  String get uiChangesAreOutOfDate;

  /// No description provided for @uiRefreshResponseDidNotContainValidTokens.
  ///
  /// In en, this message translates to:
  /// **'Refresh response did not contain valid tokens'**
  String get uiRefreshResponseDidNotContainValidTokens;

  /// No description provided for @uiAccessTokenRefreshFailedValue1.
  ///
  /// In en, this message translates to:
  /// **'Access-token refresh failed: {value1}'**
  String uiAccessTokenRefreshFailedValue1(Object value1);

  /// No description provided for @uiRequestTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Request timed out'**
  String get uiRequestTimedOut;

  /// No description provided for @uiCannotReachVitalink.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach VitaLink'**
  String get uiCannotReachVitalink;

  /// No description provided for @uiApiRouteNotFound.
  ///
  /// In en, this message translates to:
  /// **'API route not found'**
  String get uiApiRouteNotFound;

  /// No description provided for @uiCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get uiCancel;

  /// No description provided for @uiDepartment.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get uiDepartment;

  /// No description provided for @uiContactNumber.
  ///
  /// In en, this message translates to:
  /// **'Contact Number'**
  String get uiContactNumber;

  /// No description provided for @ui91IsAddedAutomatically.
  ///
  /// In en, this message translates to:
  /// **'+91 is added automatically'**
  String get ui91IsAddedAutomatically;

  /// No description provided for @uiContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get uiContact;

  /// No description provided for @uiUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get uiUpdate;

  /// No description provided for @uiAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get uiAge;

  /// No description provided for @uiGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get uiGender;

  /// No description provided for @uiPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get uiPhoneNumber;

  /// No description provided for @uiPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get uiPhone;

  /// No description provided for @uiReassign.
  ///
  /// In en, this message translates to:
  /// **'Reassign'**
  String get uiReassign;

  /// No description provided for @uiLogout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get uiLogout;

  /// No description provided for @uiStatusValue1.
  ///
  /// In en, this message translates to:
  /// **'Status {value1}'**
  String uiStatusValue1(Object value1);

  /// No description provided for @uiSupportedUntilValue1.
  ///
  /// In en, this message translates to:
  /// **'Supported until {value1}'**
  String uiSupportedUntilValue1(Object value1);

  /// No description provided for @uiNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get uiNotifications;

  /// No description provided for @uiEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get uiEdit;

  /// No description provided for @uiSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get uiSaveChanges;

  /// No description provided for @uiReportFile.
  ///
  /// In en, this message translates to:
  /// **'Report File'**
  String get uiReportFile;

  /// No description provided for @uiClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get uiClose;

  /// No description provided for @uiZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get uiZoomOut;

  /// No description provided for @uiZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get uiZoomIn;

  /// No description provided for @uiOpenExternally.
  ///
  /// In en, this message translates to:
  /// **'Open externally'**
  String get uiOpenExternally;

  /// No description provided for @uiThisReportLinkIsInvalidOrExpired.
  ///
  /// In en, this message translates to:
  /// **'This report link is invalid or expired.'**
  String get uiThisReportLinkIsInvalidOrExpired;

  /// No description provided for @uiCouldNotLoadThisPdfInTheAppTheLinkMay.
  ///
  /// In en, this message translates to:
  /// **'Could not load this PDF in the app. The link may have expired, or the file is unavailable.'**
  String get uiCouldNotLoadThisPdfInTheAppTheLinkMay;

  /// No description provided for @uiCouldNotLoadThisImageInTheAppTheLinkMa.
  ///
  /// In en, this message translates to:
  /// **'Could not load this image in the app. The link may have expired, or the file is unavailable.'**
  String get uiCouldNotLoadThisImageInTheAppTheLinkMa;

  /// No description provided for @uiFailedToLoadImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image.'**
  String get uiFailedToLoadImage;

  /// No description provided for @uiRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get uiRetry;

  /// No description provided for @uiAreYouSureYouWantToLogout.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to logout?'**
  String get uiAreYouSureYouWantToLogout;

  /// No description provided for @uiViewPdf.
  ///
  /// In en, this message translates to:
  /// **'VIEW PDF'**
  String get uiViewPdf;

  /// No description provided for @uiReviewReport.
  ///
  /// In en, this message translates to:
  /// **'REVIEW REPORT'**
  String get uiReviewReport;

  /// No description provided for @uiHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get uiHome;

  /// No description provided for @uiAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get uiAdd;

  /// No description provided for @uiReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get uiReports;

  /// No description provided for @uiProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get uiProfile;

  /// No description provided for @uiPatients.
  ///
  /// In en, this message translates to:
  /// **'Patients'**
  String get uiPatients;

  /// No description provided for @uiProfileInformation.
  ///
  /// In en, this message translates to:
  /// **'Profile Information'**
  String get uiProfileInformation;

  /// No description provided for @uiName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get uiName;

  /// No description provided for @uiEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get uiEditProfile;

  /// No description provided for @uiNameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get uiNameIsRequired;

  /// No description provided for @uiViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get uiViewDetails;

  /// No description provided for @uiView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get uiView;

  /// No description provided for @uiUpdateInr.
  ///
  /// In en, this message translates to:
  /// **'Update INR'**
  String get uiUpdateInr;

  /// No description provided for @uiDosage.
  ///
  /// In en, this message translates to:
  /// **'Dosage'**
  String get uiDosage;

  /// No description provided for @uiNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get uiNotes;

  /// No description provided for @uiTherapyDrug.
  ///
  /// In en, this message translates to:
  /// **'Therapy Drug'**
  String get uiTherapyDrug;

  /// No description provided for @uiPersonalDetails.
  ///
  /// In en, this message translates to:
  /// **'Personal Details'**
  String get uiPersonalDetails;

  /// No description provided for @uiCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Caregiver'**
  String get uiCaregiver;

  /// No description provided for @uiKinName.
  ///
  /// In en, this message translates to:
  /// **'Kin Name'**
  String get uiKinName;

  /// No description provided for @uiKinPhone.
  ///
  /// In en, this message translates to:
  /// **'Kin Phone'**
  String get uiKinPhone;

  /// No description provided for @uiTherapyDetails.
  ///
  /// In en, this message translates to:
  /// **'Therapy Details'**
  String get uiTherapyDetails;

  /// No description provided for @uiStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get uiStartDate;

  /// No description provided for @uiNextReview.
  ///
  /// In en, this message translates to:
  /// **'Next Review'**
  String get uiNextReview;

  /// No description provided for @uiUpdateProfile.
  ///
  /// In en, this message translates to:
  /// **'Update Profile'**
  String get uiUpdateProfile;

  /// No description provided for @uiChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get uiChangePassword;

  /// No description provided for @uiKeepYourMedicalAndContactInformationCurren.
  ///
  /// In en, this message translates to:
  /// **'Keep your medical and contact information current'**
  String get uiKeepYourMedicalAndContactInformationCurren;

  /// No description provided for @uiNextOfKinName.
  ///
  /// In en, this message translates to:
  /// **'Next of Kin Name'**
  String get uiNextOfKinName;

  /// No description provided for @uiKinPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Kin Phone Number'**
  String get uiKinPhoneNumber;

  /// No description provided for @uiUseA10DigitIndianNumber.
  ///
  /// In en, this message translates to:
  /// **'Use a 10-digit Indian number'**
  String get uiUseA10DigitIndianNumber;

  /// No description provided for @uiStartDateDdMmYyyy.
  ///
  /// In en, this message translates to:
  /// **'Start Date (DD-MM-YYYY)'**
  String get uiStartDateDdMmYyyy;

  /// No description provided for @uiManagedByYourDoctorNotEditableHere.
  ///
  /// In en, this message translates to:
  /// **'Managed by your doctor — not editable here'**
  String get uiManagedByYourDoctorNotEditableHere;

  /// No description provided for @uiAuthenticatorCode.
  ///
  /// In en, this message translates to:
  /// **'Authenticator code'**
  String get uiAuthenticatorCode;

  /// No description provided for @uiDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get uiDashboard;

  /// No description provided for @uiAddPatient.
  ///
  /// In en, this message translates to:
  /// **'Add Patient'**
  String get uiAddPatient;

  /// No description provided for @uiCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get uiCurrentPassword;

  /// No description provided for @uiAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get uiAction;

  /// No description provided for @uiAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get uiAll;

  /// No description provided for @uiSelectPatient.
  ///
  /// In en, this message translates to:
  /// **'Select Patient'**
  String get uiSelectPatient;

  /// No description provided for @uiPatientAccountCreated.
  ///
  /// In en, this message translates to:
  /// **'Patient account created'**
  String get uiPatientAccountCreated;

  /// No description provided for @uiShareThisOneTimePasswordWithThePatientTh.
  ///
  /// In en, this message translates to:
  /// **'Share this one-time password with the patient through an approved secure channel. It will not be shown again.'**
  String get uiShareThisOneTimePasswordWithThePatientTh;

  /// No description provided for @uiTemporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get uiTemporaryPassword;

  /// No description provided for @uiIHaveRecordedItSecurely.
  ///
  /// In en, this message translates to:
  /// **'I have recorded it securely'**
  String get uiIHaveRecordedItSecurely;

  /// No description provided for @uiTherapyStartDate.
  ///
  /// In en, this message translates to:
  /// **'Therapy Start Date'**
  String get uiTherapyStartDate;

  /// No description provided for @uiKinContact.
  ///
  /// In en, this message translates to:
  /// **'Kin Contact'**
  String get uiKinContact;

  /// No description provided for @uiMedicalHistory.
  ///
  /// In en, this message translates to:
  /// **'Medical History'**
  String get uiMedicalHistory;

  /// No description provided for @uiAddMedicalHistory.
  ///
  /// In en, this message translates to:
  /// **'+ Add Medical History'**
  String get uiAddMedicalHistory;

  /// No description provided for @uiValue1IsRequired.
  ///
  /// In en, this message translates to:
  /// **'{value1} is required'**
  String uiValue1IsRequired(Object value1);

  /// No description provided for @uiValue1MustBeAValidNumber.
  ///
  /// In en, this message translates to:
  /// **'{value1} must be a valid number'**
  String uiValue1MustBeAValidNumber(Object value1);

  /// No description provided for @uiValue1MustBeAWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'{value1} must be a whole number'**
  String uiValue1MustBeAWholeNumber(Object value1);

  /// No description provided for @uiValue1MustBeGreaterThanValue2.
  ///
  /// In en, this message translates to:
  /// **'{value1} must be greater than {value2}'**
  String uiValue1MustBeGreaterThanValue2(Object value1, Object value2);

  /// No description provided for @uiValue1MustBeAtLeastValue2.
  ///
  /// In en, this message translates to:
  /// **'{value1} must be at least {value2}'**
  String uiValue1MustBeAtLeastValue2(Object value1, Object value2);

  /// No description provided for @uiValue1MustNotExceedValue2.
  ///
  /// In en, this message translates to:
  /// **'{value1} must not exceed {value2}'**
  String uiValue1MustNotExceedValue2(Object value1, Object value2);

  /// No description provided for @uiValue1MustBeGreaterThanTargetInrMin.
  ///
  /// In en, this message translates to:
  /// **'{value1} must be greater than Target INR Min'**
  String uiValue1MustBeGreaterThanTargetInrMin(Object value1);

  /// No description provided for @uiSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get uiSelect;

  /// No description provided for @uiValue1DoseIsRequired.
  ///
  /// In en, this message translates to:
  /// **'{value1} dose is required'**
  String uiValue1DoseIsRequired(Object value1);

  /// No description provided for @uiValue1DoseMustBeNumeric.
  ///
  /// In en, this message translates to:
  /// **'{value1} dose must be numeric'**
  String uiValue1DoseMustBeNumeric(Object value1);

  /// No description provided for @uiValue1DoseMustBeGreaterThan0.
  ///
  /// In en, this message translates to:
  /// **'{value1} dose must be greater than 0'**
  String uiValue1DoseMustBeGreaterThan0(Object value1);

  /// No description provided for @uiMg.
  ///
  /// In en, this message translates to:
  /// **'mg'**
  String get uiMg;

  /// No description provided for @uiPatientOverview.
  ///
  /// In en, this message translates to:
  /// **'Patient Overview'**
  String get uiPatientOverview;

  /// No description provided for @uiNeedsAttentionValue1.
  ///
  /// In en, this message translates to:
  /// **'Needs attention ({value1})'**
  String uiNeedsAttentionValue1(Object value1);

  /// No description provided for @uiAllPatientsValue1.
  ///
  /// In en, this message translates to:
  /// **'All patients ({value1})'**
  String uiAllPatientsValue1(Object value1);

  /// No description provided for @uiRefreshPatientOverview.
  ///
  /// In en, this message translates to:
  /// **'Refresh patient overview'**
  String get uiRefreshPatientOverview;

  /// No description provided for @uiShowingTheLastLoadedPatientDataRefreshFai.
  ///
  /// In en, this message translates to:
  /// **'Showing the last loaded patient data. Refresh failed; use Retry above.'**
  String get uiShowingTheLastLoadedPatientDataRefreshFai;

  /// No description provided for @uiSearchValue1PatientsByNameOrOpNumber.
  ///
  /// In en, this message translates to:
  /// **'Search {value1} patients by name or OP number'**
  String uiSearchValue1PatientsByNameOrOpNumber(Object value1);

  /// No description provided for @uiCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get uiCards;

  /// No description provided for @uiTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get uiTable;

  /// No description provided for @uiCouldNotLoadProfile.
  ///
  /// In en, this message translates to:
  /// **'Could not load profile'**
  String get uiCouldNotLoadProfile;

  /// No description provided for @uiSearchByNameOrOpNumber.
  ///
  /// In en, this message translates to:
  /// **'Search by name or OP number...'**
  String get uiSearchByNameOrOpNumber;

  /// No description provided for @uiPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get uiPrevious;

  /// No description provided for @uiNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get uiNext;

  /// No description provided for @uiReviewPatientReports.
  ///
  /// In en, this message translates to:
  /// **'Review patient reports'**
  String get uiReviewPatientReports;

  /// No description provided for @uiOpValue1.
  ///
  /// In en, this message translates to:
  /// **'OP #{value1}'**
  String uiOpValue1(Object value1);

  /// No description provided for @uiValue1Yrs.
  ///
  /// In en, this message translates to:
  /// **'{value1} yrs'**
  String uiValue1Yrs(Object value1);

  /// No description provided for @uiQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get uiQuickActions;

  /// No description provided for @uiUpdateReview.
  ///
  /// In en, this message translates to:
  /// **'Update Review'**
  String get uiUpdateReview;

  /// No description provided for @uiUpdateNextReviewDate.
  ///
  /// In en, this message translates to:
  /// **'Update Next Review Date'**
  String get uiUpdateNextReviewDate;

  /// No description provided for @uiReassignPatient.
  ///
  /// In en, this message translates to:
  /// **'Reassign Patient'**
  String get uiReassignPatient;

  /// No description provided for @uiSelectADoctorToReassignThisPatient.
  ///
  /// In en, this message translates to:
  /// **'Select a doctor to reassign this patient:'**
  String get uiSelectADoctorToReassignThisPatient;

  /// No description provided for @uiNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get uiNotSet;

  /// No description provided for @uiMedicalConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Medical Configuration'**
  String get uiMedicalConfiguration;

  /// No description provided for @uiTargetInr.
  ///
  /// In en, this message translates to:
  /// **'Target INR'**
  String get uiTargetInr;

  /// No description provided for @uiWeeklyDosage.
  ///
  /// In en, this message translates to:
  /// **'Weekly Dosage'**
  String get uiWeeklyDosage;

  /// No description provided for @uiEditDosage.
  ///
  /// In en, this message translates to:
  /// **'Edit Dosage'**
  String get uiEditDosage;

  /// No description provided for @uiNextOfKin.
  ///
  /// In en, this message translates to:
  /// **'Next of Kin'**
  String get uiNextOfKin;

  /// No description provided for @uiNoNextOfKinInformationAvailable.
  ///
  /// In en, this message translates to:
  /// **'No next of kin information available'**
  String get uiNoNextOfKinInformationAvailable;

  /// No description provided for @uiRelation.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get uiRelation;

  /// No description provided for @uiNoMedicalHistoryRecorded.
  ///
  /// In en, this message translates to:
  /// **'No medical history recorded'**
  String get uiNoMedicalHistoryRecorded;

  /// No description provided for @uiSideEffects.
  ///
  /// In en, this message translates to:
  /// **'Side Effects'**
  String get uiSideEffects;

  /// No description provided for @uiIllness.
  ///
  /// In en, this message translates to:
  /// **'Illness'**
  String get uiIllness;

  /// No description provided for @uiLifestyle.
  ///
  /// In en, this message translates to:
  /// **'Lifestyle'**
  String get uiLifestyle;

  /// No description provided for @uiOtherMedications.
  ///
  /// In en, this message translates to:
  /// **'Other Medications'**
  String get uiOtherMedications;

  /// No description provided for @uiMonitoringLogs.
  ///
  /// In en, this message translates to:
  /// **'Monitoring Logs'**
  String get uiMonitoringLogs;

  /// No description provided for @uiNoMonitoringLogsReportedByThePatientYet.
  ///
  /// In en, this message translates to:
  /// **'No monitoring logs reported by the patient yet'**
  String get uiNoMonitoringLogsReportedByThePatientYet;

  /// No description provided for @uiSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get uiSomethingWentWrong;

  /// No description provided for @uiPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get uiPreviousMonth;

  /// No description provided for @uiNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get uiNextMonth;

  /// No description provided for @uiValue1TakenAndValue2NotRecorded.
  ///
  /// In en, this message translates to:
  /// **'{value1} taken and {value2} not recorded'**
  String uiValue1TakenAndValue2NotRecorded(Object value1, Object value2);

  /// No description provided for @uiReadTheReportAddNotesAndExplicitlyRecord.
  ///
  /// In en, this message translates to:
  /// **'Read the report, add notes, and explicitly record your review.'**
  String get uiReadTheReportAddNotesAndExplicitlyRecord;

  /// No description provided for @uiReviewNotes.
  ///
  /// In en, this message translates to:
  /// **'Review notes'**
  String get uiReviewNotes;

  /// No description provided for @uiClinicalObservationsAndInstructions.
  ///
  /// In en, this message translates to:
  /// **'Clinical observations and instructions'**
  String get uiClinicalObservationsAndInstructions;

  /// No description provided for @uiRecordReportReview.
  ///
  /// In en, this message translates to:
  /// **'Record report review'**
  String get uiRecordReportReview;

  /// No description provided for @uiConfirmsYouHaveReviewedThisReport.
  ///
  /// In en, this message translates to:
  /// **'Confirms you have reviewed this report'**
  String get uiConfirmsYouHaveReviewedThisReport;

  /// No description provided for @uiSaveReview.
  ///
  /// In en, this message translates to:
  /// **'Save review'**
  String get uiSaveReview;

  /// No description provided for @uiConfirmYourNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm your new password'**
  String get uiConfirmYourNewPassword;

  /// No description provided for @uiPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get uiPasswordsDoNotMatch;

  /// No description provided for @uiNewPasswordIsRequired.
  ///
  /// In en, this message translates to:
  /// **'New password is required'**
  String get uiNewPasswordIsRequired;

  /// No description provided for @uiNewPasswordMustDifferFromCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'New password must differ from current password'**
  String get uiNewPasswordMustDifferFromCurrentPassword;

  /// No description provided for @uiCurrentPasswordIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Current password is required'**
  String get uiCurrentPasswordIsRequired;

  /// No description provided for @uiNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get uiNewPassword;

  /// No description provided for @uiConfirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get uiConfirmNewPassword;

  /// No description provided for @uiUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get uiUsername;

  /// No description provided for @uiUsernameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Username is required'**
  String get uiUsernameIsRequired;

  /// No description provided for @uiPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get uiPassword;

  /// No description provided for @uiPasswordIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get uiPasswordIsRequired;

  /// No description provided for @uiMustBeAtLeast6Characters.
  ///
  /// In en, this message translates to:
  /// **'Must be at least 6 characters'**
  String get uiMustBeAtLeast6Characters;

  /// No description provided for @uiOtpCode.
  ///
  /// In en, this message translates to:
  /// **'OTP code'**
  String get uiOtpCode;

  /// No description provided for @uiOtpCodeIsRequired.
  ///
  /// In en, this message translates to:
  /// **'OTP code is required'**
  String get uiOtpCodeIsRequired;

  /// No description provided for @uiVerifyOtp.
  ///
  /// In en, this message translates to:
  /// **'VERIFY OTP'**
  String get uiVerifyOtp;

  /// No description provided for @uiBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get uiBack;

  /// No description provided for @uiAuthenticatorCodeIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Authenticator code is required'**
  String get uiAuthenticatorCodeIsRequired;

  /// No description provided for @uiEnterThe6DigitCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get uiEnterThe6DigitCode;

  /// No description provided for @uiLoadSetup.
  ///
  /// In en, this message translates to:
  /// **'LOAD SETUP'**
  String get uiLoadSetup;

  /// No description provided for @uiCopySetupKey.
  ///
  /// In en, this message translates to:
  /// **'Copy setup key'**
  String get uiCopySetupKey;

  /// No description provided for @uiActivateAndSignIn.
  ///
  /// In en, this message translates to:
  /// **'ACTIVATE AND SIGN IN'**
  String get uiActivateAndSignIn;

  /// No description provided for @uiUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get uiUpdating;

  /// No description provided for @uiMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get uiMarkAllRead;

  /// No description provided for @uiUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get uiUnread;

  /// No description provided for @uiTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get uiTotal;

  /// No description provided for @uiUnknownTime.
  ///
  /// In en, this message translates to:
  /// **'Unknown time'**
  String get uiUnknownTime;

  /// No description provided for @uiJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get uiJustNow;

  /// No description provided for @uiValue1MAgo.
  ///
  /// In en, this message translates to:
  /// **'{value1}m ago'**
  String uiValue1MAgo(Object value1);

  /// No description provided for @uiValue1HAgo.
  ///
  /// In en, this message translates to:
  /// **'{value1}h ago'**
  String uiValue1HAgo(Object value1);

  /// No description provided for @uiValue1DAgo.
  ///
  /// In en, this message translates to:
  /// **'{value1}d ago'**
  String uiValue1DAgo(Object value1);

  /// No description provided for @uiSmartHealthTracking.
  ///
  /// In en, this message translates to:
  /// **'Smart Health Tracking'**
  String get uiSmartHealthTracking;

  /// No description provided for @uiMonitorYourHealthVitalsAndInrLevelsWithP.
  ///
  /// In en, this message translates to:
  /// **'Monitor your health vitals and INR levels with precision and ease using our advanced tracking system.'**
  String get uiMonitorYourHealthVitalsAndInrLevelsWithP;

  /// No description provided for @uiTeamCollaboration.
  ///
  /// In en, this message translates to:
  /// **'Team Collaboration'**
  String get uiTeamCollaboration;

  /// No description provided for @uiWorkTogetherEfficientlyAndManageYourHealth.
  ///
  /// In en, this message translates to:
  /// **'Work together efficiently and manage your health journey in one centralized platform with doctors and caregivers.'**
  String get uiWorkTogetherEfficientlyAndManageYourHealth;

  /// No description provided for @uiRealTimeAlerts.
  ///
  /// In en, this message translates to:
  /// **'Real-time Alerts'**
  String get uiRealTimeAlerts;

  /// No description provided for @uiStayInformedWithInstantNotificationsForYou.
  ///
  /// In en, this message translates to:
  /// **'Stay informed with instant notifications for your dosage schedules and critical health report updates.'**
  String get uiStayInformedWithInstantNotificationsForYou;

  /// No description provided for @uiSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get uiSkip;

  /// No description provided for @uiNewDoctorUpdates.
  ///
  /// In en, this message translates to:
  /// **'New Doctor Updates'**
  String get uiNewDoctorUpdates;

  /// No description provided for @uiLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get uiLater;

  /// No description provided for @uiViewUpdates.
  ///
  /// In en, this message translates to:
  /// **'View Updates'**
  String get uiViewUpdates;

  /// No description provided for @uiDosageManagement.
  ///
  /// In en, this message translates to:
  /// **'Dosage Management'**
  String get uiDosageManagement;

  /// No description provided for @uiHealthReports.
  ///
  /// In en, this message translates to:
  /// **'Health Reports'**
  String get uiHealthReports;

  /// No description provided for @uiMyProfile.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get uiMyProfile;

  /// No description provided for @uiCheckAllThatApply.
  ///
  /// In en, this message translates to:
  /// **'Check all that apply:'**
  String get uiCheckAllThatApply;

  /// No description provided for @uiDescribeAnyOtherSideEffectsYouAreExperien.
  ///
  /// In en, this message translates to:
  /// **'Describe any other side effects you are experiencing'**
  String get uiDescribeAnyOtherSideEffectsYouAreExperien;

  /// No description provided for @uiEnterAdditionalDetails.
  ///
  /// In en, this message translates to:
  /// **'Enter additional details...'**
  String get uiEnterAdditionalDetails;

  /// No description provided for @uiSubmitReport.
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get uiSubmitReport;

  /// No description provided for @uiNextReviewDate.
  ///
  /// In en, this message translates to:
  /// **'Next Review Date'**
  String get uiNextReviewDate;

  /// No description provided for @uiLatestInr.
  ///
  /// In en, this message translates to:
  /// **'LATEST INR'**
  String get uiLatestInr;

  /// No description provided for @uiInstruction.
  ///
  /// In en, this message translates to:
  /// **'Instruction'**
  String get uiInstruction;

  /// No description provided for @uiNoSpecialInstructionsRecorded.
  ///
  /// In en, this message translates to:
  /// **'No special instructions recorded.'**
  String get uiNoSpecialInstructionsRecorded;

  /// No description provided for @uiInrHistoryTrend.
  ///
  /// In en, this message translates to:
  /// **'INR History Trend'**
  String get uiInrHistoryTrend;

  /// No description provided for @uiCurrentPrescription.
  ///
  /// In en, this message translates to:
  /// **'Current Prescription'**
  String get uiCurrentPrescription;

  /// No description provided for @uiDoseMg.
  ///
  /// In en, this message translates to:
  /// **'DOSE (MG)'**
  String get uiDoseMg;

  /// No description provided for @uiDoctorUpdates.
  ///
  /// In en, this message translates to:
  /// **'Doctor Updates'**
  String get uiDoctorUpdates;

  /// No description provided for @uiNoRecentDoctorChanges.
  ///
  /// In en, this message translates to:
  /// **'No recent doctor changes.'**
  String get uiNoRecentDoctorChanges;

  /// No description provided for @uiViewDosageCalendar.
  ///
  /// In en, this message translates to:
  /// **'View Dosage Calendar'**
  String get uiViewDosageCalendar;

  /// No description provided for @uiMissedDoses.
  ///
  /// In en, this message translates to:
  /// **'Missed Doses'**
  String get uiMissedDoses;

  /// No description provided for @uiMissedDosesFromTheLast7DaysTapADateTo.
  ///
  /// In en, this message translates to:
  /// **'Missed doses from the last 7 days.\nTap a date to mark it as taken.'**
  String get uiMissedDosesFromTheLast7DaysTapADateTo;

  /// No description provided for @uiAreYouSureYouWantToMarkThisDoseAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to mark this dose as taken?'**
  String get uiAreYouSureYouWantToMarkThisDoseAsTaken;

  /// No description provided for @uiConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get uiConfirm;

  /// No description provided for @uiInrValue.
  ///
  /// In en, this message translates to:
  /// **'INR Value :'**
  String get uiInrValue;

  /// No description provided for @uiDateOfTest.
  ///
  /// In en, this message translates to:
  /// **'Date of Test :'**
  String get uiDateOfTest;

  /// No description provided for @uiUploadDocument.
  ///
  /// In en, this message translates to:
  /// **'Upload Document:'**
  String get uiUploadDocument;

  /// No description provided for @uiSubmitInrReport.
  ///
  /// In en, this message translates to:
  /// **'Submit INR Report'**
  String get uiSubmitInrReport;

  /// No description provided for @uiCouldNotLoadReports.
  ///
  /// In en, this message translates to:
  /// **'Could not load reports'**
  String get uiCouldNotLoadReports;

  /// No description provided for @uiNoReportsYet.
  ///
  /// In en, this message translates to:
  /// **'No reports yet'**
  String get uiNoReportsYet;

  /// No description provided for @uiYourSubmittedReportsWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Your submitted reports will appear here'**
  String get uiYourSubmittedReportsWillAppearHere;

  /// No description provided for @uiPreviousReports.
  ///
  /// In en, this message translates to:
  /// **'Previous Reports'**
  String get uiPreviousReports;

  /// No description provided for @uiDoctorSFeedback.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s Feedback'**
  String get uiDoctorSFeedback;

  /// No description provided for @uiViewReport.
  ///
  /// In en, this message translates to:
  /// **'View Report'**
  String get uiViewReport;

  /// No description provided for @uiPleaseEnterInrValue.
  ///
  /// In en, this message translates to:
  /// **'Please enter INR value'**
  String get uiPleaseEnterInrValue;

  /// No description provided for @uiPleaseEnterAValidNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid number'**
  String get uiPleaseEnterAValidNumber;

  /// No description provided for @uiInrValueMustBeBetween0And20.
  ///
  /// In en, this message translates to:
  /// **'INR value must be between 0 and 20'**
  String get uiInrValueMustBeBetween0And20;

  /// No description provided for @uiUpdatesFromYourCareTeam.
  ///
  /// In en, this message translates to:
  /// **'Updates from your care team.'**
  String get uiUpdatesFromYourCareTeam;

  /// No description provided for @uiBackToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get uiBackToLogin;

  /// No description provided for @uiCheckTheDetails.
  ///
  /// In en, this message translates to:
  /// **'Check the details'**
  String get uiCheckTheDetails;

  /// No description provided for @uiSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get uiSessionExpired;

  /// No description provided for @uiAccessNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Access not allowed'**
  String get uiAccessNotAllowed;

  /// No description provided for @uiThisServiceIsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This service is unavailable'**
  String get uiThisServiceIsUnavailable;

  /// No description provided for @uiAccountTemporarilyLocked.
  ///
  /// In en, this message translates to:
  /// **'Account temporarily locked'**
  String get uiAccountTemporarilyLocked;

  /// No description provided for @uiThisSignInStepExpired.
  ///
  /// In en, this message translates to:
  /// **'This sign-in step expired'**
  String get uiThisSignInStepExpired;

  /// No description provided for @uiPleaseSlowDown.
  ///
  /// In en, this message translates to:
  /// **'Please slow down'**
  String get uiPleaseSlowDown;

  /// No description provided for @uiFileOrRequestTooLarge.
  ///
  /// In en, this message translates to:
  /// **'File or request too large'**
  String get uiFileOrRequestTooLarge;

  /// No description provided for @uiServerProblem.
  ///
  /// In en, this message translates to:
  /// **'Server problem'**
  String get uiServerProblem;

  /// No description provided for @uiUnexpectedServerResponse.
  ///
  /// In en, this message translates to:
  /// **'Unexpected server response'**
  String get uiUnexpectedServerResponse;

  /// No description provided for @uiAppUpdateNeeded.
  ///
  /// In en, this message translates to:
  /// **'App update needed'**
  String get uiAppUpdateNeeded;

  /// No description provided for @uiUnableToReachTheServerPleaseTryAgainInA.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the server. Please try again in a moment.'**
  String get uiUnableToReachTheServerPleaseTryAgainInA;

  /// No description provided for @uiServerConfigurationErrorPleaseContactSuppor.
  ///
  /// In en, this message translates to:
  /// **'Server configuration error. Please contact support.'**
  String get uiServerConfigurationErrorPleaseContactSuppor;

  /// No description provided for @uiOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get uiOk;

  /// No description provided for @uiLogin.
  ///
  /// In en, this message translates to:
  /// **'LOGIN'**
  String get uiLogin;

  /// No description provided for @uiVerify.
  ///
  /// In en, this message translates to:
  /// **'VERIFY'**
  String get uiVerify;

  /// No description provided for @uiDay.
  ///
  /// In en, this message translates to:
  /// **'DAY'**
  String get uiDay;

  /// No description provided for @uiNotificationPushMessage.
  ///
  /// In en, this message translates to:
  /// **'You have a new VitaLink update'**
  String get uiNotificationPushMessage;

  /// No description provided for @uiNotificationDosageTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for your medication'**
  String get uiNotificationDosageTitle;

  /// No description provided for @uiNotificationDosageMessage.
  ///
  /// In en, this message translates to:
  /// **'Take your {drugName} dose - {dose}mg today.'**
  String uiNotificationDosageMessage(Object dose, Object drugName);

  /// No description provided for @uiNotificationInrTitle.
  ///
  /// In en, this message translates to:
  /// **'INR test due'**
  String get uiNotificationInrTitle;

  /// No description provided for @uiNotificationInrMessage.
  ///
  /// In en, this message translates to:
  /// **'Please submit your INR test result so your care team can review it.'**
  String get uiNotificationInrMessage;

  /// No description provided for @uiNotificationReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review appointment approaching'**
  String get uiNotificationReviewTitle;

  /// No description provided for @uiNotificationReviewMessage.
  ///
  /// In en, this message translates to:
  /// **'Your next care review is scheduled for {date}.'**
  String uiNotificationReviewMessage(Object date);

  /// No description provided for @uiNotificationMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'Medication doses need attention'**
  String get uiNotificationMissedTitle;

  /// No description provided for @uiNotificationMissedPatient.
  ///
  /// In en, this message translates to:
  /// **'You have missed {count} scheduled doses in the last {days} days.'**
  String uiNotificationMissedPatient(Object count, Object days);

  /// No description provided for @uiNotificationMissedDoctor.
  ///
  /// In en, this message translates to:
  /// **'A patient on your roster has missed {count} scheduled doses in the last {days} days.'**
  String uiNotificationMissedDoctor(Object count, Object days);

  /// No description provided for @uiNotificationDosageupdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Dosage updated'**
  String get uiNotificationDosageupdatedTitle;

  /// No description provided for @uiNotificationDosageupdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your weekly dosage plan was updated by your doctor.'**
  String get uiNotificationDosageupdatedMessage;

  /// No description provided for @uiNotificationReportupdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Doctor note added'**
  String get uiNotificationReportupdatedTitle;

  /// No description provided for @uiNotificationReportupdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your doctor added notes to your INR report.'**
  String get uiNotificationReportupdatedMessage;

  /// No description provided for @uiNotificationReviewupdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Next review updated'**
  String get uiNotificationReviewupdatedTitle;

  /// No description provided for @uiNotificationReviewupdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your next review date was updated to {date}.'**
  String uiNotificationReviewupdatedMessage(Object date);

  /// No description provided for @uiNotificationInstructionsupdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Instructions updated'**
  String get uiNotificationInstructionsupdatedTitle;

  /// No description provided for @uiNotificationInstructionsupdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your doctor updated your care instructions.'**
  String get uiNotificationInstructionsupdatedMessage;

  /// No description provided for @uiNotificationReassignedTitle.
  ///
  /// In en, this message translates to:
  /// **'Doctor assignment changed'**
  String get uiNotificationReassignedTitle;

  /// No description provided for @uiNotificationReassignedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your care has been reassigned to {doctor}.'**
  String uiNotificationReassignedMessage(Object doctor);

  /// No description provided for @uiErrorValue1.
  ///
  /// In en, this message translates to:
  /// **'Error: {value1}'**
  String uiErrorValue1(Object value1);

  /// No description provided for @uiPatientReassignedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Patient reassigned successfully'**
  String get uiPatientReassignedSuccessfully;

  /// No description provided for @uiTryAgainInValue1.
  ///
  /// In en, this message translates to:
  /// **'Try again in {value1}.'**
  String uiTryAgainInValue1(Object value1);

  /// No description provided for @uiNoDosagePrescribed.
  ///
  /// In en, this message translates to:
  /// **'No dosage prescribed'**
  String get uiNoDosagePrescribed;

  /// No description provided for @uiValue1Mg.
  ///
  /// In en, this message translates to:
  /// **'{value1} mg'**
  String uiValue1Mg(Object value1);

  /// No description provided for @uiCannotOpenThisFileExternally.
  ///
  /// In en, this message translates to:
  /// **'Cannot open this file externally'**
  String get uiCannotOpenThisFileExternally;

  /// No description provided for @uiErrorOpeningFileValue1.
  ///
  /// In en, this message translates to:
  /// **'Error opening file: {value1}'**
  String uiErrorOpeningFileValue1(Object value1);

  /// No description provided for @uiPdfReport.
  ///
  /// In en, this message translates to:
  /// **'PDF Report'**
  String get uiPdfReport;

  /// No description provided for @uiFilePreview.
  ///
  /// In en, this message translates to:
  /// **'File Preview'**
  String get uiFilePreview;

  /// No description provided for @uiLoadingPdf.
  ///
  /// In en, this message translates to:
  /// **'Loading PDF…'**
  String get uiLoadingPdf;

  /// No description provided for @uiLoadingPdfValue1.
  ///
  /// In en, this message translates to:
  /// **'Loading PDF… {value1}%'**
  String uiLoadingPdfValue1(Object value1);

  /// No description provided for @uiNoInrReports.
  ///
  /// In en, this message translates to:
  /// **'No INR Reports'**
  String get uiNoInrReports;

  /// No description provided for @uiNoInrTestResultsHaveBeenRecordedYetForT.
  ///
  /// In en, this message translates to:
  /// **'No INR test results have been recorded yet for this patient.'**
  String get uiNoInrTestResultsHaveBeenRecordedYetForT;

  /// No description provided for @uiNoFileUrlAvailable.
  ///
  /// In en, this message translates to:
  /// **'No file URL available'**
  String get uiNoFileUrlAvailable;

  /// No description provided for @uiInvalidUrlFormatValue1.
  ///
  /// In en, this message translates to:
  /// **'Invalid URL format: {value1}'**
  String uiInvalidUrlFormatValue1(Object value1);

  /// No description provided for @uiInrValue1.
  ///
  /// In en, this message translates to:
  /// **'INR {value1}'**
  String uiInrValue1(Object value1);

  /// No description provided for @uiClinicalNotes.
  ///
  /// In en, this message translates to:
  /// **'CLINICAL NOTES'**
  String get uiClinicalNotes;

  /// No description provided for @uiProfileUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully'**
  String get uiProfileUpdatedSuccessfully;

  /// No description provided for @uiUpdateYourProfileInformation.
  ///
  /// In en, this message translates to:
  /// **'Update your profile information'**
  String get uiUpdateYourProfileInformation;

  /// No description provided for @uiPatientName.
  ///
  /// In en, this message translates to:
  /// **'Patient Name'**
  String get uiPatientName;

  /// No description provided for @uiSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get uiSignOut;

  /// No description provided for @uiFailedValue1.
  ///
  /// In en, this message translates to:
  /// **'Failed: {value1}'**
  String uiFailedValue1(Object value1);

  /// No description provided for @uiWelcomeValue1.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {value1}'**
  String uiWelcomeValue1(Object value1);

  /// No description provided for @uiOp.
  ///
  /// In en, this message translates to:
  /// **'OP #'**
  String get uiOp;

  /// No description provided for @uiAttention.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get uiAttention;

  /// No description provided for @uiNoPatientsMatchThisViewTryAllPatientsOr.
  ///
  /// In en, this message translates to:
  /// **'No patients match this view. Try All patients or clear your search.'**
  String get uiNoPatientsMatchThisViewTryAllPatientsOr;

  /// No description provided for @uiOpValue1Alt.
  ///
  /// In en, this message translates to:
  /// **'OP #: {value1}'**
  String uiOpValue1Alt(Object value1);

  /// No description provided for @uiPatientReports.
  ///
  /// In en, this message translates to:
  /// **'Patient Reports'**
  String get uiPatientReports;

  /// No description provided for @uiSelectPatientToViewReports.
  ///
  /// In en, this message translates to:
  /// **'Select patient to view reports'**
  String get uiSelectPatientToViewReports;

  /// No description provided for @uiNoPatientSelected.
  ///
  /// In en, this message translates to:
  /// **'No Patient Selected'**
  String get uiNoPatientSelected;

  /// No description provided for @uiPleaseSelectAPatientFromTheDropdownAbove.
  ///
  /// In en, this message translates to:
  /// **'Please select a patient from the dropdown above to view their INR report history.'**
  String get uiPleaseSelectAPatientFromTheDropdownAbove;

  /// No description provided for @uiPullDownToRefreshAfterAPatientUploadsAN.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh after a patient uploads a new INR report.'**
  String get uiPullDownToRefreshAfterAPatientUploadsAN;

  /// No description provided for @uiReportReviewSaved.
  ///
  /// In en, this message translates to:
  /// **'Report review saved'**
  String get uiReportReviewSaved;

  /// No description provided for @uiValue1OpValue2.
  ///
  /// In en, this message translates to:
  /// **'{value1}  ·  OP #{value2}'**
  String uiValue1OpValue2(Object value1, Object value2);

  /// No description provided for @uiTapToSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap to select'**
  String get uiTapToSelect;

  /// No description provided for @uiOpLoginIdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'OP/Login ID unavailable'**
  String get uiOpLoginIdUnavailable;

  /// No description provided for @uiInrReports.
  ///
  /// In en, this message translates to:
  /// **'INR Reports'**
  String get uiInrReports;

  /// No description provided for @uiPatientDetails.
  ///
  /// In en, this message translates to:
  /// **'Patient Details'**
  String get uiPatientDetails;

  /// No description provided for @uiInvalidPatient.
  ///
  /// In en, this message translates to:
  /// **'Invalid patient'**
  String get uiInvalidPatient;

  /// No description provided for @uiPatientNotFound.
  ///
  /// In en, this message translates to:
  /// **'Patient not found'**
  String get uiPatientNotFound;

  /// No description provided for @uiSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select Date'**
  String get uiSelectDate;

  /// No description provided for @uiReviewDateUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Review date updated successfully'**
  String get uiReviewDateUpdatedSuccessfully;

  /// No description provided for @uiIdValue1.
  ///
  /// In en, this message translates to:
  /// **'ID: {value1}'**
  String uiIdValue1(Object value1);

  /// No description provided for @uiInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get uiInstructions;

  /// No description provided for @uiDosageUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Dosage updated successfully'**
  String get uiDosageUpdatedSuccessfully;

  /// No description provided for @uiUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get uiUnknown;

  /// No description provided for @uiDurationValue1Value2.
  ///
  /// In en, this message translates to:
  /// **'Duration: {value1} {value2}'**
  String uiDurationValue1Value2(Object value1, Object value2);

  /// No description provided for @uiDoseHistoryUnavailableRefreshThePatientRec.
  ///
  /// In en, this message translates to:
  /// **'Dose history unavailable. Refresh the patient record to try again.'**
  String get uiDoseHistoryUnavailableRefreshThePatientRec;

  /// No description provided for @uiDoseHistory.
  ///
  /// In en, this message translates to:
  /// **'Dose history'**
  String get uiDoseHistory;

  /// No description provided for @uiDoseRecordingByDayValue1.
  ///
  /// In en, this message translates to:
  /// **'Dose recording by day • {value1}'**
  String uiDoseRecordingByDayValue1(Object value1);

  /// No description provided for @uiMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get uiMonth;

  /// No description provided for @uiLastValue1Days.
  ///
  /// In en, this message translates to:
  /// **'Last {value1} days'**
  String uiLastValue1Days(Object value1);

  /// No description provided for @uiNoAttentionNeeded.
  ///
  /// In en, this message translates to:
  /// **'No attention needed'**
  String get uiNoAttentionNeeded;

  /// No description provided for @uiReviewReportAlt.
  ///
  /// In en, this message translates to:
  /// **'Review report'**
  String get uiReviewReportAlt;

  /// No description provided for @uiPasswordUpdatedPleaseSignInWithYourNewPa.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Please sign in with your new password.'**
  String get uiPasswordUpdatedPleaseSignInWithYourNewPa;

  /// No description provided for @uiSetANewPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get uiSetANewPassword;

  /// No description provided for @uiForSecurityReplaceYourTemporaryPasswordBef.
  ///
  /// In en, this message translates to:
  /// **'For security, replace your temporary password before using VitaLink. After saving, you will need to sign in again.'**
  String get uiForSecurityReplaceYourTemporaryPasswordBef;

  /// No description provided for @uiChooseAStrongPasswordAfterSavingAllSessio.
  ///
  /// In en, this message translates to:
  /// **'Choose a strong password. After saving, all sessions end and you must sign in again.'**
  String get uiChooseAStrongPasswordAfterSavingAllSessio;

  /// No description provided for @uiSaveAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Save and continue'**
  String get uiSaveAndContinue;

  /// No description provided for @uiUpdatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get uiUpdatePassword;

  /// No description provided for @uiPleaseSetANewPasswordToContinue.
  ///
  /// In en, this message translates to:
  /// **'Please set a new password to continue'**
  String get uiPleaseSetANewPasswordToContinue;

  /// No description provided for @uiLoginSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Login successful'**
  String get uiLoginSuccessful;

  /// No description provided for @uiLoginFailedUnknownUserRoleFromServer.
  ///
  /// In en, this message translates to:
  /// **'Login failed: unknown user role from server'**
  String get uiLoginFailedUnknownUserRoleFromServer;

  /// No description provided for @uiOtpSentToValue1.
  ///
  /// In en, this message translates to:
  /// **'OTP sent to {value1}'**
  String uiOtpSentToValue1(Object value1);

  /// No description provided for @uiSetupKeyCopied.
  ///
  /// In en, this message translates to:
  /// **'Setup key copied.'**
  String get uiSetupKeyCopied;

  /// No description provided for @uiWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get uiWelcomeBack;

  /// No description provided for @uiForgotYourPasswordContactYourAdministrator.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password? Contact your administrator to reset it.'**
  String get uiForgotYourPasswordContactYourAdministrator;

  /// No description provided for @uiVerifyYourPhone.
  ///
  /// In en, this message translates to:
  /// **'Verify your phone'**
  String get uiVerifyYourPhone;

  /// No description provided for @uiEnterTheOtpSentToValue1.
  ///
  /// In en, this message translates to:
  /// **'Enter the OTP sent to {value1}.'**
  String uiEnterTheOtpSentToValue1(Object value1);

  /// No description provided for @uiValue1AttemptsRemaining.
  ///
  /// In en, this message translates to:
  /// **'{value1} attempts remaining'**
  String uiValue1AttemptsRemaining(Object value1);

  /// No description provided for @uiAuthenticatorVerification.
  ///
  /// In en, this message translates to:
  /// **'Authenticator verification'**
  String get uiAuthenticatorVerification;

  /// No description provided for @uiEnterThe6DigitCodeFromYourAuthenticatorA.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app.'**
  String get uiEnterThe6DigitCodeFromYourAuthenticatorA;

  /// No description provided for @uiSetUpAuthenticator.
  ///
  /// In en, this message translates to:
  /// **'Set up authenticator'**
  String get uiSetUpAuthenticator;

  /// No description provided for @uiYourAdministratorAccountRequiresAnAuthentic.
  ///
  /// In en, this message translates to:
  /// **'Your administrator account requires an authenticator app before you can sign in. Scan the QR code, then enter the 6-digit code.'**
  String get uiYourAdministratorAccountRequiresAnAuthentic;

  /// No description provided for @uiIfYouCannotScanTheCodeEnterThisSetupKey.
  ///
  /// In en, this message translates to:
  /// **'If you cannot scan the code, enter this setup key in your authenticator app.'**
  String get uiIfYouCannotScanTheCodeEnterThisSetupKey;

  /// No description provided for @uiNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get uiNotification;

  /// No description provided for @uiNew.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get uiNew;

  /// No description provided for @uiRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get uiRead;

  /// No description provided for @uiInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get uiInbox;

  /// No description provided for @uiYouHave1UnreadDoctorUpdate.
  ///
  /// In en, this message translates to:
  /// **'You have 1 unread doctor update.'**
  String get uiYouHave1UnreadDoctorUpdate;

  /// No description provided for @uiYouHaveValue1UnreadDoctorUpdates.
  ///
  /// In en, this message translates to:
  /// **'You have {value1} unread doctor updates.'**
  String uiYouHaveValue1UnreadDoctorUpdates(Object value1);

  /// No description provided for @uiSideEffectsReportedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Side effects reported successfully!'**
  String get uiSideEffectsReportedSuccessfully;

  /// No description provided for @uiReportSubmittedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Report submitted successfully!'**
  String get uiReportSubmittedSuccessfully;

  /// No description provided for @uiPleaseEnterADescription.
  ///
  /// In en, this message translates to:
  /// **'Please enter a description'**
  String get uiPleaseEnterADescription;

  /// No description provided for @uiPleaseSelectAtLeastOneSideEffectOrEnter.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one side effect or enter a description'**
  String get uiPleaseSelectAtLeastOneSideEffectOrEnter;

  /// No description provided for @uiGuestPatient.
  ///
  /// In en, this message translates to:
  /// **'Guest Patient'**
  String get uiGuestPatient;

  /// No description provided for @uiAgeValue1GenderValue2.
  ///
  /// In en, this message translates to:
  /// **'(Age: {value1}, Gender: {value2})'**
  String uiAgeValue1GenderValue2(Object value1, Object value2);

  /// No description provided for @uiValue1New.
  ///
  /// In en, this message translates to:
  /// **'{value1} new'**
  String uiValue1New(Object value1);

  /// No description provided for @uiDoctorUpdate.
  ///
  /// In en, this message translates to:
  /// **'Doctor update'**
  String get uiDoctorUpdate;

  /// No description provided for @uiInrValue1Alt.
  ///
  /// In en, this message translates to:
  /// **'INR: {value1}'**
  String uiInrValue1Alt(Object value1);

  /// No description provided for @uiDoseMarkedAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Dose marked as taken'**
  String get uiDoseMarkedAsTaken;

  /// No description provided for @uiNoMissedDosesInTheLast7Days.
  ///
  /// In en, this message translates to:
  /// **'No missed doses in the last 7 days'**
  String get uiNoMissedDosesInTheLast7Days;

  /// No description provided for @uiMarkDoseAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark Dose as Taken'**
  String get uiMarkDoseAsTaken;

  /// No description provided for @uiSelectAFile.
  ///
  /// In en, this message translates to:
  /// **'Select a file'**
  String get uiSelectAFile;

  /// No description provided for @uiNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs Attention'**
  String get uiNeedsAttention;

  /// No description provided for @uiNotificationChannelname.
  ///
  /// In en, this message translates to:
  /// **'VitaLink updates'**
  String get uiNotificationChannelname;

  /// No description provided for @uiNotificationPushTitle.
  ///
  /// In en, this message translates to:
  /// **'VitaLink update'**
  String get uiNotificationPushTitle;

  /// No description provided for @uiScreensDosagecalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Dosage Calendar'**
  String get uiScreensDosagecalendarTitle;

  /// No description provided for @uiDoctorTableMissingOp.
  ///
  /// In en, this message translates to:
  /// **'OP number missing'**
  String get uiDoctorTableMissingOp;

  /// No description provided for @uiInrTrendPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get uiInrTrendPeriod;

  /// No description provided for @uiInrTrendThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get uiInrTrendThisMonth;

  /// No description provided for @uiInrTrendSixMonths.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get uiInrTrendSixMonths;

  /// No description provided for @uiInrTrendYear.
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get uiInrTrendYear;

  /// No description provided for @uiInrTrendEmpty.
  ///
  /// In en, this message translates to:
  /// **'No INR results in this period.'**
  String get uiInrTrendEmpty;

  /// No description provided for @uiInrTrendRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}\nResults: {count}'**
  String uiInrTrendRange(Object count, Object end, Object start);

  /// No description provided for @pushNewInrReportSubmitted.
  ///
  /// In en, this message translates to:
  /// **'New INR report submitted'**
  String get pushNewInrReportSubmitted;

  /// No description provided for @pushPatientSubmittedAnInrOfValueOpenReportsToReviewAgainstTheirPrescribedT.
  ///
  /// In en, this message translates to:
  /// **'{patient} submitted an INR of {value}. Open Reports to review against their prescribed target.'**
  String
  pushPatientSubmittedAnInrOfValueOpenReportsToReviewAgainstTheirPrescribedT(
    Object patient,
    Object value,
  );

  /// No description provided for @pushAPatientCaseHasBeenReassignedToYourRoster.
  ///
  /// In en, this message translates to:
  /// **'A patient case has been reassigned to your roster.'**
  String get pushAPatientCaseHasBeenReassignedToYourRoster;

  /// No description provided for @pushPatientAssignedToYourRoster.
  ///
  /// In en, this message translates to:
  /// **'Patient assigned to your roster'**
  String get pushPatientAssignedToYourRoster;

  /// No description provided for @labelRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get labelRetry;

  /// No description provided for @labelDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get labelDismiss;

  /// No description provided for @labelPasswordHasExpiredChangeYourPasswordBeforeContinuing.
  ///
  /// In en, this message translates to:
  /// **'Password has expired. Change your password before continuing.'**
  String get labelPasswordHasExpiredChangeYourPasswordBeforeContinuing;

  /// No description provided for @labelPasswordChangeIsRequiredBeforeContinuing.
  ///
  /// In en, this message translates to:
  /// **'Password change is required before continuing.'**
  String get labelPasswordChangeIsRequiredBeforeContinuing;

  /// No description provided for @labelThisAppIsUsingAnOlderApiPathPleaseUpdateTheAppOrContactSupport.
  ///
  /// In en, this message translates to:
  /// **'This app is using an older API path. Please update the app or contact support.'**
  String
  get labelThisAppIsUsingAnOlderApiPathPleaseUpdateTheAppOrContactSupport;

  /// No description provided for @labelTheRequestHasInvalidOrMissingDetails.
  ///
  /// In en, this message translates to:
  /// **'The request has invalid or missing details.'**
  String get labelTheRequestHasInvalidOrMissingDetails;

  /// No description provided for @labelYourSessionHasExpiredPleaseSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get labelYourSessionHasExpiredPleaseSignInAgain;

  /// No description provided for @labelYouDoNotHaveAccessToThisAction.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this action.'**
  String get labelYouDoNotHaveAccessToThisAction;

  /// No description provided for @labelThisSignInStepExpiredReturnToLoginAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'This sign-in step expired. Return to login and try again.'**
  String get labelThisSignInStepExpiredReturnToLoginAndTryAgain;

  /// No description provided for @labelThisRecordChangedAfterYouOpenedItReviewTheLatestVersionAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'This record changed after you opened it. Review the latest version and try again.'**
  String
  get labelThisRecordChangedAfterYouOpenedItReviewTheLatestVersionAndTryAgain;

  /// No description provided for @labelThisScreenIsCallingAnApiRouteThatIsNotAvailablePleaseUpdateTheAppOrCon.
  ///
  /// In en, this message translates to:
  /// **'This screen is calling an API route that is not available. Please update the app or contact support.'**
  String
  get labelThisScreenIsCallingAnApiRouteThatIsNotAvailablePleaseUpdateTheAppOrCon;

  /// No description provided for @labelTheRequestedRecordOrServiceWasNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested record or service was not found.'**
  String get labelTheRequestedRecordOrServiceWasNotFound;

  /// No description provided for @labelTheSelectedFileOrRequestIsLargerThanAllowed.
  ///
  /// In en, this message translates to:
  /// **'The selected file or request is larger than allowed.'**
  String get labelTheSelectedFileOrRequestIsLargerThanAllowed;

  /// No description provided for @labelThisAccountIsTemporarilyLockedBecauseOfRepeatedFailedLoginAttemptsTryA.
  ///
  /// In en, this message translates to:
  /// **'This account is temporarily locked because of repeated failed login attempts. Try again later or contact an administrator.'**
  String
  get labelThisAccountIsTemporarilyLockedBecauseOfRepeatedFailedLoginAttemptsTryA;

  /// No description provided for @labelTooManyAttemptsPleaseWaitBeforeTryingAgain.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait before trying again.'**
  String get labelTooManyAttemptsPleaseWaitBeforeTryingAgain;

  /// No description provided for @labelTheServerCouldNotCompleteTheRequestPleaseTryAgainInAMoment.
  ///
  /// In en, this message translates to:
  /// **'The server could not complete the request. Please try again in a moment.'**
  String get labelTheServerCouldNotCompleteTheRequestPleaseTryAgainInAMoment;

  /// No description provided for @labelRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Request failed'**
  String get labelRequestFailed;

  /// No description provided for @labelUnableToReachTheServerCheckYourInternetConnectionAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the server. Check your internet connection and try again.'**
  String get labelUnableToReachTheServerCheckYourInternetConnectionAndTryAgain;

  /// No description provided for @labelUse8CharactersWithUpperLowerNumberAndSpecialCharacter.
  ///
  /// In en, this message translates to:
  /// **'Use 8+ characters with upper, lower, number, and special character'**
  String get labelUse8CharactersWithUpperLowerNumberAndSpecialCharacter;

  /// No description provided for @labelRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get labelRequired;

  /// No description provided for @labelPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get labelPhone;

  /// No description provided for @labelSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get labelSomethingWentWrong;

  /// No description provided for @labelPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please try again.'**
  String get labelPleaseTryAgain;

  /// No description provided for @labelMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get labelMon;

  /// No description provided for @labelTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get labelTue;

  /// No description provided for @labelWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get labelWed;

  /// No description provided for @labelThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get labelThu;

  /// No description provided for @labelFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get labelFri;

  /// No description provided for @labelSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get labelSat;

  /// No description provided for @labelSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get labelSun;

  /// No description provided for @labelEnterAValidPositiveDose0MgForValue1.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid positive dose (> 0 mg) for {value1}.'**
  String labelEnterAValidPositiveDose0MgForValue1(Object value1);

  /// No description provided for @labelEnableAtLeastOneDayWithAPositiveDose.
  ///
  /// In en, this message translates to:
  /// **'Enable at least one day with a positive dose.'**
  String get labelEnableAtLeastOneDayWithAPositiveDose;

  /// No description provided for @labelEnableValue1Dosage.
  ///
  /// In en, this message translates to:
  /// **'Enable {value1} dosage'**
  String labelEnableValue1Dosage(Object value1);

  /// No description provided for @labelTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get labelTaken;

  /// No description provided for @labelNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get labelNotRecorded;

  /// No description provided for @labelNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get labelNotScheduled;

  /// No description provided for @labelTodayPending.
  ///
  /// In en, this message translates to:
  /// **'Today pending'**
  String get labelTodayPending;

  /// No description provided for @labelUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get labelUpcoming;

  /// No description provided for @labelScheduleUnknown.
  ///
  /// In en, this message translates to:
  /// **'Schedule unknown'**
  String get labelScheduleUnknown;

  /// No description provided for @labelClinicTime.
  ///
  /// In en, this message translates to:
  /// **'Clinic time'**
  String get labelClinicTime;

  /// No description provided for @labelScheduledDaysToDate.
  ///
  /// In en, this message translates to:
  /// **'Scheduled days to date'**
  String get labelScheduledDaysToDate;

  /// No description provided for @labelErrorOpeningFileExternallyValue1.
  ///
  /// In en, this message translates to:
  /// **'Error opening file externally: {value1}'**
  String labelErrorOpeningFileExternallyValue1(Object value1);

  /// No description provided for @labelLoadingTimedOutAfter45Seconds.
  ///
  /// In en, this message translates to:
  /// **'Loading timed out after 45 seconds.'**
  String get labelLoadingTimedOutAfter45Seconds;

  /// No description provided for @labelLoggingOut.
  ///
  /// In en, this message translates to:
  /// **'Logging out...'**
  String get labelLoggingOut;

  /// No description provided for @labelReviewed.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get labelReviewed;

  /// No description provided for @labelAwaitingReview.
  ///
  /// In en, this message translates to:
  /// **'Awaiting review'**
  String get labelAwaitingReview;

  /// No description provided for @labelReviewStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Review status unknown'**
  String get labelReviewStatusUnknown;

  /// No description provided for @labelCriticalAttentionRequired.
  ///
  /// In en, this message translates to:
  /// **'CRITICAL ATTENTION REQUIRED'**
  String get labelCriticalAttentionRequired;

  /// No description provided for @labelBelowPatientTarget.
  ///
  /// In en, this message translates to:
  /// **'BELOW PATIENT TARGET'**
  String get labelBelowPatientTarget;

  /// No description provided for @labelAbovePatientTarget.
  ///
  /// In en, this message translates to:
  /// **'ABOVE PATIENT TARGET'**
  String get labelAbovePatientTarget;

  /// No description provided for @labelWithinPatientTarget.
  ///
  /// In en, this message translates to:
  /// **'WITHIN PATIENT TARGET'**
  String get labelWithinPatientTarget;

  /// No description provided for @labelStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'STATUS UNAVAILABLE'**
  String get labelStatusUnavailable;

  /// No description provided for @labelNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get labelNotSet;

  /// No description provided for @labelSelectAPatientFirstToViewTheirReports.
  ///
  /// In en, this message translates to:
  /// **'Select a patient first to view their reports.'**
  String get labelSelectAPatientFirstToViewTheirReports;

  /// No description provided for @labelSelectAPatientFirstToViewReports.
  ///
  /// In en, this message translates to:
  /// **'Select a patient first to view reports'**
  String get labelSelectAPatientFirstToViewReports;

  /// No description provided for @labelEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get labelEdit;

  /// No description provided for @labelAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get labelAccount;

  /// No description provided for @labelMarkMissedDoseForValue1AsTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark missed dose for {value1} as taken'**
  String labelMarkMissedDoseForValue1AsTaken(Object value1);

  /// No description provided for @labelTargetInr.
  ///
  /// In en, this message translates to:
  /// **'Target INR'**
  String get labelTargetInr;

  /// No description provided for @labelAssignedDoctor.
  ///
  /// In en, this message translates to:
  /// **'Assigned doctor'**
  String get labelAssignedDoctor;

  /// No description provided for @labelFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get labelFemale;

  /// No description provided for @labelMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get labelMale;

  /// No description provided for @labelOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get labelOther;

  /// No description provided for @labelDemographics.
  ///
  /// In en, this message translates to:
  /// **'Demographics'**
  String get labelDemographics;

  /// No description provided for @labelCaregiverKin.
  ///
  /// In en, this message translates to:
  /// **'Caregiver & kin'**
  String get labelCaregiverKin;

  /// No description provided for @labelNextOfKinCaregiverRelation.
  ///
  /// In en, this message translates to:
  /// **'Next of Kin / Caregiver Relation'**
  String get labelNextOfKinCaregiverRelation;

  /// No description provided for @labelTherapyConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Therapy configuration'**
  String get labelTherapyConfiguration;

  /// No description provided for @labelEnterAWholeNumberAgeBetween1And120.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole-number age between 1 and 120'**
  String get labelEnterAWholeNumberAgeBetween1And120;

  /// No description provided for @labelDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get labelDays;

  /// No description provided for @labelSelectTherapyStartDate.
  ///
  /// In en, this message translates to:
  /// **'Select therapy start date'**
  String get labelSelectTherapyStartDate;

  /// No description provided for @labelCopyPassword.
  ///
  /// In en, this message translates to:
  /// **'Copy password'**
  String get labelCopyPassword;

  /// No description provided for @labelTemporaryPasswordCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Temporary password copied to clipboard'**
  String get labelTemporaryPasswordCopiedToClipboard;

  /// No description provided for @labelPatientDetails.
  ///
  /// In en, this message translates to:
  /// **'Patient Details'**
  String get labelPatientDetails;

  /// No description provided for @labelName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get labelName;

  /// No description provided for @labelEnterPatientName.
  ///
  /// In en, this message translates to:
  /// **'Enter patient name'**
  String get labelEnterPatientName;

  /// No description provided for @labelOpNumber.
  ///
  /// In en, this message translates to:
  /// **'OP Number'**
  String get labelOpNumber;

  /// No description provided for @labelEnterOpNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter OP number'**
  String get labelEnterOpNumber;

  /// No description provided for @labelAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get labelAge;

  /// No description provided for @labelEnterPatientAge.
  ///
  /// In en, this message translates to:
  /// **'Enter patient age'**
  String get labelEnterPatientAge;

  /// No description provided for @labelGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get labelGender;

  /// No description provided for @labelTargetInrMin.
  ///
  /// In en, this message translates to:
  /// **'Target INR Min'**
  String get labelTargetInrMin;

  /// No description provided for @labelMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get labelMin;

  /// No description provided for @labelTargetInrMax.
  ///
  /// In en, this message translates to:
  /// **'Target INR Max'**
  String get labelTargetInrMax;

  /// No description provided for @labelMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get labelMax;

  /// No description provided for @labelTherapy.
  ///
  /// In en, this message translates to:
  /// **'Therapy'**
  String get labelTherapy;

  /// No description provided for @labelPrescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Prescription (Optional)'**
  String get labelPrescriptionOptional;

  /// No description provided for @labelContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get labelContact;

  /// No description provided for @label10DigitIndianNumber91Automatic.
  ///
  /// In en, this message translates to:
  /// **'10-digit Indian number (+91 automatic)'**
  String get label10DigitIndianNumber91Automatic;

  /// No description provided for @labelKinName.
  ///
  /// In en, this message translates to:
  /// **'Kin Name'**
  String get labelKinName;

  /// No description provided for @labelEnterKinName.
  ///
  /// In en, this message translates to:
  /// **'Enter Kin name'**
  String get labelEnterKinName;

  /// No description provided for @labelKinContact.
  ///
  /// In en, this message translates to:
  /// **'Kin Contact'**
  String get labelKinContact;

  /// No description provided for @label10DigitIndianNumber.
  ///
  /// In en, this message translates to:
  /// **'10-digit Indian number'**
  String get label10DigitIndianNumber;

  /// No description provided for @labelRemoveMedicalHistoryValue1.
  ///
  /// In en, this message translates to:
  /// **'Remove medical history {value1}'**
  String labelRemoveMedicalHistoryValue1(Object value1);

  /// No description provided for @labelDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis'**
  String get labelDiagnosis;

  /// No description provided for @labelEnterDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'Enter diagnosis'**
  String get labelEnterDiagnosis;

  /// No description provided for @labelDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get labelDuration;

  /// No description provided for @labelUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get labelUnit;

  /// No description provided for @labelWeeks.
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get labelWeeks;

  /// No description provided for @labelMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get labelMonths;

  /// No description provided for @labelYears.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get labelYears;

  /// No description provided for @labelCriticalAlert.
  ///
  /// In en, this message translates to:
  /// **'Critical alert'**
  String get labelCriticalAlert;

  /// No description provided for @labelSystemAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'System announcement'**
  String get labelSystemAnnouncement;

  /// No description provided for @labelYouHaveANewNotification.
  ///
  /// In en, this message translates to:
  /// **'You have a new notification.'**
  String get labelYouHaveANewNotification;

  /// No description provided for @labelShowingNeedsAttentionShowAllPatients.
  ///
  /// In en, this message translates to:
  /// **'Showing needs attention. Show all patients'**
  String get labelShowingNeedsAttentionShowAllPatients;

  /// No description provided for @labelShowingAllPatientsShowNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Showing all patients. Show needs attention'**
  String get labelShowingAllPatientsShowNeedsAttention;

  /// No description provided for @labelAttentionFilterActiveValue1.
  ///
  /// In en, this message translates to:
  /// **'Attention filter active ({value1})'**
  String labelAttentionFilterActiveValue1(Object value1);

  /// No description provided for @labelShowingAllPatientsValue1.
  ///
  /// In en, this message translates to:
  /// **'Showing all patients ({value1})'**
  String labelShowingAllPatientsValue1(Object value1);

  /// No description provided for @labelAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get labelAll;

  /// No description provided for @labelClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get labelClearSearch;

  /// No description provided for @labelNameOrOpNumber.
  ///
  /// In en, this message translates to:
  /// **'Name or OP number'**
  String get labelNameOrOpNumber;

  /// No description provided for @labelDateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Date unavailable'**
  String get labelDateUnavailable;

  /// No description provided for @labelCouldNotLoadPatientsList.
  ///
  /// In en, this message translates to:
  /// **'Could not load patients list.'**
  String get labelCouldNotLoadPatientsList;

  /// No description provided for @labelReviewedValue1.
  ///
  /// In en, this message translates to:
  /// **'Reviewed · {value1}'**
  String labelReviewedValue1(Object value1);

  /// No description provided for @labelAllPendingReportsReviewed.
  ///
  /// In en, this message translates to:
  /// **'All pending reports reviewed'**
  String get labelAllPendingReportsReviewed;

  /// No description provided for @label1OfValue1Pending.
  ///
  /// In en, this message translates to:
  /// **'1 of {value1} pending'**
  String label1OfValue1Pending(Object value1);

  /// No description provided for @labelNextPending.
  ///
  /// In en, this message translates to:
  /// **'Next pending'**
  String get labelNextPending;

  /// No description provided for @labelReportIdentifierIsMissingAndCannotBeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Report identifier is missing and cannot be updated.'**
  String get labelReportIdentifierIsMissingAndCannotBeUpdated;

  /// No description provided for @labelPatient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get labelPatient;

  /// No description provided for @labelNoPatientsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No patients available.'**
  String get labelNoPatientsAvailable;

  /// No description provided for @labelNoOtherDoctorsAreAvailableForReassignment.
  ///
  /// In en, this message translates to:
  /// **'No other doctors are available for reassignment.'**
  String get labelNoOtherDoctorsAreAvailableForReassignment;

  /// No description provided for @labelUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get labelUnknown;

  /// No description provided for @labelNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get labelNotSpecified;

  /// No description provided for @labelNoneReported.
  ///
  /// In en, this message translates to:
  /// **'None reported'**
  String get labelNoneReported;

  /// No description provided for @labelStable.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get labelStable;

  /// No description provided for @labelShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get labelShowPassword;

  /// No description provided for @labelHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get labelHidePassword;

  /// No description provided for @labelThisCodeHasExpiredReturnToLoginAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Return to login and try again.'**
  String get labelThisCodeHasExpiredReturnToLoginAndTryAgain;

  /// No description provided for @labelNoVerificationAttemptsRemaining.
  ///
  /// In en, this message translates to:
  /// **'No verification attempts remaining.'**
  String get labelNoVerificationAttemptsRemaining;

  /// No description provided for @labelThisVerificationStepExpiredReturnToLoginAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'This verification step expired. Return to login and try again.'**
  String get labelThisVerificationStepExpiredReturnToLoginAndTryAgain;

  /// No description provided for @labelResendLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Resend limit reached.'**
  String get labelResendLimitReached;

  /// No description provided for @labelPleaseWaitBeforeRequestingAnotherCode.
  ///
  /// In en, this message translates to:
  /// **'Please wait before requesting another code.'**
  String get labelPleaseWaitBeforeRequestingAnotherCode;

  /// No description provided for @labelThisEnrollmentStepExpiredReturnToLoginAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'This enrollment step expired. Return to login and try again.'**
  String get labelThisEnrollmentStepExpiredReturnToLoginAndTryAgain;

  /// No description provided for @labelResendAvailableInValue1S.
  ///
  /// In en, this message translates to:
  /// **'Resend available in {value1}s'**
  String labelResendAvailableInValue1S(Object value1);

  /// No description provided for @labelResendsUsedValue1OfValue2.
  ///
  /// In en, this message translates to:
  /// **'Resends used: {value1} of {value2}'**
  String labelResendsUsedValue1OfValue2(Object value1, Object value2);

  /// No description provided for @labelSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get labelSending;

  /// No description provided for @labelResendLimitReachedAlt.
  ///
  /// In en, this message translates to:
  /// **'Resend limit reached'**
  String get labelResendLimitReachedAlt;

  /// No description provided for @labelResendInValue1S.
  ///
  /// In en, this message translates to:
  /// **'Resend in {value1}s'**
  String labelResendInValue1S(Object value1);

  /// No description provided for @labelResendOtp.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get labelResendOtp;

  /// No description provided for @labelAuthenticatorAppSetupQrCode.
  ///
  /// In en, this message translates to:
  /// **'Authenticator app setup QR code'**
  String get labelAuthenticatorAppSetupQrCode;

  /// No description provided for @labelLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get labelLoadMore;

  /// No description provided for @labelNoUnreadNotifications.
  ///
  /// In en, this message translates to:
  /// **'No unread notifications'**
  String get labelNoUnreadNotifications;

  /// No description provided for @labelAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get labelAllCaughtUp;

  /// No description provided for @labelYouWillSeeNewPatientAlertsAndInrReportUpdatesHere.
  ///
  /// In en, this message translates to:
  /// **'You will see new patient alerts and INR report updates here.'**
  String get labelYouWillSeeNewPatientAlertsAndInrReportUpdatesHere;

  /// No description provided for @labelYouWillSeeNewUpdatesFromYourCareTeamHere.
  ///
  /// In en, this message translates to:
  /// **'You will see new updates from your care team here.'**
  String get labelYouWillSeeNewUpdatesFromYourCareTeamHere;

  /// No description provided for @labelPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get labelPrevious;

  /// No description provided for @labelNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get labelNext;

  /// No description provided for @labelFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get labelFinish;

  /// No description provided for @labelYouHaveANewSystemNotification.
  ///
  /// In en, this message translates to:
  /// **'You have a new system notification.'**
  String get labelYouHaveANewSystemNotification;

  /// No description provided for @labelHeavyMenstrualBleeding.
  ///
  /// In en, this message translates to:
  /// **'Heavy Menstrual Bleeding'**
  String get labelHeavyMenstrualBleeding;

  /// No description provided for @labelBlackOrBloodyStool.
  ///
  /// In en, this message translates to:
  /// **'Black or Bloody Stool'**
  String get labelBlackOrBloodyStool;

  /// No description provided for @labelSevereHeadache.
  ///
  /// In en, this message translates to:
  /// **'Severe Headache'**
  String get labelSevereHeadache;

  /// No description provided for @labelSevereStomachPain.
  ///
  /// In en, this message translates to:
  /// **'Severe Stomach Pain'**
  String get labelSevereStomachPain;

  /// No description provided for @labelJointPainDiscomfortOrSwelling.
  ///
  /// In en, this message translates to:
  /// **'Joint Pain, Discomfort or Swelling'**
  String get labelJointPainDiscomfortOrSwelling;

  /// No description provided for @labelVomitingOfBlood.
  ///
  /// In en, this message translates to:
  /// **'Vomiting of Blood'**
  String get labelVomitingOfBlood;

  /// No description provided for @labelCoughingUpBlood.
  ///
  /// In en, this message translates to:
  /// **'Coughing up Blood'**
  String get labelCoughingUpBlood;

  /// No description provided for @labelBruisingWithoutInjury.
  ///
  /// In en, this message translates to:
  /// **'Bruising without Injury'**
  String get labelBruisingWithoutInjury;

  /// No description provided for @labelDizzinessOrWeakness.
  ///
  /// In en, this message translates to:
  /// **'Dizziness or Weakness'**
  String get labelDizzinessOrWeakness;

  /// No description provided for @labelVisionChanges.
  ///
  /// In en, this message translates to:
  /// **'Vision Changes'**
  String get labelVisionChanges;

  /// No description provided for @labelSideEffects.
  ///
  /// In en, this message translates to:
  /// **'Side Effects'**
  String get labelSideEffects;

  /// No description provided for @labelIllness.
  ///
  /// In en, this message translates to:
  /// **'Illness'**
  String get labelIllness;

  /// No description provided for @labelLifestyle.
  ///
  /// In en, this message translates to:
  /// **'Lifestyle'**
  String get labelLifestyle;

  /// No description provided for @labelOtherMeds.
  ///
  /// In en, this message translates to:
  /// **'Other Meds'**
  String get labelOtherMeds;

  /// No description provided for @labelReportAnyIllnessOrHealthCondition.
  ///
  /// In en, this message translates to:
  /// **'Report any illness or health condition'**
  String get labelReportAnyIllnessOrHealthCondition;

  /// No description provided for @labelDescribeYourIllnessSymptomsAndWhenTheyStarted.
  ///
  /// In en, this message translates to:
  /// **'Describe your illness, symptoms, and when they started...'**
  String get labelDescribeYourIllnessSymptomsAndWhenTheyStarted;

  /// No description provided for @labelReportLifestyleChanges.
  ///
  /// In en, this message translates to:
  /// **'Report lifestyle changes'**
  String get labelReportLifestyleChanges;

  /// No description provided for @labelDescribeAnyChangesInDietExerciseSleepPatternsStressLevelsEtc.
  ///
  /// In en, this message translates to:
  /// **'Describe any changes in diet, exercise, sleep patterns, stress levels, etc...'**
  String get labelDescribeAnyChangesInDietExerciseSleepPatternsStressLevelsEtc;

  /// No description provided for @labelReportOtherMedications.
  ///
  /// In en, this message translates to:
  /// **'Report other medications'**
  String get labelReportOtherMedications;

  /// No description provided for @labelListAnyNewMedicationsSupplementsOrOverTheCounterDrugsYouAreTaking.
  ///
  /// In en, this message translates to:
  /// **'List any new medications, supplements, or over-the-counter drugs you are taking...'**
  String
  get labelListAnyNewMedicationsSupplementsOrOverTheCounterDrugsYouAreTaking;

  /// No description provided for @labelAssignedDoctorAlt.
  ///
  /// In en, this message translates to:
  /// **'Assigned Doctor'**
  String get labelAssignedDoctorAlt;

  /// No description provided for @labelUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get labelUnassigned;

  /// No description provided for @labelPrimaryCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Primary Caregiver'**
  String get labelPrimaryCaregiver;

  /// No description provided for @labelAssignedTherapy.
  ///
  /// In en, this message translates to:
  /// **'Assigned Therapy'**
  String get labelAssignedTherapy;

  /// No description provided for @labelNoneReportedAlt.
  ///
  /// In en, this message translates to:
  /// **'None Reported'**
  String get labelNoneReportedAlt;

  /// No description provided for @labelPatientPhone.
  ///
  /// In en, this message translates to:
  /// **'Patient Phone'**
  String get labelPatientPhone;

  /// No description provided for @labelEmergencyKin.
  ///
  /// In en, this message translates to:
  /// **'Emergency Kin'**
  String get labelEmergencyKin;

  /// No description provided for @labelNoInrRecorded.
  ///
  /// In en, this message translates to:
  /// **'No INR recorded'**
  String get labelNoInrRecorded;

  /// No description provided for @labelInrTargetNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'INR target not available'**
  String get labelInrTargetNotAvailable;

  /// No description provided for @labelLatestInrBelowTarget.
  ///
  /// In en, this message translates to:
  /// **'Latest INR: Below target'**
  String get labelLatestInrBelowTarget;

  /// No description provided for @labelLatestInrAboveTarget.
  ///
  /// In en, this message translates to:
  /// **'Latest INR: Above target'**
  String get labelLatestInrAboveTarget;

  /// No description provided for @labelLatestInrWithinTarget.
  ///
  /// In en, this message translates to:
  /// **'Latest INR: Within target'**
  String get labelLatestInrWithinTarget;

  /// No description provided for @labelMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get labelMarkAllRead;

  /// No description provided for @labelViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get labelViewAll;

  /// No description provided for @labelNoDoseIsScheduledForToday.
  ///
  /// In en, this message translates to:
  /// **'No dose is scheduled for today.'**
  String get labelNoDoseIsScheduledForToday;

  /// No description provided for @labelRecordingDose.
  ///
  /// In en, this message translates to:
  /// **'Recording dose...'**
  String get labelRecordingDose;

  /// No description provided for @labelImagePreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image preview unavailable'**
  String get labelImagePreviewUnavailable;

  /// No description provided for @labelFileIsTooLargeMaximumAllowedSizeIs10Mb.
  ///
  /// In en, this message translates to:
  /// **'File is too large. Maximum allowed size is 10 MB.'**
  String get labelFileIsTooLargeMaximumAllowedSizeIs10Mb;

  /// No description provided for @labelCouldNotSelectFileValue1.
  ///
  /// In en, this message translates to:
  /// **'Could not select file: {value1}'**
  String labelCouldNotSelectFileValue1(Object value1);

  /// No description provided for @labelUnableToReadTheSelectedFilePleaseChooseAnotherFileOrRemoveTheAttachmen.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the selected file. Please choose another file or remove the attachment.'**
  String
  get labelUnableToReadTheSelectedFilePleaseChooseAnotherFileOrRemoveTheAttachmen;

  /// No description provided for @labelCouldNotConfirmSubmissionCheckPreviousReportsBeforeRetrying.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm submission. Check previous reports before retrying.'**
  String get labelCouldNotConfirmSubmissionCheckPreviousReportsBeforeRetrying;

  /// No description provided for @labelSubmittingReport.
  ///
  /// In en, this message translates to:
  /// **'Submitting report…'**
  String get labelSubmittingReport;

  /// No description provided for @labelPreparingUpload.
  ///
  /// In en, this message translates to:
  /// **'Preparing upload…'**
  String get labelPreparingUpload;

  /// No description provided for @labelSavingReport.
  ///
  /// In en, this message translates to:
  /// **'Saving report…'**
  String get labelSavingReport;

  /// No description provided for @labelUploadingValue1.
  ///
  /// In en, this message translates to:
  /// **'Uploading {value1}%…'**
  String labelUploadingValue1(Object value1);

  /// No description provided for @labelRetrySubmission.
  ///
  /// In en, this message translates to:
  /// **'Retry submission'**
  String get labelRetrySubmission;

  /// No description provided for @labelEnterInrValue.
  ///
  /// In en, this message translates to:
  /// **'Enter INR value'**
  String get labelEnterInrValue;

  /// No description provided for @labelSelectedFileValue1TapToChange.
  ///
  /// In en, this message translates to:
  /// **'Selected file {value1}. Tap to change.'**
  String labelSelectedFileValue1TapToChange(Object value1);

  /// No description provided for @labelPreviewValue1Kb.
  ///
  /// In en, this message translates to:
  /// **'Preview · {value1} KB'**
  String labelPreviewValue1Kb(Object value1);

  /// No description provided for @labelRemoveFile.
  ///
  /// In en, this message translates to:
  /// **'Remove file'**
  String get labelRemoveFile;

  /// No description provided for @labelUploadSentSavingReport.
  ///
  /// In en, this message translates to:
  /// **'Upload sent · Saving report…'**
  String get labelUploadSentSavingReport;

  /// No description provided for @labelUploadingAttachment.
  ///
  /// In en, this message translates to:
  /// **'Uploading attachment…'**
  String get labelUploadingAttachment;

  /// No description provided for @labelHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get labelHideDetails;

  /// No description provided for @labelNotesAndAttachment.
  ///
  /// In en, this message translates to:
  /// **'Notes and attachment'**
  String get labelNotesAndAttachment;

  /// No description provided for @labelDoctorNotes.
  ///
  /// In en, this message translates to:
  /// **'Doctor notes'**
  String get labelDoctorNotes;

  /// No description provided for @labelAttachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get labelAttachment;

  /// No description provided for @labelPatientsPayloadIsMalformed.
  ///
  /// In en, this message translates to:
  /// **'Patients payload is malformed'**
  String get labelPatientsPayloadIsMalformed;

  /// No description provided for @labelPatientDetailPayloadIsIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Patient detail payload is incomplete'**
  String get labelPatientDetailPayloadIsIncomplete;

  /// No description provided for @labelPatientReportsPayloadIsMalformed.
  ///
  /// In en, this message translates to:
  /// **'Patient reports payload is malformed'**
  String get labelPatientReportsPayloadIsMalformed;

  /// No description provided for @labelDoctorsListPayloadIsMalformed.
  ///
  /// In en, this message translates to:
  /// **'Doctors list payload is malformed'**
  String get labelDoctorsListPayloadIsMalformed;

  /// No description provided for @labelNotificationsPayloadIsMalformed.
  ///
  /// In en, this message translates to:
  /// **'Notifications payload is malformed'**
  String get labelNotificationsPayloadIsMalformed;

  /// No description provided for @labelNotificationsListPayloadIsMalformed.
  ///
  /// In en, this message translates to:
  /// **'Notifications list payload is malformed'**
  String get labelNotificationsListPayloadIsMalformed;

  /// No description provided for @labelNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get labelNotification;

  /// No description provided for @labelGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get labelGeneral;

  /// No description provided for @labelOutsidePatientTarget.
  ///
  /// In en, this message translates to:
  /// **'Outside patient target'**
  String get labelOutsidePatientTarget;

  /// No description provided for @labelWithinPatientTargetAlt.
  ///
  /// In en, this message translates to:
  /// **'Within patient target'**
  String get labelWithinPatientTargetAlt;

  /// No description provided for @labelTargetComparisonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Target comparison unavailable'**
  String get labelTargetComparisonUnavailable;

  /// No description provided for @labelReportsAwaitingReview.
  ///
  /// In en, this message translates to:
  /// **'Reports awaiting review'**
  String get labelReportsAwaitingReview;

  /// No description provided for @labelReviewOverdue.
  ///
  /// In en, this message translates to:
  /// **'Review overdue'**
  String get labelReviewOverdue;

  /// No description provided for @labelReviewDueToday.
  ///
  /// In en, this message translates to:
  /// **'Review due today'**
  String get labelReviewDueToday;

  /// No description provided for @labelInrMonitoringGap.
  ///
  /// In en, this message translates to:
  /// **'INR monitoring gap'**
  String get labelInrMonitoringGap;

  /// No description provided for @labelDoseRecordingGaps.
  ///
  /// In en, this message translates to:
  /// **'Dose recording gaps'**
  String get labelDoseRecordingGaps;

  /// No description provided for @labelViewAttachment.
  ///
  /// In en, this message translates to:
  /// **'View attachment'**
  String get labelViewAttachment;

  /// No description provided for @labelReportAlreadyReviewed.
  ///
  /// In en, this message translates to:
  /// **'Report already reviewed'**
  String get labelReportAlreadyReviewed;

  /// No description provided for @labelThisReportHasAlreadyBeenRecordedAsReviewed.
  ///
  /// In en, this message translates to:
  /// **'This report has already been recorded as reviewed.'**
  String get labelThisReportHasAlreadyBeenRecordedAsReviewed;

  /// No description provided for @labelMalformedOtpChallengeResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed OTP challenge response'**
  String get labelMalformedOtpChallengeResponse;

  /// No description provided for @labelMalformedAuthenticatorChallengeResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed authenticator challenge response'**
  String get labelMalformedAuthenticatorChallengeResponse;

  /// No description provided for @labelMalformedAuthenticatorEnrollmentChallengeResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed authenticator enrollment challenge response'**
  String get labelMalformedAuthenticatorEnrollmentChallengeResponse;

  /// No description provided for @labelMalformedAuthenticatorEnrollmentSetupResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed authenticator enrollment setup response'**
  String get labelMalformedAuthenticatorEnrollmentSetupResponse;

  /// No description provided for @labelMalformedOtpResendResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed OTP resend response'**
  String get labelMalformedOtpResendResponse;

  /// No description provided for @labelMalformedAuthMeResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed /auth/me response'**
  String get labelMalformedAuthMeResponse;

  /// No description provided for @labelMalformedLoginResponse.
  ///
  /// In en, this message translates to:
  /// **'Malformed login response'**
  String get labelMalformedLoginResponse;

  /// No description provided for @labelYourRegisteredPhone.
  ///
  /// In en, this message translates to:
  /// **'your registered phone'**
  String get labelYourRegisteredPhone;

  /// No description provided for @labelPatientSessionChanged.
  ///
  /// In en, this message translates to:
  /// **'Patient session changed'**
  String get labelPatientSessionChanged;

  /// No description provided for @labelProfileDataIsIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Profile data is incomplete'**
  String get labelProfileDataIsIncomplete;

  /// No description provided for @labelSelectedFileCouldNotBeReadPleaseChooseAnotherFileOrRemoveTheAttachment.
  ///
  /// In en, this message translates to:
  /// **'Selected file could not be read. Please choose another file or remove the attachment.'**
  String
  get labelSelectedFileCouldNotBeReadPleaseChooseAnotherFileOrRemoveTheAttachment;

  /// No description provided for @labelCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get labelCritical;

  /// No description provided for @labelAsPerSchedule.
  ///
  /// In en, this message translates to:
  /// **'As per schedule'**
  String get labelAsPerSchedule;

  /// No description provided for @labelFollowDoctorInstructions.
  ///
  /// In en, this message translates to:
  /// **'Follow doctor instructions'**
  String get labelFollowDoctorInstructions;

  /// No description provided for @labelDoctorUpdate.
  ///
  /// In en, this message translates to:
  /// **'Doctor update'**
  String get labelDoctorUpdate;

  /// No description provided for @labelNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get labelNormal;

  /// No description provided for @labelLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get labelLow;

  /// No description provided for @labelHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get labelHigh;

  /// No description provided for @labelRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get labelRecorded;

  /// No description provided for @labelBelowTarget.
  ///
  /// In en, this message translates to:
  /// **'Below target'**
  String get labelBelowTarget;

  /// No description provided for @labelAboveTarget.
  ///
  /// In en, this message translates to:
  /// **'Above target'**
  String get labelAboveTarget;

  /// No description provided for @labelInTarget.
  ///
  /// In en, this message translates to:
  /// **'In target'**
  String get labelInTarget;

  /// No description provided for @labelTherapeuticTargetValue1Value2.
  ///
  /// In en, this message translates to:
  /// **'Therapeutic target: {value1} – {value2}'**
  String labelTherapeuticTargetValue1Value2(Object value1, Object value2);

  /// No description provided for @labelUploadedValue1.
  ///
  /// In en, this message translates to:
  /// **'Uploaded {value1}'**
  String labelUploadedValue1(Object value1);

  /// No description provided for @labelClinicalNotes.
  ///
  /// In en, this message translates to:
  /// **'Clinical notes'**
  String get labelClinicalNotes;

  /// No description provided for @labelNoDoctorNotesForThisTest.
  ///
  /// In en, this message translates to:
  /// **'No doctor notes for this test.'**
  String get labelNoDoctorNotesForThisTest;

  /// No description provided for @labelPreviousTest.
  ///
  /// In en, this message translates to:
  /// **'Previous test'**
  String get labelPreviousTest;

  /// No description provided for @labelNextTest.
  ///
  /// In en, this message translates to:
  /// **'Next test'**
  String get labelNextTest;

  /// No description provided for @labelTestDetails.
  ///
  /// In en, this message translates to:
  /// **'Test details'**
  String get labelTestDetails;

  /// No description provided for @labelLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get labelLanguage;

  /// No description provided for @labelCouldNotSaveLanguagePleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not save language. Please try again.'**
  String get labelCouldNotSaveLanguagePleaseTryAgain;

  /// No description provided for @labelInvalidLoginIdOrPassword.
  ///
  /// In en, this message translates to:
  /// **'Invalid login ID or password.'**
  String get labelInvalidLoginIdOrPassword;

  /// No description provided for @labelInvalidVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid verification code.'**
  String get labelInvalidVerificationCode;

  /// No description provided for @labelMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get labelMonday;

  /// No description provided for @labelTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get labelTuesday;

  /// No description provided for @labelWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get labelWednesday;

  /// No description provided for @labelThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get labelThursday;

  /// No description provided for @labelFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get labelFriday;

  /// No description provided for @labelSaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get labelSaturday;

  /// No description provided for @labelSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get labelSunday;

  /// No description provided for @labelNewInrReportAvailable.
  ///
  /// In en, this message translates to:
  /// **'New INR report available'**
  String get labelNewInrReportAvailable;

  /// No description provided for @labelNoReportsFoundForValue1.
  ///
  /// In en, this message translates to:
  /// **'No reports found for {value1}'**
  String labelNoReportsFoundForValue1(Object value1);

  /// No description provided for @labelFailedToLoadNotifications.
  ///
  /// In en, this message translates to:
  /// **'Failed to load notifications'**
  String get labelFailedToLoadNotifications;

  /// No description provided for @labelCouldNotMarkNotificationAsRead.
  ///
  /// In en, this message translates to:
  /// **'Could not mark notification as read'**
  String get labelCouldNotMarkNotificationAsRead;

  /// No description provided for @labelCouldNotMarkAllNotificationsAsRead.
  ///
  /// In en, this message translates to:
  /// **'Could not mark all notifications as read'**
  String get labelCouldNotMarkAllNotificationsAsRead;

  /// No description provided for @labelWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get labelWeek;

  /// No description provided for @labelYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get labelYes;

  /// No description provided for @labelNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get labelNo;

  /// No description provided for @labelSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get labelSave;

  /// No description provided for @labelCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get labelCancel;

  /// No description provided for @labelPatientName.
  ///
  /// In en, this message translates to:
  /// **'Patient name'**
  String get labelPatientName;

  /// No description provided for @labelDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get labelDoctor;

  /// No description provided for @labelInrReportUploaded.
  ///
  /// In en, this message translates to:
  /// **'INR report uploaded'**
  String get labelInrReportUploaded;

  /// No description provided for @labelAPatientHasSubmittedANewInrReport.
  ///
  /// In en, this message translates to:
  /// **'A patient has submitted a new INR report.'**
  String get labelAPatientHasSubmittedANewInrReport;

  /// No description provided for @labelSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get labelSaveChanges;

  /// No description provided for @labelChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get labelChangePassword;

  /// No description provided for @labelLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get labelLogOut;

  /// No description provided for @labelHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get labelHome;

  /// No description provided for @labelProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get labelProfile;

  /// No description provided for @labelReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get labelReports;

  /// No description provided for @labelPatients.
  ///
  /// In en, this message translates to:
  /// **'Patients'**
  String get labelPatients;

  /// No description provided for @labelSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get labelSearch;

  /// No description provided for @labelSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get labelSubmit;

  /// No description provided for @labelUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get labelUpdate;

  /// No description provided for @labelBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get labelBack;

  /// No description provided for @labelClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get labelClose;

  /// No description provided for @labelDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get labelDetails;

  /// No description provided for @labelOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get labelOpen;

  /// No description provided for @labelSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get labelSettings;

  /// No description provided for @labelEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get labelEditProfile;

  /// No description provided for @labelPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get labelPassword;

  /// No description provided for @labelLogin.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get labelLogin;

  /// No description provided for @labelSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get labelSignIn;

  /// No description provided for @labelNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get labelNotifications;

  /// No description provided for @labelToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get labelToday;

  /// No description provided for @labelYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get labelYesterday;

  /// No description provided for @labelLogout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get labelLogout;

  /// No description provided for @labelSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get labelSignOut;

  /// No description provided for @labelLoginAlt.
  ///
  /// In en, this message translates to:
  /// **'LOGIN'**
  String get labelLoginAlt;

  /// No description provided for @labelDosage.
  ///
  /// In en, this message translates to:
  /// **'Dosage'**
  String get labelDosage;

  /// No description provided for @labelDoseMg.
  ///
  /// In en, this message translates to:
  /// **'DOSE (MG)'**
  String get labelDoseMg;

  /// No description provided for @labelZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get labelZoomOut;

  /// No description provided for @labelZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get labelZoomIn;

  /// No description provided for @labelMarkDoseAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark Dose as Taken'**
  String get labelMarkDoseAsTaken;

  /// No description provided for @labelTakeYourDrugnameDoseDoseMgToday.
  ///
  /// In en, this message translates to:
  /// **'Take your {drugName} dose - {dose}mg today.'**
  String labelTakeYourDrugnameDoseDoseMgToday(Object dose, Object drugName);

  /// No description provided for @labelTodaySDose.
  ///
  /// In en, this message translates to:
  /// **'Today\'s dose'**
  String get labelTodaySDose;

  /// No description provided for @labelTodaySDoseIsRecordedAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Today\'s dose is recorded as taken.'**
  String get labelTodaySDoseIsRecordedAsTaken;

  /// No description provided for @labelRecordTodaySScheduledDoseAfterTakingIt.
  ///
  /// In en, this message translates to:
  /// **'Record today\'s scheduled dose after taking it.'**
  String get labelRecordTodaySScheduledDoseAfterTakingIt;

  /// No description provided for @labelTodaySScheduleIsUnavailableRefreshOrContactYourDoctor.
  ///
  /// In en, this message translates to:
  /// **'Today\'s schedule is unavailable. Refresh or contact your doctor.'**
  String get labelTodaySScheduleIsUnavailableRefreshOrContactYourDoctor;

  /// No description provided for @labelMarkTodaySDoseAsTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark today\'s dose as taken'**
  String get labelMarkTodaySDoseAsTaken;

  /// No description provided for @labelSwitchToAllToReviewOlderUpdates.
  ///
  /// In en, this message translates to:
  /// **'Switch to \'All\' to review older updates.'**
  String get labelSwitchToAllToReviewOlderUpdates;

  /// No description provided for @labelValue1MAgo.
  ///
  /// In en, this message translates to:
  /// **'{value1}m ago'**
  String labelValue1MAgo(Object value1);

  /// No description provided for @labelValue1HAgo.
  ///
  /// In en, this message translates to:
  /// **'{value1}h ago'**
  String labelValue1HAgo(Object value1);

  /// No description provided for @labelValue1DAgo.
  ///
  /// In en, this message translates to:
  /// **'{value1}d ago'**
  String labelValue1DAgo(Object value1);

  /// No description provided for @labelNextReview.
  ///
  /// In en, this message translates to:
  /// **'Next Review'**
  String get labelNextReview;

  /// No description provided for @minuteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minuteCount(int count);

  /// No description provided for @secondCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 second} other{{count} seconds}}'**
  String secondCount(int count);

  /// No description provided for @pushDoctorNoteAdded.
  ///
  /// In en, this message translates to:
  /// **'Doctor Note Added'**
  String get pushDoctorNoteAdded;

  /// No description provided for @pushYourDoctorAddedNotesToYourInrReport.
  ///
  /// In en, this message translates to:
  /// **'Your doctor added notes to your INR report.'**
  String get pushYourDoctorAddedNotesToYourInrReport;

  /// No description provided for @uiNotificationReportreviewedTitle.
  ///
  /// In en, this message translates to:
  /// **'Report reviewed'**
  String get uiNotificationReportreviewedTitle;

  /// No description provided for @uiNotificationReportreviewedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your doctor reviewed your INR report.'**
  String get uiNotificationReportreviewedMessage;

  /// No description provided for @uxOnePending.
  ///
  /// In en, this message translates to:
  /// **'1 pending'**
  String get uxOnePending;

  /// No description provided for @uxCountPending.
  ///
  /// In en, this message translates to:
  /// **'{value1} pending'**
  String uxCountPending(String value1);

  /// No description provided for @uxAttachReportOptional.
  ///
  /// In en, this message translates to:
  /// **'Attach report (optional)'**
  String get uxAttachReportOptional;

  /// No description provided for @uxAwaitingDoctorReview.
  ///
  /// In en, this message translates to:
  /// **'Awaiting doctor review'**
  String get uxAwaitingDoctorReview;

  /// No description provided for @uxChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get uxChangeDate;

  /// No description provided for @uxChooseDayOnCalendarToSave.
  ///
  /// In en, this message translates to:
  /// **'Choose a day on the calendar to save.'**
  String get uxChooseDayOnCalendarToSave;

  /// No description provided for @uxCurrentReviewDateValue.
  ///
  /// In en, this message translates to:
  /// **'Current review date: {value1}'**
  String uxCurrentReviewDateValue(String value1);

  /// No description provided for @uxDosageHistory.
  ///
  /// In en, this message translates to:
  /// **'Dosage history'**
  String get uxDosageHistory;

  /// No description provided for @uxDosesNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Doses not recorded'**
  String get uxDosesNotRecorded;

  /// No description provided for @uxMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark read'**
  String get uxMarkRead;

  /// No description provided for @uxNoPatientsMatchYourSearch.
  ///
  /// In en, this message translates to:
  /// **'No patients match your search.'**
  String get uxNoPatientsMatchYourSearch;

  /// No description provided for @uxNoUnrecordedDosesLast7Days.
  ///
  /// In en, this message translates to:
  /// **'No unrecorded doses in the last 7 days'**
  String get uxNoUnrecordedDosesLast7Days;

  /// No description provided for @uxNotesSavedReportStillAwaitsReview.
  ///
  /// In en, this message translates to:
  /// **'Notes saved. Report still awaits review.'**
  String get uxNotesSavedReportStillAwaitsReview;

  /// No description provided for @uxOpenInrForm.
  ///
  /// In en, this message translates to:
  /// **'Open INR form'**
  String get uxOpenInrForm;

  /// No description provided for @uxOpenPatientChart.
  ///
  /// In en, this message translates to:
  /// **'Open patient chart'**
  String get uxOpenPatientChart;

  /// No description provided for @uxOpenPatientQueue.
  ///
  /// In en, this message translates to:
  /// **'Open patient queue'**
  String get uxOpenPatientQueue;

  /// No description provided for @uxOpenTodaysDose.
  ///
  /// In en, this message translates to:
  /// **'Open today\'s dose'**
  String get uxOpenTodaysDose;

  /// No description provided for @uxOpenUpdate.
  ///
  /// In en, this message translates to:
  /// **'Open update'**
  String get uxOpenUpdate;

  /// No description provided for @uxRecordedToday.
  ///
  /// In en, this message translates to:
  /// **'Recorded today'**
  String get uxRecordedToday;

  /// No description provided for @uxReportNotesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Report notes updated'**
  String get uxReportNotesUpdated;

  /// No description provided for @uxReviewReportsCount.
  ///
  /// In en, this message translates to:
  /// **'Review reports ({value1})'**
  String uxReviewReportsCount(String value1);

  /// No description provided for @uxReviewDateShort.
  ///
  /// In en, this message translates to:
  /// **'Review {value1}'**
  String uxReviewDateShort(String value1);

  /// No description provided for @uxSaveAndMarkReviewed.
  ///
  /// In en, this message translates to:
  /// **'Save and mark reviewed'**
  String get uxSaveAndMarkReviewed;

  /// No description provided for @uxSaveDate.
  ///
  /// In en, this message translates to:
  /// **'Save date'**
  String get uxSaveDate;

  /// No description provided for @uxSaveNotes.
  ///
  /// In en, this message translates to:
  /// **'Save notes'**
  String get uxSaveNotes;

  /// No description provided for @uxSaveNotesOnly.
  ///
  /// In en, this message translates to:
  /// **'Save notes only'**
  String get uxSaveNotesOnly;

  /// No description provided for @uxSavingNotesOnlyKeepsPending.
  ///
  /// In en, this message translates to:
  /// **'Saving notes only keeps this report pending. Use Save and mark reviewed to complete review.'**
  String get uxSavingNotesOnlyKeepsPending;

  /// No description provided for @uxSearchingAllAssignedPatients.
  ///
  /// In en, this message translates to:
  /// **'Searching all assigned patients'**
  String get uxSearchingAllAssignedPatients;

  /// No description provided for @uxSelectedDateValue.
  ///
  /// In en, this message translates to:
  /// **'Selected date: {value1}'**
  String uxSelectedDateValue(String value1);

  /// No description provided for @uxUnrecordedDosesLast7DaysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unrecorded doses from the last 7 days.\nTap a date to record it as taken.'**
  String get uxUnrecordedDosesLast7DaysSubtitle;

  /// No description provided for @uxViewCarePlan.
  ///
  /// In en, this message translates to:
  /// **'View care plan'**
  String get uxViewCarePlan;

  /// No description provided for @uxViewCareTeam.
  ///
  /// In en, this message translates to:
  /// **'View care team'**
  String get uxViewCareTeam;

  /// No description provided for @uxViewInstructions.
  ///
  /// In en, this message translates to:
  /// **'View instructions'**
  String get uxViewInstructions;

  /// No description provided for @uxViewPrescription.
  ///
  /// In en, this message translates to:
  /// **'View prescription'**
  String get uxViewPrescription;

  /// No description provided for @uxViewReportFeedback.
  ///
  /// In en, this message translates to:
  /// **'View report feedback'**
  String get uxViewReportFeedback;

  /// No description provided for @uxViewReviewDate.
  ///
  /// In en, this message translates to:
  /// **'View review date'**
  String get uxViewReviewDate;

  /// No description provided for @uxCountNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'{value1} not recorded'**
  String uxCountNotRecorded(String value1);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'hi',
    'kn',
    'ml',
    'ta',
    'te',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'kn':
      return AppLocalizationsKn();
    case 'ml':
      return AppLocalizationsMl();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
