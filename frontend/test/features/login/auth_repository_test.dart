import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/login/data/auth_repository.dart';
import 'package:frontend/features/login/models/login_models.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this.responses) : super(secureStorage: SecureStorage());

  final Map<String, Map<String, dynamic>> responses;
  final calls = <_ApiCall>[];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) async {
    calls.add(_ApiCall(path, queryParameters, authenticated));
    return responses[path] ?? <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    void Function(int sent, int total)? onSendProgress,
    Object? data,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    calls.add(_ApiCall(path, data, authenticated));
    return responses[path] ?? <String, dynamic>{};
  }
}

class _ApiCall {
  _ApiCall(this.path, this.data, this.authenticated);

  final String path;
  final Object? data;
  final bool authenticated;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SecureStorage storage;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = SecureStorage();
    await storage.clearAuthData();
  });

  Map<String, dynamic> sessionPayload({
    required String token,
    required String refreshToken,
  }) {
    return {
      'token': token,
      'refresh_token': refreshToken,
      'session': {
        'session_id': 'session-123',
        'refresh_expires_at': '2026-08-06T12:00:00.000Z',
      },
      'user': {
        '_id': 'user-123',
        'login_id': 'doctor@example.test',
        'user_type': 'DOCTOR',
        'is_active': true,
      },
    };
  }

  group('AuthRepository session handling', () {
    test(
      'normal login stores access token, refresh token, user, and session',
      () async {
        final apiClient = _FakeApiClient({
          AppStrings.loginPath: sessionPayload(
            token: 'access-token',
            refreshToken: 'refresh-token',
          ),
        });
        final repository = AuthRepository(
          apiClient: apiClient,
          secureStorage: storage,
        );

        final result = await repository.login(
          LoginRequest(loginId: 'doctor@example.test', password: 'secret'),
        );

        expect(result.response?.token, 'access-token');
        expect(result.response?.refreshToken, 'refresh-token');
        expect(result.response?.session?.sessionId, 'session-123');
        expect(await storage.readToken(), 'access-token');
        expect(await storage.readRefreshToken(), 'refresh-token');
        expect((await storage.readAuthSession())?['session_id'], 'session-123');
        expect((await storage.readUser())?['login_id'], 'doctor@example.test');
      },
    );

    test('OTP verification stores the same session payload', () async {
      final apiClient = _FakeApiClient({
        AppStrings.loginOtpVerifyPath: sessionPayload(
          token: 'otp-access',
          refreshToken: 'otp-refresh',
        ),
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final response = await repository.verifyLoginOtp(
        VerifyLoginOtpRequest(challengeId: 'otp-challenge', code: '123456'),
      );

      expect(response.token, 'otp-access');
      expect(response.refreshToken, 'otp-refresh');
      expect(await storage.readToken(), 'otp-access');
      expect(await storage.readRefreshToken(), 'otp-refresh');
    });

    test('login returns TOTP required without storing a session', () async {
      final apiClient = _FakeApiClient({
        AppStrings.loginPath: {
          'auth_status': 'TOTP_REQUIRED',
          'challenge': {
            'challenge_id': '64b1f0c8e4b0a1d2c3e4f567',
            'factor_type': 'AUTHENTICATOR_APP',
            'expires_at': '2026-08-13T12:00:00.000Z',
            'attempts_remaining': 4,
            'max_attempts': 5,
          },
        },
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final result = await repository.login(
        LoginRequest(loginId: 'admin@example.test', password: 'secret'),
      );

      expect(result.isTotpRequired, isTrue);
      expect(result.isEnrollmentRequired, isFalse);
      expect(result.totpChallenge?.challengeId, '64b1f0c8e4b0a1d2c3e4f567');
      expect(await storage.readToken(), isNull);
    });

    test('login returns enrollment required without storing a session', () async {
      final apiClient = _FakeApiClient({
        AppStrings.loginPath: {
          'auth_status': 'TOTP_ENROLLMENT_REQUIRED',
          'challenge': {
            'challenge_id': '64b1f0c8e4b0a1d2c3e4f567',
            'factor_type': 'AUTHENTICATOR_APP',
            'purpose': 'ENROLLMENT',
            'expires_at': '2026-08-13T12:00:00.000Z',
            'attempts_remaining': 5,
            'max_attempts': 5,
          },
        },
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final result = await repository.login(
        LoginRequest(loginId: 'admin@example.test', password: 'secret'),
      );

      expect(result.isEnrollmentRequired, isTrue);
      expect(result.enrollmentChallenge?.challengeId, '64b1f0c8e4b0a1d2c3e4f567');
      expect(result.enrollmentChallenge?.isEnrollment, isTrue);
      expect(result.response, isNull);
      expect(await storage.readToken(), isNull);
      expect(await storage.readRefreshToken(), isNull);
    });

    test('enrollment setup posts the challenge without authentication', () async {
      final apiClient = _FakeApiClient({
        AppStrings.loginTotpEnrollSetupPath: {
          'factor_type': 'AUTHENTICATOR_APP',
          'secret': 'JBSWY3DPEHPK3PXP',
          'otpauth_url': 'otpauth://totp/VitaLink:admin?secret=JBSWY3DPEHPK3PXP',
          'challenge_id': '64b1f0c8e4b0a1d2c3e4f567',
          'reused': false,
          'audit_recorded': true,
        },
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final material = await repository.setupLoginTotpEnrollment(
        EnrollAdminTotpSetupRequest(challengeId: '64b1f0c8e4b0a1d2c3e4f567'),
      );

      expect(apiClient.calls.single.path, AppStrings.loginTotpEnrollSetupPath);
      expect(apiClient.calls.single.authenticated, isFalse);
      expect(apiClient.calls.single.data, {
        'challenge_id': '64b1f0c8e4b0a1d2c3e4f567',
      });
      expect(material.secret, 'JBSWY3DPEHPK3PXP');
      expect(material.otpauthUrl, startsWith('otpauth://totp/'));
    });

    test('enrollment activation stores the issued session payload', () async {
      final apiClient = _FakeApiClient({
        AppStrings.loginTotpEnrollActivatePath: sessionPayload(
          token: 'enroll-access',
          refreshToken: 'enroll-refresh',
        )..addAll({
            'factor_type': 'AUTHENTICATOR_APP',
            'status': 'ENABLED',
            'invalidated_sessions': 0,
          }),
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final response = await repository.activateLoginTotpEnrollment(
        EnrollAdminTotpActivateRequest(
          challengeId: '64b1f0c8e4b0a1d2c3e4f567',
          code: '123456',
        ),
      );

      expect(apiClient.calls.single.authenticated, isFalse);
      expect(response.token, 'enroll-access');
      expect(response.refreshToken, 'enroll-refresh');
      expect(await storage.readToken(), 'enroll-access');
      expect(await storage.readRefreshToken(), 'enroll-refresh');
    });

    test('TOTP verification stores the same session payload', () async {
      final apiClient = _FakeApiClient({
        AppStrings.loginTotpVerifyPath: sessionPayload(
          token: 'totp-access',
          refreshToken: 'totp-refresh',
        ),
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final response = await repository.verifyLoginTotp(
        VerifyLoginTotpRequest(challengeId: 'totp-challenge', code: '123456'),
      );

      expect(response.token, 'totp-access');
      expect(response.refreshToken, 'totp-refresh');
      expect(await storage.readToken(), 'totp-access');
      expect(await storage.readRefreshToken(), 'totp-refresh');
    });

    test(
      'logout calls backend logout, revokes refresh token, and clears local data',
      () async {
        await storage.saveToken('access-token');
        await storage.saveRefreshToken('refresh-token');
        await storage.saveUser({'login_id': 'doctor@example.test'});
        await storage.saveAuthSession({'session_id': 'session-123'});

        final apiClient = _FakeApiClient({
          AppStrings.logoutPath: <String, dynamic>{},
          AppStrings.authRevokePath: <String, dynamic>{},
        });
        final repository = AuthRepository(
          apiClient: apiClient,
          secureStorage: storage,
        );

        await repository.logout();

        expect(apiClient.calls.map((call) => call.path), [
          AppStrings.logoutPath,
          AppStrings.authRevokePath,
        ]);
        expect(apiClient.calls.last.data, {'refresh_token': 'refresh-token'});
        expect(apiClient.calls.last.authenticated, isFalse);
        expect(await storage.readToken(), isNull);
        expect(await storage.readRefreshToken(), isNull);
        expect(await storage.readUser(), isNull);
        expect(await storage.readAuthSession(), isNull);
      },
    );

    test(
      'changePassword posts credentials and clears local session on success',
      () async {
        await storage.saveToken('access-token');
        await storage.saveRefreshToken('refresh-token');
        await storage.saveUser({
          'login_id': 'patient@example.test',
          'must_change_password': true,
        });
        await storage.saveAuthSession({'session_id': 'session-123'});

        final apiClient = _FakeApiClient({
          AppStrings.changePasswordPath: {
            'must_change_password': false,
            'password_expired': false,
            'invalidated_sessions': 1,
          },
        });
        final repository = AuthRepository(
          apiClient: apiClient,
          secureStorage: storage,
        );

        final result = await repository.changePassword(
          ChangePasswordRequest(
            currentPassword: 'TempPass!1',
            newPassword: 'NewStrong!2',
          ),
        );

        expect(apiClient.calls.single.path, AppStrings.changePasswordPath);
        expect(apiClient.calls.single.authenticated, isTrue);
        expect(apiClient.calls.single.data, {
          'current_password': 'TempPass!1',
          'new_password': 'NewStrong!2',
        });
        expect(result.mustChangePassword, isFalse);
        expect(result.invalidatedSessions, 1);
        expect(await storage.readToken(), isNull);
        expect(await storage.readRefreshToken(), isNull);
        expect(await storage.readUser(), isNull);
        expect(await storage.readAuthSession(), isNull);
      },
    );

    test('login surfaces must_change_password on the user model', () async {
      final payload = sessionPayload(
        token: 'access-token',
        refreshToken: 'refresh-token',
      );
      payload['user'] = {
        ...payload['user'] as Map<String, dynamic>,
        'must_change_password': true,
      };
      final apiClient = _FakeApiClient({AppStrings.loginPath: payload});
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final result = await repository.login(
        LoginRequest(loginId: 'patient@example.test', password: 'TempPass!1'),
      );

      expect(result.response?.user.mustChangePassword, isTrue);
    });

    test('refreshCurrentUser persists GET /auth/me user state', () async {
      await storage.saveUser({
        '_id': 'user-123',
        'login_id': 'doctor@example.test',
        'user_type': 'DOCTOR',
        'is_active': true,
      });
      final apiClient = _FakeApiClient({
        AppStrings.authMePath: {
          'user': {
            '_id': 'user-123',
            'login_id': 'doctor@example.test',
            'user_type': 'DOCTOR',
            'is_active': true,
            'must_change_password': true,
            'password_expired': true,
          },
        },
      });
      final repository = AuthRepository(
        apiClient: apiClient,
        secureStorage: storage,
      );

      final user = await repository.refreshCurrentUser();

      expect(apiClient.calls.single.path, AppStrings.authMePath);
      expect(user.mustChangePassword, isTrue);
      expect(user.passwordExpired, isTrue);
      expect(
        (await storage.readUser())?['must_change_password'],
        isTrue,
      );
    });
  });
}
