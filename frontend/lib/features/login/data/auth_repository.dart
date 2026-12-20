import 'package:frontend/core/config/app_properties.dart';
import 'dart:async';

import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/login/models/login_models.dart';
import 'package:frontend/services/push_notification_service.dart';

class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required SecureStorage secureStorage,
    PushNotificationService? pushNotifications,
    void Function()? onLocalSessionCleared,
  })  : _apiClient = apiClient,
        _secureStorage = secureStorage,
        _pushNotifications = pushNotifications,
        _onLocalSessionCleared = onLocalSessionCleared;

  final ApiClient _apiClient;
  final SecureStorage _secureStorage;
  final PushNotificationService? _pushNotifications;
  final void Function()? _onLocalSessionCleared;

  String? _firstNonEmptyString(List<dynamic> values) {
    for (final value in values) {
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  Future<LoginResult> login(LoginRequest request) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
      authenticated: false,
    );

    if (body['auth_status'] == 'OTP_REQUIRED') {
      final challenge = body['challenge'] is Map<String, dynamic>
          ? body['challenge'] as Map<String, dynamic>
          : null;
      if (challenge == null) {
        throw ApiException(
          AppCopy.label('Malformed OTP challenge response'),
          kind: ApiErrorKind.malformedResponse,
        );
      }

      final otpChallenge = LoginOtpChallenge.fromJson(challenge);
      if (otpChallenge.challengeId.isEmpty) {
        throw ApiException(
          AppCopy.label('Malformed OTP challenge response'),
          kind: ApiErrorKind.malformedResponse,
        );
      }

      return LoginResult.otpRequired(otpChallenge);
    }

    if (body['auth_status'] == 'TOTP_REQUIRED') {
      return LoginResult.totpRequired(
        _readTotpChallenge(
          body,
          AppCopy.label('Malformed authenticator challenge response'),
        ),
      );
    }

    if (body['auth_status'] == 'TOTP_ENROLLMENT_REQUIRED') {
      return LoginResult.enrollmentRequired(
        _readTotpChallenge(
          body,
          AppCopy.label('Malformed authenticator enrollment challenge response'),
        ),
      );
    }

    return LoginResult.authenticated(await _saveSessionFromBody(body));
  }

  Future<LoginTotpEnrollmentMaterial> setupLoginTotpEnrollment(
    EnrollAdminTotpSetupRequest request,
  ) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
      authenticated: false,
    );

    final material = LoginTotpEnrollmentMaterial.fromJson(body);
    if (material.challengeId.isEmpty ||
        material.secret.isEmpty ||
        material.otpauthUrl.isEmpty) {
      throw ApiException(
        AppCopy.label('Malformed authenticator enrollment setup response'),
        kind: ApiErrorKind.malformedResponse,
      );
    }

    return material;
  }

  Future<LoginResponse> activateLoginTotpEnrollment(
    EnrollAdminTotpActivateRequest request,
  ) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
      authenticated: false,
    );

    return _saveSessionFromBody(body);
  }

  Future<LoginResponse> verifyLoginOtp(VerifyLoginOtpRequest request) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
      authenticated: false,
    );

    return _saveSessionFromBody(body);
  }

  Future<LoginResponse> verifyLoginTotp(VerifyLoginTotpRequest request) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
      authenticated: false,
    );

    return _saveSessionFromBody(body);
  }

  Future<LoginOtpChallenge> resendLoginOtp(
    ResendLoginOtpRequest request,
  ) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
      authenticated: false,
    );

    final challenge = body['challenge'] is Map<String, dynamic>
        ? body['challenge'] as Map<String, dynamic>
        : null;
    if (body['auth_status'] != 'OTP_REQUIRED' || challenge == null) {
      throw ApiException(
        AppCopy.label('Malformed OTP resend response'),
        kind: ApiErrorKind.malformedResponse,
      );
    }

    final otpChallenge = LoginOtpChallenge.fromJson(challenge);
    if (otpChallenge.challengeId.isEmpty) {
      throw ApiException(
        AppCopy.label('Malformed OTP resend response'),
        kind: ApiErrorKind.malformedResponse,
      );
    }

    return otpChallenge;
  }

  Future<void> logout() async {
    final refreshToken = await _secureStorage.readRefreshToken();

    try {
      await _pushNotifications?.unregisterToken();
    } catch (_) {
      // Best-effort device deregistration must never block logout.
    }

    try {
      await _apiClient.post(AppStrings.logoutPath);
    } catch (_) {
      // Local session cleanup must still happen if the server session is
      // already expired or unreachable.
    }

    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await _apiClient.post(
          RevokeSessionRequest(refreshToken: refreshToken).path,
          data: RevokeSessionRequest(refreshToken: refreshToken).toJson(),
          authenticated: false,
        );
      } catch (_) {
        // Revoke is best-effort on logout because local credentials are cleared
        // immediately below.
      }
    }

    await clearLocalSession();
  }

  /// Refreshes persisted user state from GET /auth/me.
  ///
  /// Allowed while a password change is required so mid-session expiry can
  /// update [UserModel.mustChangePassword] before routing to change-password.
  Future<UserModel> refreshCurrentUser() async {
    final body = await _apiClient.get(AppStrings.authMePath);
    final user = body['user'];
    final userJson = user is Map<String, dynamic>
        ? user
        : user is Map
            ? Map<String, dynamic>.from(user)
            : null;
    if (userJson == null) {
      throw ApiException(
        AppCopy.label('Malformed /auth/me response'),
        kind: ApiErrorKind.malformedResponse,
      );
    }

    await _secureStorage.saveUser(userJson);
    return UserModel.fromJson(userJson);
  }

  /// Persists the password-change gate from a confirmed 403 when /auth/me
  /// cannot be refreshed. Does not invent a session.
  Future<void> markPasswordChangeRequired() async {
    final existing = await _secureStorage.readUser();
    if (existing == null) return;
    final updated = Map<String, dynamic>.from(existing);
    updated['must_change_password'] = true;
    await _secureStorage.saveUser(updated);
  }

  /// Changes the authenticated user's password.
  ///
  /// On success the backend revokes all sessions for the user, so local
  /// credentials are cleared and the client must require a fresh login.
  Future<ChangePasswordResult> changePassword(
    ChangePasswordRequest request,
  ) async {
    final body = await _apiClient.post(
      request.path,
      data: request.toJson(),
    );

    await clearLocalSession();
    return ChangePasswordResult.fromJson(body);
  }

  /// Clears persisted auth credentials and feature session caches.
  Future<void> clearLocalSession() async {
    try {
      await _secureStorage.clearAuthData();
    } finally {
      try {
        _onLocalSessionCleared?.call();
      } catch (_) {
        // Feature cache cleanup must not block session teardown.
      }
    }
  }

  LoginTotpChallenge _readTotpChallenge(
    Map<String, dynamic> body,
    String malformedMessage,
  ) {
    final challenge = body['challenge'] is Map<String, dynamic>
        ? body['challenge'] as Map<String, dynamic>
        : null;
    if (challenge == null) {
      throw ApiException(
        malformedMessage,
        kind: ApiErrorKind.malformedResponse,
      );
    }

    final totpChallenge = LoginTotpChallenge.fromJson(challenge);
    if (totpChallenge.challengeId.isEmpty) {
      throw ApiException(
        malformedMessage,
        kind: ApiErrorKind.malformedResponse,
      );
    }

    return totpChallenge;
  }

  Future<LoginResponse> _saveSessionFromBody(Map<String, dynamic> body) async {
    final payload = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    final token = _firstNonEmptyString([
      payload['token'],
      payload['access_token'],
      payload['accessToken'],
      body['token'],
      body['access_token'],
      body['accessToken'],
    ]);
    final refreshToken = _firstNonEmptyString([
      payload['refresh_token'],
      payload['refreshToken'],
      body['refresh_token'],
      body['refreshToken'],
    ]);
    final user = payload['user'] ?? payload['account'] ?? body['user'];
    final userJson = user is Map<String, dynamic> ? user : null;
    final session = payload['session'] is Map<String, dynamic>
        ? payload['session'] as Map<String, dynamic>
        : body['session'] is Map<String, dynamic>
            ? body['session'] as Map<String, dynamic>
            : null;

    if (token == null || refreshToken == null || userJson == null) {
      throw ApiException(AppCopy.label('Malformed login response'));
    }

    await _secureStorage.saveToken(token);
    await _secureStorage.saveRefreshToken(refreshToken);
    if (session != null) {
      await _secureStorage.saveAuthSession(session);
    } else {
      await _secureStorage.clearAuthSession();
    }
    final userModel = UserModel.fromJson(userJson);
    final settings = AppProperties.instance;
    final preferred = userJson['preferred_locale'];
    if (!userModel.isAdmin && (settings.explicitChoice ||
        (preferred == null && settings.language != 'en'))) {
      final language = settings.language;
      try {
        await _apiClient.put(AppStrings.languagePath, data: {'preferred_locale': language});
        userJson['preferred_locale'] = language;
      } catch (_) {
        // A preference failure must not prevent sign-in or password recovery.
      }
    }
    await _secureStorage.saveUser(userJson);
    settings.beginSession(admin: userModel.isAdmin,
      preferred: userJson['preferred_locale'] as String?);
    final pushNotifications = _pushNotifications;
    if (pushNotifications != null) {
      unawaited(pushNotifications.registerCurrentDevice());
    }

    return LoginResponse(
      token: token,
      refreshToken: refreshToken,
      user: UserModel.fromJson(userJson),
      session: session == null ? null : AuthSessionModel.fromJson(session),
    );
  }
}
