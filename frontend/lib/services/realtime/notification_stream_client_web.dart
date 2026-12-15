// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import 'notification_stream_client_interface.dart';

class _WebNotificationStreamClient implements NotificationStreamClient {
  html.EventSource? _eventSource;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final List<({String name, html.EventListener listener})> _domListeners = [];

  @override
  Future<void> connect({
    required Uri uri,
    required String token,
    required StreamEventCallback onEvent,
    required void Function(Object error) onError,
    required void Function() onDone,
  }) async {
    await disconnect();

    Uri withTicket = uri;
    final existingTicket = uri.queryParameters['ticket'];
    if (existingTicket == null || existingTicket.isEmpty) {
      final ticketUri = uri.replace(
        path: uri.path.replaceFirst(RegExp(r'/stream$'), '/stream-ticket'),
      );
      final html.HttpRequest ticketResponse;
      try {
        ticketResponse = await html.HttpRequest.request(
          ticketUri.toString(),
          method: 'POST',
          requestHeaders: {'Authorization': 'Bearer $token'},
        );
      } catch (error) {
        final status = error is html.ProgressEvent &&
                error.target is html.HttpRequest
            ? (error.target as html.HttpRequest).status
            : null;
        if (status == 401 || status == 403) {
          throw StateError(
            'Notification stream ticket request unauthorized ($status)',
          );
        }
        rethrow;
      }
      final status = ticketResponse.status;
      if (status == 401 || status == 403) {
        throw StateError(
          'Notification stream ticket request unauthorized ($status)',
        );
      }
      final decoded = jsonDecode(ticketResponse.responseText ?? '');
      final ticket = decoded is Map
          ? ((decoded['data'] is Map ? decoded['data']['ticket'] : null) ??
              decoded['ticket'])
          : null;
      if (ticket is! String || ticket.isEmpty) {
        throw StateError('Notification stream ticket was not returned');
      }

      withTicket = uri.replace(queryParameters: {
        ...uri.queryParameters,
        'ticket': ticket,
      });
    }

    final es = html.EventSource(withTicket.toString());
    _eventSource = es;

    void listenNamedEvent(String name) {
      void listener(html.Event event) {
        if (event is html.MessageEvent) {
          onEvent(name, event.data?.toString() ?? '');
        }
      }

      es.addEventListener(name, listener);
      _domListeners.add((name: name, listener: listener));
    }

    listenNamedEvent('connected');
    listenNamedEvent('doctor_update');
    listenNamedEvent('notification');

    _subscriptions.addAll([
      es.onMessage.listen((event) {
        onEvent('message', event.data?.toString() ?? '');
      }),
      es.onError.listen((_) {
        final wasClosed = es.readyState == html.EventSource.CLOSED;
        // Close EventSource before notifying caller so browser auto-retry
        // does not race DoctorUpdateRealtimeService._scheduleReconnect().
        unawaited(disconnect());
        if (wasClosed) {
          onDone();
          return;
        }
        onError(StateError('Notification stream error'));
      }),
    ]);
  }

  @override
  Future<void> disconnect() async {
    final es = _eventSource;
    _eventSource = null;
    if (es != null) {
      for (final entry in _domListeners) {
        es.removeEventListener(entry.name, entry.listener);
      }
    }
    _domListeners.clear();
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    es?.close();
  }
}

NotificationStreamClient createPlatformNotificationStreamClient() =>
    _WebNotificationStreamClient();
