import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';

class _NullSecureStorage extends SecureStorage {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Map<String, dynamic> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final payload = handler(options);
    return ResponseBody.fromString(
      _encodeJson(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

String _encodeJson(dynamic value) {
  if (value == null) return 'null';
  if (value is bool || value is num) return value.toString();
  if (value is String) {
    final escaped = value
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll('\n', r'\n');
    return '"$escaped"';
  }
  if (value is List) {
    return '[${value.map(_encodeJson).join(',')}]';
  }
  if (value is Map) {
    final entries = value.entries
        .map((e) => '${_encodeJson(e.key.toString())}:${_encodeJson(e.value)}')
        .join(',');
    return '{$entries}';
  }
  return _encodeJson(value.toString());
}

PatientRepository _repoWithResponses(
  Map<String, dynamic> Function(RequestOptions options) handler,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = _StubAdapter(handler);
  return PatientRepository(
    apiClient: ApiClient(dio: dio, secureStorage: _NullSecureStorage()),
  );
}

void main() {
  group('PatientRepository notifications, defensive casts & date formatting', () {
    test('getNotifications preserves raw ISO created_at for time-ago parsing', () async {
      const iso = '2026-11-13T10:30:00.000Z';
      final repo = _repoWithResponses(
        (_) => {
          'success': true,
          'data': {
            'unread_count': 1,
            'notifications': [
              {
                '_id': 'n1',
                'title': 'Dose updated',
                'message': 'Check your schedule',
                'type': 'DOCTOR_UPDATE',
                'priority': 'HIGH',
                'is_read': false,
                'created_at': iso,
              },
            ],
            'pagination': {'page': 1, 'limit': 20},
          },
        },
      );

      final result = await repo.getNotifications();
      final items = result['notifications'] as List<Map<String, dynamic>>;
      expect(items, hasLength(1));
      expect(items.first['createdAt'], iso);
      expect(result['unreadCount'], 1);
    });

    test('getMissedDoses coerces non-string list elements safely', () async {
      final repo = _repoWithResponses(
        (_) => {
          'success': true,
          'data': {
            'recent_missed_doses': ['12-11-2026', 20261111],
            'missed_doses': ['01-10-2026'],
          },
        },
      );

      final result = await repo.getMissedDoses();
      expect(result['recent_missed_doses'], ['12-11-2026', '20261111']);
      expect(result['missed_doses'], ['01-10-2026']);
    });

    test('getINRHistory handles string inr_value and skips malformed items', () async {
      final repo = _repoWithResponses(
        (_) => {
          'success': true,
          'data': {
            'report': {
              'medical_config': {
                'target_inr': {'min': 2.0, 'max': 3.0},
              },
              'inr_history': [
                {
                  '_id': 'r1',
                  'test_date': '2026-11-12',
                  'inr_value': '2.6',
                  'is_critical': false,
                },
                'not-a-map',
              ],
            },
          },
        },
      );

      final history = await repo.getINRHistory();
      expect(history, hasLength(1));
      expect(history.first['inr'], 2.6);
      expect(history.first['status'], 'Normal');
      expect(history.first['date'], '12-11-2026');
    });

    test('formatDate keeps YYYY-MM-DD timezone-neutral and converts ISO timestamps to local', () {
      final repo = PatientRepository(apiClient: ApiClient());
      expect(repo.formatDate('2026-11-13'), '13-11-2026');
      expect(repo.formatDate(null), 'N/A');

      const iso = '2026-11-13T18:45:00.000Z';
      final expectedLocal = DateTime.parse(iso).toLocal();
      final expected =
          '${expectedLocal.day.toString().padLeft(2, '0')}-${expectedLocal.month.toString().padLeft(2, '0')}-${expectedLocal.year}';
      expect(repo.formatDate(iso), expected);
    });

    test('getLatestINRData breaks equal test_date ties using uploaded_at', () async {
      final repo = _repoWithResponses(
        (_) => {
          'success': true,
          'data': {
            'report': {
              'inr_history': [
                {
                  '_id': 'older-upload',
                  'test_date': '2026-11-13',
                  'uploaded_at': '2026-11-13T08:00:00.000Z',
                  'inr_value': 2.1,
                  'is_critical': false,
                },
                {
                  '_id': 'newer-upload',
                  'test_date': '2026-11-13',
                  'uploaded_at': '2026-11-13T15:30:00.000Z',
                  'inr_value': 3.4,
                  'is_critical': true,
                },
              ],
            },
          },
        },
      );

      final latest = await repo.getLatestINRData();
      expect(latest['hasData'], isTrue);
      expect(latest['value'], 3.4);
      expect(latest['isCritical'], isTrue);
    });

    test('submitINRReport throws when fileName is set without fileBytes', () async {
      final repo = PatientRepository(apiClient: ApiClient());
      await expectLater(
        () => repo.submitINRReport(
          inrValue: '2.5',
          testDate: '13-11-2026',
          fileBytes: null,
          fileName: 'lab.pdf',
        ),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('PatientRepository.getPrescriptions regression (migrated from PatientService)', () {
    test('returns only the patient therapy drug and never hardcodes Aspirin', () async {
      final repo = _repoWithResponses(
        (_) => {
          'success': true,
          'data': {
            'report': {
              'medical_config': {
                'therapy_drug': 'Acenocoumarol',
                'therapy_start_date': '2026-01-10',
                'instructions': ['Take at 6 PM'],
              },
              'weekly_dosage': {'monday': 3},
            },
          },
        },
      );

      final prescriptions = await repo.getPrescriptions();
      expect(prescriptions, hasLength(1));
      expect(prescriptions.first['drug'], 'Acenocoumarol');
      expect(prescriptions.first['dosage'], '3mg');
      expect(prescriptions.first['frequency'], 'As per schedule');
      expect(prescriptions.first['startDate'], '10-01-2026');
      expect(prescriptions.first['instructions'], 'Take at 6 PM');
      expect(
        prescriptions.any((p) => p['drug']?.toString().contains('Aspirin') ?? false),
        isFalse,
      );
    });

    test('returns empty list when therapy_drug is null', () async {
      final repo = _repoWithResponses(
        (_) => {
          'success': true,
          'data': {
            'report': {
              'medical_config': {'therapy_drug': null},
              'weekly_dosage': {},
            },
          },
        },
      );

      final prescriptions = await repo.getPrescriptions();
      expect(prescriptions, isEmpty);
    });
  });
}
