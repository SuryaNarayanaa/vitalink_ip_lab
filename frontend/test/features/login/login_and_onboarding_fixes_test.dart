import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/core/utils/inr_target_range.dart';
import 'package:frontend/core/utils/password_policy.dart';
import 'package:frontend/features/login/data/auth_repository.dart';
import 'package:frontend/features/login/login_page.dart';
import 'package:frontend/features/login/models/login_models.dart';
import 'package:frontend/features/onboarding/onboarding_page.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.loginResult})
    : super(
        apiClient: ApiClient(),
        secureStorage: AppDependencies.secureStorage,
      );

  final LoginResult? loginResult;
  LoginRequest? lastLoginRequest;
  int verifyTotpCalls = 0;

  @override
  Future<LoginResult> login(LoginRequest request) async {
    lastLoginRequest = request;
    return loginResult ??
        LoginResult.totpRequired(
          LoginTotpChallenge(
            challengeId: 'ch-default',
            factorType: 'TOTP',
            expiresAt: DateTime.now().add(const Duration(minutes: 5)),
            attemptsRemaining: 3,
          ),
        );
  }

  @override
  Future<LoginResponse> verifyLoginTotp(VerifyLoginTotpRequest request) async {
    verifyTotpCalls++;
    throw ApiException('Should not be called', kind: ApiErrorKind.badRequest);
  }
}

class _MemorySecureStorage extends SecureStorage {
  int markCompletedCount = 0;

  @override
  Future<void> markOnboardingCompleted() async {
    markCompletedCount++;
  }

  @override
  Future<String?> readToken() async => null;

  @override
  Future<Map<String, dynamic>?> readUser() async => null;
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() async => QueryCache.instance.clear());

  group('LoginPage fixes', () {
    testWidgets('preserves leading and trailing spaces in password on submit', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAuthRepository();
      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(home: LoginPage(authRepository: repo)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '  PAT001  ');
      await tester.enterText(find.byType(TextFormField).at(1), '  Secret1!  ');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(repo.lastLoginRequest, isNotNull);
      expect(repo.lastLoginRequest!.loginId, 'PAT001');
      expect(repo.lastLoginRequest!.password, '  Secret1!  ');
    });

    testWidgets('disables Verify and shows message when TOTP challenge cannot verify', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final expiredTotp = LoginTotpChallenge(
        challengeId: 'ch-1',
        factorType: 'TOTP',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 5)),
        attemptsRemaining: 0,
      );
      final repo = _FakeAuthRepository(
        loginResult: LoginResult.totpRequired(expiredTotp),
      );

      await tester.pumpWidget(
        QueryClientProvider(
          client: AppDependencies.createQueryClient(),
          child: MaterialApp(home: LoginPage(authRepository: repo)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'admin1');
      await tester.enterText(find.byType(TextFormField).at(1), 'AdminPass1!');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(
        find.text('This verification step expired. Return to login and try again.'),
        findsOneWidget,
      );

      final verifyButton = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(verifyButton.onPressed, isNull);
      expect(repo.verifyTotpCalls, 0);
    });
  });

  group('OnboardingPage fixes', () {
    testWidgets('scrolls safely in landscape and guards Skip against double-tap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = _MemorySecureStorage();
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            AppRoutes.patient: (_) => const Scaffold(body: Text('Patient Home')),
          },
          home: OnboardingPage(secureStorage: storage),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Double-tap Skip quickly.
      await tester.tap(find.text('Skip'));
      await tester.tap(find.text('Skip'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(storage.markCompletedCount, 1);
      expect(find.text('Patient Home'), findsOneWidget);
    });
  });

  group('InrTargetRange unit tests', () {
    test('resolves top-level bounds, nested medical_config, and defaults', () {
      final top = InrTargetRange.resolve({'target_inr_min': 2.5, 'target_inr_max': 3.5});
      expect(top.min, 2.5);
      expect(top.max, 3.5);

      final nested = InrTargetRange.resolve({
        'medical_config': {
          'target_inr': {'min': '1.8', 'max': '2.8'},
        },
      });
      expect(nested.min, 1.8);
      expect(nested.max, 2.8);

      final fallback = InrTargetRange.resolve({'target_inr_min': 3.5, 'target_inr_max': 2.0});
      expect(fallback.min, InrTargetRange.defaultMin);
      expect(fallback.max, InrTargetRange.defaultMax);
    });

    test('classifies status labels accurately', () {
      expect(
        InrTargetRange.statusLabel(2.5, isCritical: true, min: 2.0, max: 3.0),
        'CRITICAL',
      );
      expect(
        InrTargetRange.statusLabel(null, isCritical: false, min: 2.0, max: 3.0),
        'UNKNOWN',
      );
      expect(
        InrTargetRange.statusLabel(1.5, isCritical: false, min: 2.0, max: 3.0),
        'LOW',
      );
      expect(
        InrTargetRange.statusLabel(2.5, isCritical: false, min: 2.0, max: 3.0),
        'NORMAL',
      );
      expect(
        InrTargetRange.statusLabel(3.5, isCritical: false, min: 2.0, max: 3.0),
        'HIGH',
      );
    });
  });

  group('PasswordPolicy unit tests', () {
    test('accepts strong passwords and rejects weak ones', () {
      expect(PasswordPolicy.isStrong('StrongP@ss1'), isTrue);
      expect(PasswordPolicy.validateStrong('StrongP@ss1'), isNull);

      expect(PasswordPolicy.isStrong('weak'), isFalse);
      expect(PasswordPolicy.isStrong('alllowercase1!'), isFalse);
      expect(PasswordPolicy.isStrong('ALLUPPERCASE1!'), isFalse);
      expect(PasswordPolicy.isStrong('NoDigitsHere!'), isFalse);
      expect(PasswordPolicy.isStrong('NoSpecial123'), isFalse);

      expect(
        PasswordPolicy.validateStrong('', emptyMessage: 'Cannot be empty'),
        'Cannot be empty',
      );
      expect(
        PasswordPolicy.validateStrong('weak'),
        PasswordPolicy.requirementsHint,
      );
    });
  });
}
