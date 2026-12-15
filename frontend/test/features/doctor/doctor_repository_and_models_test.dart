import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/utils/phone_utils.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';
import 'package:frontend/features/doctor/models/patient_detail_model.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';

class _RecordingApiClient extends ApiClient {
  String? lastPath;
  String? lastMethod;
  Map<String, dynamic> nextGetResponse = <String, dynamic>{};
  Map<String, dynamic> nextRawResponse = <String, dynamic>{};

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    lastMethod = 'GET';
    lastPath = path;
    return nextGetResponse;
  }

  @override
  Future<Map<String, dynamic>> getRaw(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    lastMethod = 'GET_RAW';
    lastPath = path;
    return nextRawResponse;
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    lastMethod = 'PUT';
    lastPath = path;
    return <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
    bool authenticated = true,
    Map<String, String>? extraHeaders,
  }) async {
    lastMethod = 'PATCH';
    lastPath = path;
    return <String, dynamic>{};
  }
}

void main() {
  group('DoctorRepository', () {
    late _RecordingApiClient apiClient;
    late DoctorRepository repo;

    setUp(() {
      apiClient = _RecordingApiClient();
      repo = DoctorRepository(apiClient: apiClient);
    });

    test('URL-encodes opNumber, reportId, and notificationId in paths', () async {
      apiClient.nextGetResponse = {
        'patient': {'_id': '1', 'login_id': 'OP/123 #1'},
      };
      await repo.getPatientDetail('OP/123 #1');
      expect(apiClient.lastPath, endsWith('/OP%2F123%20%231'));

      await repo.updateReport('OP/123 #1', 'rep/45?x', {'notes': 'ok'});
      expect(apiClient.lastPath, endsWith('/OP%2F123%20%231/reports/rep%2F45%3Fx'));

      await repo.markNotificationAsRead('notif/99#a');
      expect(apiClient.lastPath, endsWith('/notif%2F99%23a/read'));
    });

    test('getNotifications preserves raw ISO created_at timestamp', () async {
      const iso = '2026-12-15T10:30:00.000Z';
      apiClient.nextRawResponse = {
        'data': {
          'notifications': [
            {
              '_id': 'n1',
              'title': 'New INR report',
              'message': 'Patient uploaded INR 2.4',
              'type': 'REPORT_AVAILABLE',
              'priority': 'HIGH',
              'is_read': false,
              'created_at': iso,
            },
          ],
          'unread_count': 1,
          'pagination': {'page': 1, 'total': 1, 'hasMore': false},
        },
      };

      final result = await repo.getNotifications();
      final list = result['notifications'] as List<Map<String, dynamic>>;
      expect(list, hasLength(1));
      expect(list.first['createdAt'], iso);
      expect(result['unreadCount'], 1);
    });

    test('throws malformedResponse ApiException on invalid list payloads', () async {
      apiClient.nextGetResponse = {'patients': 'not-a-list'};
      await expectLater(
        repo.getPatients(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.malformedResponse,
          ),
        ),
      );

      apiClient.nextGetResponse = {'inr_history': {'bad': true}};
      await expectLater(
        repo.getPatientReports('OP1'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.malformedResponse,
          ),
        ),
      );

      apiClient.nextGetResponse = {'doctors': null};
      await expectLater(
        repo.getDoctors(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.malformedResponse,
          ),
        ),
      );

      apiClient.nextRawResponse = {'data': {'notifications': 'bad'}};
      await expectLater(
        repo.getNotifications(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.malformedResponse,
          ),
        ),
      );
    });
  });

  group('Doctor models defensive coercion', () {
    test('DoctorProfileModel handles string counts and missing nested maps', () {
      final model = DoctorProfileModel.fromJson({
        'doctor': {
          '_id': 'doc-user-1',
          'profile_id': {
            '_id': 12345,
            'name': '  Dr. Rao  ',
            'department': '',
            'contact_number': '  ',
            'profile_picture_url': null,
          },
        },
        'patients_count': '14',
      });
      expect(model.id, '12345');
      expect(model.name, 'Dr. Rao');
      expect(model.department, 'General');
      expect(model.contactNumber, isNull);
      expect(model.profilePictureUrl, isNull);
      expect(model.patientsCount, 14);
    });

    test('PatientModel handles string/double age and missing demographics', () {
      final model = PatientModel.fromJson({
        '_id': 99,
        'login_id': 'OP99',
        'demographics': {'name': 'Asha', 'age': '42', 'gender': 'Female'},
        'attention': {'outside_target': true, 'reasons': ['reports_pending']},
      });
      expect(model.id, '99');
      expect(model.age, 42);
      expect(model.condition, 'Outside patient target');
      expect(model.attentionReasons, ['reports_pending']);

      final minimal = PatientModel.fromJson({'_id': '1'});
      expect(minimal.name, 'Unknown');
      expect(minimal.age, isNull);
    });

    test('PatientDetailModel coerces numeric strings and non-list health_logs', () {
      final detail = PatientDetailModel.fromJson({
        '_id': 'p1',
        'login_id': 'OP1',
        'demographics': {'name': 'Ravi', 'age': 55.0},
        'health_logs': 'invalid',
      });
      expect(detail.age, 55);
      expect(detail.healthLogs, isEmpty);
    });
  });

  group('PhoneUtils.formatForApi', () {
    test('formats valid 10-digit Indian mobiles and rejects invalid input', () {
      expect(PhoneUtils.formatForApi('9876543210'), '+919876543210');
      expect(PhoneUtils.formatForApi('+91 98765 43210'), '+919876543210');
      expect(PhoneUtils.formatForApi('09876543210'), '+919876543210');
      expect(PhoneUtils.formatForApi(''), isNull);
      expect(PhoneUtils.formatForApi('12345'), isNull);
      expect(PhoneUtils.formatForApi('5123456789'), isNull);
      expect(PhoneUtils.formatForApi('abcdefghij'), isNull);
    });
  });
}
