import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/login/models/login_models.dart';
import 'package:frontend/services/realtime/notification_stream_client.dart';
import 'package:frontend/services/realtime/notification_stream_client_interface.dart';

typedef StreamTicketFetcher = Future<String?> Function(String ticketPath);

class DoctorUpdateRealtimeService {
  DoctorUpdateRealtimeService({
    SecureStorage? secureStorage,
    NotificationStreamClient? streamClient,
    ApiClient? apiClient,
    StreamTicketFetcher? streamTicketFetcher,
    bool? useStreamTicket,
  })  : _secureStorage = secureStorage ?? SecureStorage(),
        _streamClient = streamClient ?? createNotificationStreamClient(),
        _apiClient = apiClient,
        _streamTicketFetcher = streamTicketFetcher,
        _useStreamTicket = useStreamTicket ?? kIsWeb;

  final SecureStorage _secureStorage;
  final NotificationStreamClient _streamClient;
  final ApiClient? _apiClient;
  final StreamTicketFetcher? _streamTicketFetcher;
  final bool _useStreamTicket;

  VoidCallback? _onDoctorUpdate;
  void Function(Map<String, dynamic> notification)? _onNotification;
  Timer? _reconnectTimer;
  bool _started = false;
  bool _stoppedExplicitly = false;
  int _reconnectAttempt = 0;
  /// Bumped by [stop]/[start]/[reconnect] so stale in-flight [_connect] awaits cannot open a stream.
  int _connectionGeneration = 0;

  Future<void> start({
    required VoidCallback onDoctorUpdate,
    void Function(Map<String, dynamic> notification)? onNotification,
  }) async {
    _onDoctorUpdate = onDoctorUpdate;
    _onNotification = onNotification;
    _stoppedExplicitly = false;
    _started = true;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connectionGeneration++;
    await _connect();
  }

  /// Reconnects cleanly (e.g. on app resume) when callbacks are registered and
  /// a valid session exists in secure storage.
  Future<void> reconnect() async {
    if (_stoppedExplicitly) return;
    if (_onDoctorUpdate == null && _onNotification == null) return;
    _started = true;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connectionGeneration++;
    await _connect();
  }

  Future<void> stop() async {
    _started = false;
    _stoppedExplicitly = true;
    _connectionGeneration++;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _onDoctorUpdate = null;
    _onNotification = null;
    await _streamClient.disconnect();
  }

  Future<String?> _fetchTicket(String ticketPath) async {
    if (_streamTicketFetcher != null) {
      return _streamTicketFetcher(ticketPath);
    }
    final client = _apiClient ?? AppDependencies.apiClient;
    final data = await client.post(ticketPath, authenticated: true);
    final ticket = data['ticket'];
    if (ticket is String && ticket.isNotEmpty) {
      return ticket;
    }
    final nested = data['data'];
    if (nested is Map && nested['ticket'] is String) {
      final nestedTicket = nested['ticket'] as String;
      if (nestedTicket.isNotEmpty) return nestedTicket;
    }
    return null;
  }

