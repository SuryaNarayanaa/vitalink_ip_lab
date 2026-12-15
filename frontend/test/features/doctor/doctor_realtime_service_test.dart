import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/services/realtime/doctor_update_realtime_service.dart';
import 'package:frontend/services/realtime/notification_stream_client_interface.dart';

class _MemorySecureStorage extends SecureStorage {
  String? token;
  Map<String, dynamic>? user;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<Map<String, dynamic>?> readUser() async => user;
}

class _FakeStreamClient implements NotificationStreamClient {
  final List<Uri> connectedUris = [];
  final List<String> connectedTokens = [];
  int disconnectCount = 0;
  StreamEventCallback? lastOnEvent;
  void Function(Object error)? lastOnError;
  Object? Function(int attempt)? errorOnAttempt;
  int _attempt = 0;

  @override
  Future<void> connect({
    required Uri uri,
    required String token,
    required StreamEventCallback onEvent,
    required void Function(Object error) onError,
    required void Function() onDone,
  }) async {
    _attempt++;
    connectedUris.add(uri);
    connectedTokens.add(token);
    final err = errorOnAttempt?.call(_attempt);
    if (err != null) {
      throw err;
    }
    lastOnEvent = onEvent;
    lastOnError = onError;
  }

  @override
  Future<void> disconnect() async {
    disconnectCount++;
  }
}

void main() {
  group('DoctorUpdateRealtimeService', () {
    late _MemorySecureStorage storage;
    late _FakeStreamClient client;

    setUp(() {
      storage = _MemorySecureStorage()
        ..token = 'access-v1'
        ..user = {
          '_id': 'u1',
          'login_id': 'DOC01',
          'user_type': 'DOCTOR',
        };
      client = _FakeStreamClient();
    });

    test('web ticket mode fetches stream ticket and appends query parameter', () async {
      String? requestedTicketPath;
      final service = DoctorUpdateRealtimeService(
        secureStorage: storage,
        streamClient: client,
        useStreamTicket: true,
        streamTicketFetcher: (path) async {
          requestedTicketPath = path;
          return 'ticket-xyz';
        },
      );

      await service.start(onDoctorUpdate: () {});

      expect(requestedTicketPath, endsWith('/stream-ticket'));
      expect(client.connectedUris, hasLength(1));
      expect(client.connectedUris.single.queryParameters['ticket'], 'ticket-xyz');

      await service.stop();
    });

    test('IO mode refreshes via ticket endpoint on 401 and retries with new token', () async {
      var refreshCalls = 0;
      client.errorOnAttempt = (attempt) => attempt == 1
          ? const HttpException('Failed to connect to notification stream: 401')
          : null;

      final service = DoctorUpdateRealtimeService(
        secureStorage: storage,
        streamClient: client,
        useStreamTicket: false,
        streamTicketFetcher: (path) async {
          refreshCalls++;
          storage.token = 'access-v2';
          return 'unused-on-io';
        },
      );

      await service.start(onDoctorUpdate: () {});

      expect(refreshCalls, 1);
      expect(client.connectedTokens, ['access-v1', 'access-v2']);

      await service.stop();
    });

    test('reconnect() recovers after auth error when session is restored, but not after stop()', () async {
      client.errorOnAttempt = (attempt) => attempt == 1
          ? const HttpException('Failed to connect to notification stream: 403')
          : null;

      final service = DoctorUpdateRealtimeService(
        secureStorage: storage,
        streamClient: client,
        useStreamTicket: false,
      );

      var updateCount = 0;
      Map<String, dynamic>? receivedNotification;

      await service.start(
        onDoctorUpdate: () => updateCount++,
        onNotification: (n) => receivedNotification = n,
      );
      expect(client.connectedUris, hasLength(1));

      // Reconnect on app resume should succeed on attempt 2.
      await service.reconnect();
      expect(client.connectedUris, hasLength(2));

      client.lastOnEvent?.call('doctor_update', '{}');
      expect(updateCount, 1);

      client.lastOnEvent?.call(
        'notification',
        jsonEncode({'id': 'n1', 'type': 'CRITICAL_ALERT', 'title': 'Alert'}),
      );
      expect(receivedNotification?['type'], 'CRITICAL_ALERT');

      // After explicit stop(), reconnect() must be a no-op.
      await service.stop();
      await service.reconnect();
      expect(client.connectedUris, hasLength(2));
    });
  });
}
