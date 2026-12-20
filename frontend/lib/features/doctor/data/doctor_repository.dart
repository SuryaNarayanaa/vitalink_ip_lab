import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';
import 'package:frontend/features/doctor/models/patient_detail_model.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';

class DoctorRepository {
  DoctorRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  String _encode(String value) => Uri.encodeComponent(value);

  Future<List<PatientModel>> getPatients() async {
    final response = await _apiClient.get(AppStrings.doctorPatientsPath);
    final patients = response['patients'];
    if (patients is! List) {
      throw ApiException(
        AppCopy.label('Patients payload is malformed'),
        kind: ApiErrorKind.malformedResponse,
      );
    }
    return patients
        .whereType<Map>()
        .map((e) => PatientModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> addPatient(Map<String, dynamic> payload) async {
    return _apiClient.post(AppStrings.doctorPatientsPath, data: payload);
  }

  Future<DoctorProfileModel> getDoctorProfile() async {
    final response = await _apiClient.get(AppStrings.doctorProfilePath);
    return DoctorProfileModel.fromJson(response);
  }

  Future<PatientDetailModel> getPatientDetail(String opNumber) async {
    final encodedOp = _encode(opNumber);
    final response = await _apiClient.get(
      '${AppStrings.doctorPatientsPath}/$encodedOp',
    );
    final patient = response['patient'];
    if (patient is! Map) {
      throw ApiException(
        AppCopy.label('Patient detail payload is incomplete'),
        kind: ApiErrorKind.malformedResponse,
      );
    }
    // Coerce map typing so nested health_logs survive Dio/JSON decode shapes.
    return PatientDetailModel.fromJson(Map<String, dynamic>.from(patient));
  }

  Future<void> updatePatientDosage(
    String opNumber,
    Map<String, dynamic> prescription,
  ) async {
    final encodedOp = _encode(opNumber);
    await _apiClient.put(
      '${AppStrings.doctorPatientsPath}/$encodedOp/dosage',
      data: {'prescription': prescription},
    );
  }

  Future<void> updateNextReview(String opNumber, String date) async {
    final encodedOp = _encode(opNumber);
    await _apiClient.put(
      '${AppStrings.doctorPatientsPath}/$encodedOp/config',
      data: {'date': date},
    );
  }

  Future<List<dynamic>> getPatientReports(
    String opNumber, {
    bool includeUrls = false,
  }) async {
    final encodedOp = _encode(opNumber);
    final response = await _apiClient.get(
      '${AppStrings.doctorPatientsPath}/$encodedOp/reports',
      queryParameters: includeUrls ? const {'include_urls': 'true'} : null,
    );
    final inrHistory = response['inr_history'];
    if (inrHistory is! List) {
      throw ApiException(
        AppCopy.label('Patient reports payload is malformed'),
        kind: ApiErrorKind.malformedResponse,
      );
    }
    return inrHistory
        .map((e) => e is Map ? Map<String, dynamic>.from(e) : e)
        .toList();
  }

  Future<void> updateReport(
    String opNumber,
    String reportId,
    Map<String, dynamic> data,
  ) async {
    final encodedOp = _encode(opNumber);
    final encodedReportId = _encode(reportId);
    await _apiClient.put(
      '${AppStrings.doctorPatientsPath}/$encodedOp/reports/$encodedReportId',
      data: data,
    );
  }

  Future<void> reassignPatient(String opNumber, String newDoctorId) async {
    final encodedOp = _encode(opNumber);
    await _apiClient.patch(
      '${AppStrings.doctorPatientsPath}/$encodedOp/reassign',
      data: {'new_doctor_id': newDoctorId},
    );
  }

  Future<List<dynamic>> getDoctors() async {
    final response = await _apiClient.get(AppStrings.doctorGetDoctorsPath);
    final doctors = response['doctors'];
    if (doctors is! List) {
      throw ApiException(
        AppCopy.label('Doctors list payload is malformed'),
        kind: ApiErrorKind.malformedResponse,
      );
    }
    return doctors
        .map((e) => e is Map ? Map<String, dynamic>.from(e) : e)
        .toList();
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    await _apiClient.put(AppStrings.doctorProfilePath, data: data);
  }

  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async {
    final raw = await _apiClient.getRaw(
      AppStrings.doctorNotificationsPath,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (isRead != null) 'is_read': isRead.toString(),
      },
    );

    final rawData = raw['data'];
    if (rawData is! Map) {
      throw ApiException(
        AppCopy.label('Notifications payload is malformed'),
        kind: ApiErrorKind.malformedResponse,
      );
    }
    final data = Map<String, dynamic>.from(rawData);
    final rawList = data['notifications'];
    if (rawList is! List) {
      throw ApiException(
        AppCopy.label('Notifications list payload is malformed'),
        kind: ApiErrorKind.malformedResponse,
      );
    }
    final notifications = rawList.whereType<Map>().map((item) {
      final row = Map<String, dynamic>.from(item);
      return {
        'id': row['_id']?.toString() ?? '',
        'data': row['data'],
        'title': row['title']?.toString() ?? AppCopy.label('Notification'),
        'message': row['message']?.toString() ?? '',
        'type': row['type']?.toString() ?? 'GENERAL',
        'priority': row['priority']?.toString() ?? 'MEDIUM',
        'isRead': row['is_read'] == true,
        'createdAt': row['created_at']?.toString() ?? '',
      };
    }).toList();

    final pagination = data['pagination'] is Map
        ? Map<String, dynamic>.from(data['pagination'] as Map)
        : <String, dynamic>{};

    return {
      'notifications': notifications,
      'unreadCount': (data['unread_count'] as num?)?.toInt() ?? 0,
      'pagination': pagination,
    };
  }

  Future<int> getNotificationsUnreadCount() async {
    final data =
        await _apiClient.get(AppStrings.doctorNotificationsUnreadPath);
    return (data['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    final encodedId = _encode(notificationId);
    await _apiClient.patch(
      '${AppStrings.doctorNotificationsPath}/$encodedId/read',
    );
  }

  Future<void> markAllNotificationsAsRead() async {
    await _apiClient.patch('${AppStrings.doctorNotificationsPath}/read-all');
  }
}
