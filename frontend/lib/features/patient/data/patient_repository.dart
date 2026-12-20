import 'package:frontend/core/config/symptoms.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:dio/dio.dart';
import 'package:frontend/core/constants/strings.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/utils/inr_target_range.dart';

class PatientRepository {
  PatientRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  /// Coalesces concurrent `GET /reports` callers into a single in-flight request.
  _InFlightReportLoad? _inFlightReport;

  /// Bumped when report-derived data is known stale (e.g. after INR submit).
  /// Shared waiters only accept a result if the in-flight load started at the
  /// generation they require.
  int _reportGeneration = 0;
  int _sessionGeneration = 0;

  /// Patient self-service profile update.
  ///
  /// Backend [updateProfileSchema] is strict and only accepts [demographics]
  /// (and optional medical_history). Do not send medical_config — therapy
  /// fields are clinician-maintained and rejected with "Validation failed".
  Future<void> updateProfile({
    required Map<String, dynamic> demographics,
  }) async {
    await _apiClient.put(
      '$_patientBasePath/profile',
      data: <String, dynamic>{'demographics': demographics},
    );
  }

  static const String _patientBasePath = '${AppStrings.apiPathPrefix}/patient';

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _apiClient.getRaw('$_patientBasePath/profile');
    return _parseProfile(_asStringKeyMap(response['data']) ?? response);
  }

  /// Read the identity, care plan and trend from one profile snapshot.
  Future<Map<String, dynamic>> getHomeData() async {
    while (true) {
      final generation = _reportGeneration;
      final session = _sessionGeneration;
      final Map<String, dynamic> response;
      try {
        response = await _apiClient.getRaw(
          '$_patientBasePath/profile',
          queryParameters: const {'view': 'home'},
        );
      } catch (_) {
        if (session == _sessionGeneration && generation != _reportGeneration) {
          continue;
        }
        rethrow;
      }
      if (session != _sessionGeneration) {
        throw StateError(AppCopy.label('Patient session changed'));
      }
      if (generation != _reportGeneration) continue;

      final data = _asStringKeyMap(response['data']) ?? response;
      final profile = _parseProfile(data);
      final patient = _asStringKeyMap(data['patient']);
      final snapshot = _asStringKeyMap(patient?['profile_id']);
      final latest = _parseLatestINRData(snapshot);
      final todayDose = _asStringKeyMap(data['today_dose']);
      return {
        'profile': profile,
        'history': _parseINRHistory(snapshot, includeFileUrls: false),
        'latestINR': latest['value'],
        'latestINRDate': latest['date'],
        'latestINRHasData': latest['hasData'],
        if (todayDose != null) 'todayDose': todayDose,
      };
    }
  }

  Map<String, dynamic> _parseProfile(Map<String, dynamic> data) {
    final patient = _asStringKeyMap(data['patient']);
    if (patient == null || patient['profile_id'] == null) {
      throw Exception(AppCopy.label('Profile data is incomplete'));
    }

    final profile =
        _asStringKeyMap(patient['profile_id']) ?? <String, dynamic>{};
    final demographics =
        _asStringKeyMap(profile['demographics']) ?? <String, dynamic>{};
    final medicalConfig =
        _asStringKeyMap(profile['medical_config']) ?? <String, dynamic>{};
    final targetInr =
        _asStringKeyMap(medicalConfig['target_inr']) ?? <String, dynamic>{};

    String doctorName = AppCopy.label('Unassigned');
    String doctorPhone = 'N/A';
    final doctorUser = _asStringKeyMap(profile['assigned_doctor_id']);
    if (doctorUser != null) {
      final doctorProfile = _asStringKeyMap(doctorUser['profile_id']);
      if (doctorProfile != null) {
        doctorName = doctorProfile['name']?.toString() ?? AppCopy.label('Unassigned');
        doctorPhone = doctorProfile['contact_number']?.toString() ?? 'N/A';
      }
    }

    final nextOfKin =
        _asStringKeyMap(demographics['next_of_kin']) ?? <String, dynamic>{};

    final doctorUpdates = _asStringKeyMap(data['doctor_updates']);

    final healthLogs = normalizeHealthLogs(profile['health_logs']);

    return {
      'name': demographics['name'] ?? AppCopy.label('Patient'),
      'opNumber': patient['login_id'] ?? patient['_id'] ?? 'N/A',
      'age': demographics['age'] ?? 0,
      'gender': demographics['gender'] ?? 'N/A',
      'phone': demographics['phone'] ?? 'N/A',
      'targetINR': '${targetInr['min'] ?? 2.0} - ${targetInr['max'] ?? 3.0}',
      'nextReviewDate': formatDate(medicalConfig['next_review_date']),
      'therapyDrug': medicalConfig['therapy_drug'] ?? 'N/A',
      'therapyStartDate': formatDate(medicalConfig['therapy_start_date']),
      'doctorName': doctorName,
      'doctorPhone': doctorPhone,
      // Caregiver form field maps to next_of_kin.relation; kin name to .name.
      'caregiver': nextOfKin['relation'] ?? 'N/A',
      'kinName': nextOfKin['name'] ?? 'N/A',
      'kinRelation': nextOfKin['relation'] ?? 'N/A',
      'kinPhone': nextOfKin['phone'] ?? 'N/A',
      'instructions': medicalConfig['instructions'] ?? [],
      'weeklyDosage': profile['weekly_dosage'] ?? {},
      'targetINRMin': targetInr['min'],
      'targetINRMax': targetInr['max'],
      'healthLogs': healthLogs,
      // Flatten latest log per type for home / monitoring cards.
      'sideEffects':
          healthLogDescription(healthLogs, 'SIDE_EFFECT') ?? AppCopy.label('None Reported'),
      'lifestyleChanges':
          healthLogDescription(healthLogs, 'LIFESTYLE') ?? AppCopy.label('Not recorded'),
      'otherMedication':
          healthLogDescription(healthLogs, 'OTHER_MEDS') ?? AppCopy.label('Not recorded'),
      'prolongedIllness':
          healthLogDescription(healthLogs, 'ILLNESS') ?? AppCopy.label('Not recorded'),
      'medicalHistory': profile['medical_history'] ?? [],
      'doctorUpdatesUnreadCount': doctorUpdates?['unread_count'] ?? 0,
      'latestDoctorUpdate': doctorUpdates?['latest'],
      'profilePictureUrl': _nonEmptyString(profile['profile_picture_url']),
    };
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  /// Coerce API map payloads that may not be typed as [Map<String, dynamic>].
  static Map<String, dynamic>? _asStringKeyMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  /// Normalize health_logs from profile payloads (list of typed entries).
  static List<Map<String, dynamic>> normalizeHealthLogs(dynamic raw) {
    if (raw is! List) return const [];
    final logs = <Map<String, dynamic>>[];
    for (final item in raw) {
      final map = _asStringKeyMap(item);
      if (map != null) logs.add(map);
    }
    return logs;
  }

  /// Latest description for a health-log type (backend keeps one entry per type).
  static String? healthLogDescription(List<dynamic> logs, String type) {
    for (final log in logs) {
      final map = log is Map<String, dynamic>
          ? log
          : (log is Map ? Map<String, dynamic>.from(log) : null);
      if (map == null) continue;
      if (map['type']?.toString() != type) continue;
      final description = map['description']?.toString().trim();
      if (description != null && description.isNotEmpty) {
        return healthDescription(map,description);
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> getMissedDoses() async {
    final response = await _apiClient.get('$_patientBasePath/missed-doses');
    final recent = response['recent_missed_doses'];
    final missed = response['missed_doses'];
    return {
      'recent_missed_doses': recent is List
          ? recent.map((e) => e.toString()).toList()
          : <String>[],
      'missed_doses': missed is List
          ? missed.map((e) => e.toString()).toList()
          : <String>[],
    };
  }

  Future<void> submitINRReport({
    void Function(int sent, int total)? onSendProgress,
    required String inrValue,
    required String testDate,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    final hasFileName = fileName != null && fileName.trim().isNotEmpty;
    if (hasFileName && (fileBytes == null || fileBytes.isEmpty)) {
      throw ApiException(
        AppCopy.label('Selected file could not be read. Please choose another file or remove the attachment.'),
        kind: ApiErrorKind.badRequest,
      );
    }

    if (fileBytes == null || !hasFileName) {
      await _apiClient.post(
        '$_patientBasePath/reports',
        data: {'inr_value': inrValue, 'test_date': testDate},
      );
      _invalidateReportFetch();
      return;
    }

    final formData = FormData.fromMap({
      'inr_value': inrValue,
      'test_date': testDate,
      'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
    });

    // Route through ApiClient so 401 → refresh → retry applies like other patient APIs.
    await _apiClient.post(
      '$_patientBasePath/reports',
      data: formData,
      onSendProgress: onSendProgress,
    );
    _invalidateReportFetch();
  }

  Future<void> submitHealthLog({
    required String type,
    required String description,
    List<String>? symptomCodes,
  }) async {
    await _apiClient.post(
      '$_patientBasePath/health-logs',
      data: {'type': type, 'description': description, if (symptomCodes != null) 'symptom_codes': symptomCodes},
    );
  }

  Future<void> markDoseAsTaken({required String date, double? dose}) async {
    await _apiClient.post(
      '$_patientBasePath/dosage',
      data: {'date': date, if (dose != null) 'dose': dose},
    );
  }

  Future<Map<String, dynamic>> getDosageCalendar({
    int months = 3,
    String? startDate,
  }) async {
    final queryParams = <String, dynamic>{'months': months.clamp(1, 6).toInt()};
    if (startDate != null) {
      queryParams['start_date'] = startDate;
    }

    final data = await _apiClient.get(
      '$_patientBasePath/dosage-calendar',
      queryParameters: queryParams,
    );

    return {
      'dose_history': data['dose_history'] is Map
          ? Map<String, dynamic>.from(data['dose_history'])
          : null,
      'calendar_data': (data['calendar_data'] as List? ?? const []).map((item) {
        final row = item is Map
            ? Map<String, dynamic>.from(item)
            : <String, dynamic>{};
        return {
          'date': row['date']?.toString() ?? '',
          'status': row['status']?.toString() ?? '',
          'dosage': (row['dosage'] as num?)?.toDouble() ?? 0.0,
          'day_of_week': row['day_of_week']?.toString() ?? '',
        };
      }).toList(),
      'date_range': {
        'start': data['date_range']?['start']?.toString() ?? '',
        'end': data['date_range']?['end']?.toString() ?? '',
      },
      'therapy_start': data['therapy_start']?.toString() ?? '',
    };
  }

  /// Single `GET /reports` that yields history, prescriptions, and latest INR.
  /// Prefer this over calling [getINRHistory], [getPrescriptions], and
  /// [getLatestINRData] separately (those each hit the same endpoint).
  ///
  /// [includeUrls] requests server-side S3 presigns for each report file. Keep
  /// false for charts/home; set true only when the UI will open attachments.
  Future<Map<String, dynamic>> getReportBundle({
    bool includeUrls = false,
  }) async {
    final report = await _fetchReport(includeUrls: includeUrls);
    return {
      'history': _parseINRHistory(report),
      'prescriptions': _parsePrescriptions(report),
      'latestINR': _parseLatestINRData(report),
    };
  }

  Future<List<Map<String, dynamic>>> getINRHistory({
    bool includeUrls = false,
  }) async {
    final report = await _fetchReport(includeUrls: includeUrls);
    return _parseINRHistory(report);
  }

  Future<List<Map<String, dynamic>>> getPrescriptions() async {
    final report = await _fetchReport();
    return _parsePrescriptions(report);
  }

  Future<Map<String, dynamic>> getLatestINRData() async {
    final report = await _fetchReport();
    return _parseLatestINRData(report);
  }

  Future<double> getLatestINR() async {
    final latest = await getLatestINRData();
    final value = latest['value'];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  /// Marks any in-flight or subsequent shared report fetch as stale so the next
  /// reader starts a new network request instead of reusing pre-mutation data.
  void _invalidateReportFetch() {
    _reportGeneration++;
  }

  /// Clears shared in-flight report state (logout / session expiry).
  /// Prevents a new session from joining a previous user's `/reports` Future.
  void resetSessionState() {
    _sessionGeneration++;
    _reportGeneration++;
    _inFlightReport = null;
  }

  Future<Map<String, dynamic>?> _fetchReport({bool includeUrls = false}) async {
    // Presigned payloads are not shared with non-presigned in-flight GETs.
    if (includeUrls) {
      return _loadReport(includeUrls: true);
    }

    while (true) {
      final requiredGeneration = _reportGeneration;
      final existing = _inFlightReport;
      // Join only a current-generation in-flight GET. Never await a stale one
      // (that would block on / inherit errors from a pre-mutation request).
      if (existing != null && existing.generation == requiredGeneration) {
        try {
          final report = await existing.future;
          if (existing.generation == _reportGeneration) {
            return report;
          }
          continue;
        } catch (_) {
          // Failed pre-invalidation GETs should not poison post-mutation reads.
          if (existing.generation != _reportGeneration) {
            continue;
          }
          rethrow;
        }
      }

      final generationForThisLoad = _reportGeneration;
      final future = _loadReport(includeUrls: false);
      final load = _InFlightReportLoad(generationForThisLoad, future);
      _inFlightReport = load;
      try {
        final report = await future;
        // Mutation during this load → discard and fetch again.
        if (generationForThisLoad != _reportGeneration) {
          continue;
        }
        return report;
      } catch (_) {
        if (generationForThisLoad != _reportGeneration) {
          continue;
        }
        rethrow;
      } finally {
        if (identical(_inFlightReport, load)) {
          _inFlightReport = null;
        }
      }
    }
  }

  Future<Map<String, dynamic>?> _loadReport({bool includeUrls = false}) async {
    final response = await _apiClient.get(
      '$_patientBasePath/reports',
      queryParameters: includeUrls ? const {'include_urls': 'true'} : null,
    );
    final report = response['report'];
    if (report is Map<String, dynamic>) return report;
    if (report is Map) return Map<String, dynamic>.from(report);
    return null;
  }

  List<Map<String, dynamic>> _parseINRHistory(
    Map<String, dynamic>? report, {
    bool includeFileUrls = true,
  }) {
    if (report == null) return [];

    // Parent therapeutic band from medical_config (or clinical defaults).
    final parentRange = InrTargetRange.resolve(report);

    final inrHistory = report['inr_history'];
    if (inrHistory is! List) return [];

    final parsed = <Map<String, dynamic>>[];
    for (final item in inrHistory) {
      final entry = _asStringKeyMap(item);
      if (entry == null) continue;
      final isCritical = entry['is_critical'] == true;
      // Prefer server-resolved per-entry bounds; fall back to parent range.
      final resolved = _resolveHistoryEntryRange(entry, parentRange);

      parsed.add({
        'id': entry['_id'],
        'date': formatDate(entry['test_date']),
        'inr': _toDouble(entry['inr_value']),
        'notes': entry['notes']?.toString() ?? '',
        'isCritical': isCritical,
        'reviewStatus': entry['review_status']?.toString() ?? '',
        'fileUrl': includeFileUrls ? entry['file_url']?.toString() ?? '' : '',
        'uploadedAt': formatDate(entry['uploaded_at']),
        // Keep raw report field names so shared cards can resolve the range.
        'inr_value': entry['inr_value'],
        'is_critical': isCritical,
        'review_status': entry['review_status'],
        'target_inr_min': resolved.min,
        'target_inr_max': resolved.max,
        'status': isCritical
            ? 'Critical'
            : _getINRStatus(entry['inr_value'], resolved.min, resolved.max),
      });
    }
    return parsed;
  }

  /// Prefer finite ordered entry bounds from the server; otherwise parent range.
  InrTargetRange _resolveHistoryEntryRange(
    Map<String, dynamic> entry,
    InrTargetRange parentRange,
  ) {
    final rawMin = entry['target_inr_min'] ?? entry['target_min'];
    final rawMax = entry['target_inr_max'] ?? entry['target_max'];
    final min = rawMin is num
        ? rawMin.toDouble()
        : rawMin is String
        ? double.tryParse(rawMin)
        : null;
    final max = rawMax is num
        ? rawMax.toDouble()
        : rawMax is String
        ? double.tryParse(rawMax)
        : null;
    if (min != null &&
        max != null &&
        min.isFinite &&
        max.isFinite &&
        min < max) {
      return InrTargetRange(min: min, max: max);
    }
    return parentRange;
  }

  List<Map<String, dynamic>> _parsePrescriptions(Map<String, dynamic>? report) {
    if (report == null) return [];

    final prescriptions = <Map<String, dynamic>>[];
    final medicalConfig = _asStringKeyMap(report['medical_config']) ?? {};
    final weeklyDosage = _asStringKeyMap(report['weekly_dosage']) ?? {};

    final therapyDrug = medicalConfig['therapy_drug'];
    if (therapyDrug != null) {
      prescriptions.add({
        'drug': therapyDrug,
        'dosage': '${weeklyDosage['monday'] ?? 5}mg',
        'frequency': AppCopy.label('As per schedule'),
        'startDate': formatDate(medicalConfig['therapy_start_date']),
        'instructions':
            (medicalConfig['instructions'] as List?)?.join(', ') ??
            AppCopy.label('Follow doctor instructions'),
      });
    }

    return prescriptions;
  }

  Map<String, dynamic> _parseLatestINRData(Map<String, dynamic>? report) {
    if (report == null) {
      return {
        'value': 0.0,
        'date': 'N/A',
        'isCritical': false,
        'hasData': false,
      };
    }

    final inrHistory = report['inr_history'];
    if (inrHistory is! List || inrHistory.isEmpty) {
      return {
        'value': 0.0,
        'date': 'N/A',
        'isCritical': false,
        'hasData': false,
      };
    }

    Map<String, dynamic>? latestEntry;
    DateTime? latestDate;
    DateTime? latestUploadedAt;

    for (final rawItem in inrHistory) {
      final item = _asStringKeyMap(rawItem);
      if (item == null) continue;
      final entryDate = _parseDate(item['test_date']);
      final entryUploadedAt = _parseDate(item['uploaded_at']);

      if (latestEntry == null) {
        latestEntry = item;
        latestDate = entryDate;
        latestUploadedAt = entryUploadedAt;
        continue;
      }

      if (entryDate != null &&
          (latestDate == null || entryDate.isAfter(latestDate))) {
        latestEntry = item;
        latestDate = entryDate;
        latestUploadedAt = entryUploadedAt;
      } else if (entryDate != null &&
          latestDate != null &&
          entryDate.isAtSameMomentAs(latestDate) &&
          entryUploadedAt != null &&
          (latestUploadedAt == null ||
              entryUploadedAt.isAfter(latestUploadedAt))) {
        latestEntry = item;
        latestUploadedAt = entryUploadedAt;
      }
    }

    if (latestEntry == null) {
      return {
        'value': 0.0,
        'date': 'N/A',
        'isCritical': false,
        'hasData': false,
      };
    }

    return {
      'value': _toDouble(latestEntry['inr_value']),
      'date': formatDate(latestEntry['test_date']),
      'isCritical': latestEntry['is_critical'] == true,
      'hasData': true,
    };
  }

  Future<List<Map<String, dynamic>>> getDoctorUpdates({
    bool unreadOnly = false,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '$_patientBasePath/doctor-updates',
      queryParameters: {'unread_only': unreadOnly.toString(), 'limit': limit},
    );

    final updates = response['updates'] as List? ?? const [];
    final parsed = <Map<String, dynamic>>[];
    for (final event in updates) {
      final item = _asStringKeyMap(event);
      if (item == null) continue;
      parsed.add({
        'id': item['_id']?.toString() ?? '',
        'data': item['data'],
        'title': item['title']?.toString() ?? AppCopy.label('Doctor update'),
        'message': item['message']?.toString() ?? '',
        'changeType': item['change_type']?.toString() ?? '',
        'createdAt': formatDate(item['created_at']),
        'isRead': item['is_read'] == true,
      });
    }
    return parsed;
  }

  Future<Map<String, dynamic>> getDoctorUpdatesSummary() async {
    final response = await _apiClient.get(
      '$_patientBasePath/doctor-updates/summary',
    );
    return {
      'unread_count': (response['unread_count'] as num?)?.toInt() ?? 0,
      'latest': response['latest'],
    };
  }

  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async {
    final raw = await _apiClient.getRaw(
      AppStrings.patientNotificationsPath,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (isRead != null) 'is_read': isRead.toString(),
      },
    );

    final data = _asStringKeyMap(raw['data']) ?? <String, dynamic>{};
    final rawNotifications = data['notifications'] as List? ?? const [];
    final notifications = <Map<String, dynamic>>[];
    for (final item in rawNotifications) {
      final row = _asStringKeyMap(item);
      if (row == null) continue;
      notifications.add({
        'id': row['_id']?.toString() ?? '',
        'data': row['data'],
        'title': row['title']?.toString() ?? AppCopy.label('Notification'),
        'message': row['message']?.toString() ?? '',
        'type': row['type']?.toString() ?? 'GENERAL',
        'priority': row['priority']?.toString() ?? 'MEDIUM',
        'isRead': row['is_read'] == true,
        'createdAt': row['created_at']?.toString() ?? '',
      });
    }

    return {
      'notifications': notifications,
      'unreadCount': (data['unread_count'] as num?)?.toInt() ?? 0,
      'pagination': _asStringKeyMap(data['pagination']) ?? <String, dynamic>{},
    };
  }

  Future<int> getNotificationsUnreadCount() async {
    final data = await _apiClient.get(
      AppStrings.patientNotificationsUnreadPath,
    );
    return (data['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _apiClient.patch(
      '${AppStrings.patientNotificationsPath}/$notificationId/read',
    );
  }

  Future<void> markAllNotificationsAsRead() async {
    await _apiClient.patch('${AppStrings.patientNotificationsPath}/read-all');
  }

  Future<void> markDoctorUpdateAsRead(String eventId) async {
    await _apiClient.patch('$_patientBasePath/doctor-updates/$eventId/read');
  }

  Future<void> markAllDoctorUpdatesAsRead() async {
    await _apiClient.patch('$_patientBasePath/doctor-updates/read-all');
  }

  String formatDate(dynamic date) {
    if (date == null) return 'N/A';
    if (date is String) {
      final trimmed = date.trim();
      if (trimmed.isEmpty) return 'N/A';
      try {
        final parsed = DateTime.parse(trimmed);
        final dt = trimmed.contains('T') ? parsed.toLocal() : parsed;
        return '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
      } catch (_) {
        return date;
      }
    }
    if (date is DateTime) {
      final dt = date.isUtc ? date.toLocal() : date;
      return '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}';
    }
    return date.toString();
  }

  String _getINRStatus(dynamic value, double min, double max) {
    if (value == null) return 'Unknown';
    final double? inr = value is num
        ? value.toDouble()
        : (value is String ? double.tryParse(value) : null);
    if (inr == null || !inr.isFinite) return 'Unknown';
    if (inr >= min && inr <= max) {
      return 'Normal';
    }
    if (inr < min) {
      return 'Low';
    }
    return 'High';
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;

      final parts = value.split('-');
      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day != null && month != null && year != null) {
          return DateTime(year, month, day);
        }
      }
    }
    return null;
  }
}

/// Tracks a shared `GET /reports` future together with the generation it was
/// started for, so post-mutation waiters can refuse pre-mutation responses.
class _InFlightReportLoad {
  _InFlightReportLoad(this.generation, this.future);

  final int generation;
  final Future<Map<String, dynamic>?> future;
}