  Future<void> _connect({bool hasAttemptedRefresh = false}) async {
    if (!_started) return;
    final generation = _connectionGeneration;

    final token = await _secureStorage.readToken();
    final userJson = await _secureStorage.readUser();

    if (!_started || generation != _connectionGeneration) return;
    if (token == null || token.isEmpty || userJson == null) {
      return;
    }

    final user = UserModel.fromJson(userJson);
    if (!user.isPatient && !user.isDoctor) {
      return;
    }

    final streamPath = user.isPatient
        ? AppStrings.patientNotificationStreamPath
        : AppStrings.doctorNotificationStreamPath;
    final ticketPath = streamPath.replaceFirst(RegExp(r'/stream$'), '/stream-ticket');
    var uri = Uri.parse('${AppStrings.apiBaseUrl}$streamPath');
    var activeToken = token;

    if (!_started || generation != _connectionGeneration) return;

    if (_useStreamTicket) {
      try {
        final ticket = await _fetchTicket(ticketPath);
        if (!_started || generation != _connectionGeneration) return;
        if (ticket == null || ticket.isEmpty) {
          throw StateError('Notification stream ticket was not returned');
        }
        uri = uri.replace(
          queryParameters: {
            ...uri.queryParameters,
            'ticket': ticket,
          },
        );
        // Re-read token in case ApiClient refreshed it during the ticket call.
        final refreshed = await _secureStorage.readToken();
        if (refreshed != null && refreshed.isNotEmpty) {
          activeToken = refreshed;
        }
      } catch (error) {
        if (!_started || generation != _connectionGeneration) return;
        if (error is UnsupportedError || _isAuthError(error)) {
          _started = false;
          return;
        }
        _scheduleReconnect();
        return;
      }
    }

    try {
      await _streamClient.connect(
        uri: uri,
        token: activeToken,
        onEvent: _handleEvent,
        onError: _handleStreamError,
        onDone: _scheduleReconnect,
      );
      if (!_started || generation != _connectionGeneration) {
        await _streamClient.disconnect();
        return;
      }
      _reconnectAttempt = 0;
    } catch (error) {
      if (!_started || generation != _connectionGeneration) return;
      if (error is UnsupportedError) {
        _started = false;
        return;
      }
      if (_isUnauthorizedError(error) && !hasAttemptedRefresh && !_useStreamTicket) {
        // Trigger ApiClient's single-flight refresh via the authenticated ticket
        // endpoint, then retry connecting with the refreshed access token.
        try {
          await _fetchTicket(ticketPath);
          if (!_started || generation != _connectionGeneration) return;
          final refreshedToken = await _secureStorage.readToken();
          if (refreshedToken != null && refreshedToken.isNotEmpty) {
            await _connect(hasAttemptedRefresh: true);
            return;
          }
        } catch (refreshError) {
          if (!_started || generation != _connectionGeneration) return;
          if (_isAuthError(refreshError)) {
            _started = false;
            return;
          }
          _scheduleReconnect();
          return;
        }
      }
      if (_isAuthError(error)) {
        _started = false;
        return;
      }
      _scheduleReconnect();
    }
  }

  void _handleEvent(String eventName, String rawData) {
    if (!_started) return;
    if (eventName == 'doctor_update') {
      _onDoctorUpdate?.call();
      return;
    }

    if (eventName == 'notification') {
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map<String, dynamic>) {
          if (decoded['type'] == 'DOCTOR_UPDATE') {
            _onDoctorUpdate?.call();
            return;
          }
          _onNotification?.call(decoded);
        }
      } catch (_) {
        // Ignore malformed stream payloads; reconnect logic will recover.
      }
    }
  }

  void _scheduleReconnect() {
    if (!_started) return;
    _reconnectTimer?.cancel();

    _reconnectAttempt += 1;
    final seconds = (_reconnectAttempt * 2).clamp(2, 30);
    _reconnectTimer = Timer(Duration(seconds: seconds), () {
      if (!_started) return;
      unawaited(_connect());
    });
  }

  bool _isUnauthorizedError(Object error) {
    if (error is ApiException) {
      return error.kind == ApiErrorKind.unauthorized || error.statusCode == 401;
    }
    final text = error.toString().toLowerCase();
    return text.contains('401') || text.contains('unauthorized');
  }

  bool _isAuthError(Object error) {
    if (error is ApiException) {
      return error.kind == ApiErrorKind.unauthorized ||
          error.kind == ApiErrorKind.forbidden ||
          error.statusCode == 401 ||
          error.statusCode == 403;
    }
    final text = error.toString().toLowerCase();
    return text.contains('401') ||
        text.contains('403') ||
        text.contains('unauthorized') ||
        text.contains('forbidden');
  }

  void _handleStreamError(Object error) {
    if (error is UnsupportedError) {
      _started = false;
      return;
    }
    if (_isAuthError(error)) {
      _started = false;
      return;
    }
    _scheduleReconnect();
  }
}
