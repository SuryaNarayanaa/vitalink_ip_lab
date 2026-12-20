import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/login/models/login_models.dart';
import 'package:frontend/features/notifications/notification_destination.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';

AndroidNotificationChannel get _androidChannel => AndroidNotificationChannel(
  'vitalink_updates',
  AppCopy.text('notification.channelName'),
  description: AppCopy.text('text.updates_from_your_care_team_8a1059a2'),
  importance: Importance.high,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class _PendingPushTap {
  const _PendingPushTap({
    this.notificationId,
    this.legacyRoute,
    this.legacyReminderType,
  });

  final String? notificationId;
  final String? legacyRoute;
  final String? legacyReminderType;
}

typedef PushNavigateCallback =
    void Function(String route, {Object? arguments});

/// Handles Android notification permission, FCM registration, foreground banners,
/// and authenticated deep-linking from opaque `notification_id` push payloads.
class PushNotificationService {
  PushNotificationService({
    required ApiClient apiClient,
    SecureStorage? secureStorage,
    PatientRepository? patientRepository,
    DoctorRepository? doctorRepository,
    PushNavigateCallback? onNavigate,
  }) : _apiClient = apiClient,
       _secureStorage = secureStorage,
       _patientRepository = patientRepository,
       _doctorRepository = doctorRepository,
       _onNavigate = onNavigate;

  final ApiClient _apiClient;
  final SecureStorage? _secureStorage;
  final PatientRepository? _patientRepository;
  final DoctorRepository? _doctorRepository;
  final PushNavigateCallback? _onNavigate;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<RemoteMessage>? _onMessageSubscription;
  StreamSubscription<RemoteMessage>? _onMessageOpenedAppSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  String? _registeredFcmToken;
  String? _registeredTokenId;
  bool _initialized = false;
  _PendingPushTap? _pendingTap;

  SecureStorage get _storage => _secureStorage ?? AppDependencies.secureStorage;
  PatientRepository get _patientRepo =>
      _patientRepository ?? AppDependencies.patientRepository;
  DoctorRepository get _doctorRepo =>
      _doctorRepository ?? AppDependencies.doctorRepository;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get hasPendingNotificationTap => _pendingTap != null;

  void clearPendingNotificationTap() {
    _pendingTap = null;
  }

  Future<void> initialize() async {
    if (!_isAndroid || _initialized) return;
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/launcher_icon'),
    );
    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload?.trim() ?? '';
        if (payload.isEmpty) return;
        if (payload.startsWith('nid:')) {
          unawaited(
            handlePushTapData({'notification_id': payload.substring(4)}),
          );
        } else if (payload == 'dosage') {
          unawaited(handlePushTapData({'route': 'patient-take-dosage'}));
        } else if (payload == 'inr') {
          unawaited(handlePushTapData({'route': 'patient-update-inr'}));
        }
      },
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_androidChannel);

    _onMessageSubscription = FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );
    _onMessageOpenedAppSubscription = FirebaseMessaging.onMessageOpenedApp
        .listen(_handleRemoteMessage);
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) _handleRemoteMessage(initialMessage);
    _tokenRefreshSubscription = FirebaseMessaging.instance.onTokenRefresh
        .listen(
          (token) => unawaited(_registerToken(token)),
          onError: (Object error, StackTrace stackTrace) =>
              debugPrint('FCM token refresh failed: $error'),
        );
    _initialized = true;
  }

  /// Call after login, once requests can be authenticated as the current user.
  Future<void> registerCurrentDevice() async {
    if (!_isAndroid) return;
    try {
      await initialize();
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        debugPrint('Push notification permission was not granted.');
        return;
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) await _registerToken(token);
    } catch (error, stackTrace) {
      // Push registration must never block a successful sign-in.
      debugPrint('Push notification setup failed: $error\n$stackTrace');
    }
  }

  Future<void> _registerToken(String token) async {
    _registeredFcmToken = token;
    try {
      final response = await _apiClient.post(
        AppStrings.deviceRegisterPath,
        data: {'fcm_token': token, 'platform': 'android'},
      );
      final tokenId = response['token_id']?.toString();
      if (tokenId != null && tokenId.isNotEmpty) {
        _registeredTokenId = tokenId;
      }
    } catch (error) {
      // Login retries this after an offline or pre-auth token refresh.
      debugPrint('FCM token registration failed: $error');
    }
  }

  /// Best-effort deregistration called before clearing local credentials on logout.
  Future<void> unregisterToken() async {
    clearPendingNotificationTap();
    final tokenId = _registeredTokenId;
    String? fcmToken = _registeredFcmToken;
    _registeredTokenId = null;
    _registeredFcmToken = null;
    try {
      if (tokenId != null && tokenId.isNotEmpty) {
        await _apiClient.delete('${AppStrings.apiPathPrefix}/devices/$tokenId');
        return;
      }
      if ((fcmToken == null || fcmToken.isEmpty) &&
          _isAndroid &&
          _initialized) {
        fcmToken = await FirebaseMessaging.instance.getToken();
      }
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await _apiClient.delete(
          '${AppStrings.apiPathPrefix}/devices',
          data: {'fcm_token': fcmToken},
        );
      }
    } catch (error) {
      debugPrint('FCM token unregister failed: $error');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      notification.hashCode,
      notification.title ?? AppCopy.text('notification.push.title'),
      notification.body ?? '',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'vitalink_updates',
          AppCopy.text('notification.channelName'),
          channelDescription: AppCopy.text(
            'text.updates_from_your_care_team_8a1059a2',
          ),
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: _payloadForMessage(message),
    );
  }

  String? _payloadForMessage(RemoteMessage message) {
    final notificationId = message.data['notification_id']?.toString().trim();
    if (notificationId != null && notificationId.isNotEmpty) {
      return 'nid:$notificationId';
    }
    if (_isDosageReminder(message.data)) return 'dosage';
    if (message.data['route'] == 'patient-update-inr') return 'inr';
    return null;
  }

  void _handleRemoteMessage(RemoteMessage message) {
    unawaited(handlePushTapData(message.data));
  }

  bool _isDosageReminder(Map<String, dynamic> data) =>
      data['route'] == 'patient-take-dosage' ||
      data['reminderType'] == 'dosage';

  /// Entry point for push notification taps (remote or foreground local).
  /// Defers during bootstrap/cold-start and enforces authentication and role
  /// authorization before opening any destination.
  Future<bool> handlePushTapData(Map<String, dynamic> data) async {
    final notificationId = data['notification_id']?.toString().trim();
    final legacyRoute = data['route']?.toString().trim();
    final legacyReminderType = data['reminderType']?.toString().trim();
    if ((notificationId == null || notificationId.isEmpty) &&
        (legacyRoute == null || legacyRoute.isEmpty) &&
        (legacyReminderType == null || legacyReminderType.isEmpty)) {
      return false;
    }

    final tap = _PendingPushTap(
      notificationId: notificationId,
      legacyRoute: legacyRoute,
      legacyReminderType: legacyReminderType,
    );

    final isBootstrapping =
        _onNavigate == null &&
        (AppRouter.navigatorKey.currentState == null ||
            AppRouter.routeTracker.currentName == AppRoutes.sessionBootstrap ||
            AppRouter.routeTracker.currentName == '/');
    if (isBootstrapping) {
      _pendingTap = tap;
      return false;
    }

    return _dispatchTapIfAuthorized(tap);
  }

  /// Consumes a cold-start push tap once [SessionBootstrapPage] has verified
  /// an active, password-compliant session.
  Future<bool> consumePendingNotificationTap() async {
    final pending = _pendingTap;
    _pendingTap = null;
    if (pending == null) return false;
    return _dispatchTapIfAuthorized(pending);
  }

  Future<bool> _dispatchTapIfAuthorized(_PendingPushTap tap) async {
    final token = await _storage.readToken();
    final userJson = await _storage.readUser();
    if (token == null || token.isEmpty || userJson == null) {
      return false;
    }

    final user = UserModel.fromJson(userJson);
    if (!user.isActive || user.mustChangePassword) {
      return false;
    }

    if (user.isPatient) {
      return _routePatientTap(tap);
    }
    if (user.isDoctor) {
      return _routeDoctorTap(tap);
    }
    return false;
  }

  Future<bool> _routePatientTap(_PendingPushTap tap) async {
    final notificationId = tap.notificationId;
    if (notificationId != null && notificationId.isNotEmpty) {
      try {
        final page = await _patientRepo.getNotifications(page: 1, limit: 20);
        final list =
            (page['notifications'] as List?)?.whereType<Map>().toList() ??
            const [];
        Map<String, dynamic>? match;
        for (final raw in list) {
          final row = Map<String, dynamic>.from(raw);
          if (row['id']?.toString() == notificationId) {
            match = row;
            break;
          }
        }
        if (match != null) {
          if (match['isRead'] != true) {
            unawaited(
              _patientRepo
                  .markNotificationAsRead(notificationId)
                  .catchError((_) {}),
            );
          }
          final destination = resolveNotificationDestination(
            match,
            forDoctor: false,
          );
          if (destination is PatientNotificationDestination) {
            _navigate(AppRoutes.patient, arguments: destination);
            return true;
          }
        }
      } catch (error) {
        debugPrint('Could not resolve patient notification $notificationId: $error');
      }
      _navigate(AppRoutes.patientNotifications);
      return true;
    }

    final legacyDestination = resolveNotificationDestination({
      'data': {
        if (tap.legacyRoute != null) 'route': tap.legacyRoute,
        if (tap.legacyReminderType != null)
          'reminderType': tap.legacyReminderType,
      },
    }, forDoctor: false);
    if (legacyDestination is PatientNotificationDestination) {
      _navigate(AppRoutes.patient, arguments: legacyDestination);
      return true;
    }
    return false;
  }

  Future<bool> _routeDoctorTap(_PendingPushTap tap) async {
    final notificationId = tap.notificationId;
    if (notificationId == null || notificationId.isEmpty) {
      return false;
    }
    try {
      final page = await _doctorRepo.getNotifications(page: 1, limit: 20);
      final list =
          (page['notifications'] as List?)?.whereType<Map>().toList() ??
          const [];
      Map<String, dynamic>? match;
      for (final raw in list) {
        final row = Map<String, dynamic>.from(raw);
        if (row['id']?.toString() == notificationId) {
          match = row;
          break;
        }
      }
      if (match != null) {
        if (match['isRead'] != true) {
          unawaited(
            _doctorRepo
                .markNotificationAsRead(notificationId)
                .catchError((_) {}),
          );
        }
        final destination = resolveNotificationDestination(
          match,
          forDoctor: true,
        );
        if (destination is DoctorNotificationDestination) {
          _navigate(AppRoutes.doctorDashboard, arguments: destination);
          return true;
        }
      }
    } catch (error) {
      debugPrint('Could not resolve doctor notification $notificationId: $error');
    }
    _navigate(AppRoutes.doctorNotifications);
    return true;
  }

  void _navigate(String route, {Object? arguments}) {
    final custom = _onNavigate;
    if (custom != null) {
      custom(route, arguments: arguments);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppRouter.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        route,
        (r) => false,
        arguments: arguments,
      );
    });
  }

  void dispose() {
    _onMessageSubscription?.cancel();
    _onMessageOpenedAppSubscription?.cancel();
    _tokenRefreshSubscription?.cancel();
  }
}
