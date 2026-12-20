class AppStrings {
  AppStrings._();

  /// Build-time define key for backend API base URL.
  static const String apiBaseUrlDefine = 'API_BASE_URL';
  static const String apiPathPrefixDefine = 'API_PATH_PREFIX';

  /// Optional build-time override for the backend API base URL.
  static const String _apiBaseUrlFromEnv = String.fromEnvironment(apiBaseUrlDefine);

  /// Base URL for the backend API.
  ///
  /// When `API_BASE_URL` is provided at build time, that value is used.
  /// Otherwise Flutter Web defaults to an empty same-origin base (e.g.
  /// `/api/...`) to avoid mixed-content issues; other platforms default to
  /// the hosted backend.
  static String get apiBaseUrl {
    if (_apiBaseUrlFromEnv.isNotEmpty) return _apiBaseUrlFromEnv;
    // ignore: avoid_web_libraries_in_flutter — kIsWeb is from foundation.
    return const bool.fromEnvironment('dart.library.html')
        ? ''
        : 'https://vitalink-uimf.onrender.com';
  }

  static const String apiPathPrefix = String.fromEnvironment(
    apiPathPrefixDefine,
    defaultValue: '/api/v1',
  );

  /// Auth endpoints.
  static const String loginPath = '$apiPathPrefix/auth/login';
  static const String loginOtpVerifyPath =
      '$apiPathPrefix/auth/login/otp/verify';
  static const String loginOtpResendPath =
      '$apiPathPrefix/auth/login/otp/resend';
  static const String loginTotpVerifyPath =
      '$apiPathPrefix/auth/login/totp/verify';
  static const String loginTotpEnrollSetupPath =
      '$apiPathPrefix/auth/login/totp/enroll/setup';
  static const String loginTotpEnrollActivatePath =
      '$apiPathPrefix/auth/login/totp/enroll/activate';
  static const String authRefreshPath = '$apiPathPrefix/auth/refresh';
  static const String authRevokePath = '$apiPathPrefix/auth/revoke';
  static const String logoutPath = '$apiPathPrefix/auth/logout';
  static const String languagePath = '$apiPathPrefix/auth/me/language';
  static const String authMePath = '$apiPathPrefix/auth/me';
  static const String changePasswordPath = '$apiPathPrefix/auth/change-password';
  static const String deviceRegisterPath = '$apiPathPrefix/devices/register';
  static const String adminTotpSetupPath =
      '$apiPathPrefix/auth/admin/mfa/totp/setup';
  static const String adminTotpStatusPath =
      '$apiPathPrefix/auth/admin/mfa/totp/status';
  static const String adminTotpActivatePath =
      '$apiPathPrefix/auth/admin/mfa/totp/activate';

  /// Doctor endpoints.
  static const String doctorPatientsPath = '$apiPathPrefix/doctors/patients';
  static const String doctorProfilePath = '$apiPathPrefix/doctors/profile';
  static const String doctorGetDoctorsPath = '$apiPathPrefix/doctors/doctors';
  static const String doctorNotificationsPath =
      '$apiPathPrefix/doctors/notifications';
  static const String doctorNotificationsUnreadPath =
      '$apiPathPrefix/doctors/notifications/unread-count';
  static const String doctorNotificationStreamPath =
      '$apiPathPrefix/doctors/notifications/stream';
  static const String patientNotificationStreamPath =
      '$apiPathPrefix/patient/notifications/stream';
  static const String patientNotificationsPath =
      '$apiPathPrefix/patient/notifications';
  static const String patientNotificationsUnreadPath =
      '$apiPathPrefix/patient/notifications/unread-count';

  /// Admin endpoints.
  static const String adminBasePath = '$apiPathPrefix/admin';
  static const String adminAccessMePath = '$apiPathPrefix/admin/access/me';
  static const String adminRolePoliciesPath =
      '$apiPathPrefix/admin/role-policies';
  static const String adminAccountsPath = '$apiPathPrefix/admin/admin-accounts';
  static const String adminDoctorsPath = '$apiPathPrefix/admin/doctors';
  static const String adminDoctorAssignmentOptionsPath =
      '$adminDoctorsPath/assignment-options';
  static const String adminPatientsPath = '$apiPathPrefix/admin/patients';
  static const String adminHospitalsPath = '$apiPathPrefix/admin/hospitals';
  static const String adminRolesPath = '$apiPathPrefix/admin/roles';
  static const String adminUsersPath = '$apiPathPrefix/admin/users';
  static const String adminInvoicesPath =
      '$apiPathPrefix/admin/billing/invoices';
  static const String adminCheckoutPath =
      '$apiPathPrefix/admin/billing/checkout';
  static const String adminReassignPath = '$apiPathPrefix/admin/reassign';
  static const String adminAuditLogsPath = '$apiPathPrefix/admin/audit-logs';
  static const String adminConfigPath = '$apiPathPrefix/admin/config';
  static const String adminNotificationsPath =
      '$apiPathPrefix/admin/notifications/broadcast';
  static const String adminBatchPath = '$apiPathPrefix/admin/users/batch';
  static const String adminHealthPath = '$apiPathPrefix/admin/system/health';
  static const String adminReminderDeliveryHealthPath =
      '$apiPathPrefix/admin/system/reminder-delivery-health';
  static const String adminResetPasswordPath = '$apiPathPrefix/admin/users';

  /// Statistics endpoints.
  static const String statisticsAdminPath = '$apiPathPrefix/statistics/admin';
  static const String statisticsTrendsPath = '$apiPathPrefix/statistics/trends';
  static const String statisticsCompliancePath =
      '$apiPathPrefix/statistics/compliance';
  static const String statisticsWorkloadPath =
      '$apiPathPrefix/statistics/workload';

  /// Secure storage keys.
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'auth_refresh_token';
  static const String authSessionKey = 'auth_session';
  static const String userKey = 'auth_user';
  static const String onboardingCompletedKey = 'onboarding_completed';
}
