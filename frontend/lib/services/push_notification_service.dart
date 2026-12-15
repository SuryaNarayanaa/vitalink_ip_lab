import 'package:frontend/core/config/app_properties.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/app/routers.dart';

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

/// Handles Android notification permission, FCM registration, and foreground banners.
class PushNotificationService {
  PushNotificationService({required ApiClient apiClient})
    : _apiClient = apiClient;

  final ApiClient _apiClient;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<RemoteMessage>? _onMessageSubscription;
  StreamSubscription<RemoteMessage>? _onMessageOpenedAppSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  String? _registeredFcmToken;
  String? _registeredTokenId;
  bool _initialized = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
        if (response.payload == 'dosage') {
          _openDosageScreen();
        } else if (response.payload == 'inr') {
          _openInrScreen();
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
    if (_isDosageReminder(message)) return 'dosage';
    if (message.data['route'] == 'patient-update-inr') return 'inr';
    return null;
  }

  void _handleRemoteMessage(RemoteMessage message) {
    if (_isDosageReminder(message)) {
      _openDosageScreen();
    } else if (message.data['route'] == 'patient-update-inr') {
      _openInrScreen();
    }
  }

  bool _isDosageReminder(RemoteMessage message) =>
      message.data['route'] == 'patient-take-dosage' ||
      message.data['reminderType'] == 'dosage';

  void _openDosageScreen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppRouter.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.patientTakeDosage,
        (route) => false,
      );
    });
  }

  void _openInrScreen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppRouter.navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.patientUpdateINR,
        (route) => false,
      );
    });
  }

  void dispose() {
    _onMessageSubscription?.cancel();
    _onMessageOpenedAppSubscription?.cancel();
    _tokenRefreshSubscription?.cancel();
  }
}
