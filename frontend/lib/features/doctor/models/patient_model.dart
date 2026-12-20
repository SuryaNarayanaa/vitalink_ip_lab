import 'package:frontend/core/config/app_properties.dart';
class PatientModel {
  final String id;
  final String name;
  final int? age;
  final String? gender;
  final String? opNumber;
  final String? condition;
  final Map<String, dynamic> attention;

  const PatientModel({
    required this.id,
    required this.name,
    this.age,
    this.gender,
    this.opNumber,
    this.condition,
    this.attention = const {},
  });

  factory PatientModel.fromJson(Map<String, dynamic> json) {
    final demographics = json['demographics'] is Map
        ? Map<String, dynamic>.from(json['demographics'] as Map)
        : null;
    final dynamic ageVal = demographics?['age'];
    final age = ageVal is int
        ? ageVal
        : ageVal is num
        ? ageVal.toInt()
        : int.tryParse(ageVal?.toString() ?? '');
    final attention = json['attention'] is Map
        ? Map<String, dynamic>.from(json['attention'] as Map)
        : <String, dynamic>{};
    final condition = attention['outside_target'] == true
        ? AppCopy.label('Outside patient target')
        : attention['outside_target'] == false
        ? AppCopy.label('Within patient target')
        : AppCopy.label('Target comparison unavailable');
    final rawName = demographics?['name']?.toString().trim();
    return PatientModel(
      id: json['_id']?.toString() ?? '',
      name: (rawName != null && rawName.isNotEmpty) ? rawName : AppCopy.label('Unknown'),
      age: age,
      gender: demographics?['gender']?.toString(),
      opNumber: json['login_id']?.toString(),
      condition: condition,
      attention: attention,
    );
  }

  List<String> get attentionReasons =>
      (attention['reasons'] as List? ?? []).map((e) => e.toString()).toList();

  int get pendingReportsCount =>
      (attention['pending_reports'] as num?)?.toInt() ?? 0;

  int get unknownReviewReportsCount =>
      (attention['unknown_review_reports'] as num?)?.toInt() ?? 0;

  bool get hasPendingReports =>
      pendingReportsCount > 0 ||
      unknownReviewReportsCount > 0 ||
      attentionReasons.contains('reports_pending') ||
      attentionReasons.contains('review_unknown');

  DateTime? get waitingSince {
    final raw = attention['waiting_since']?.toString();
    return raw != null && raw.isNotEmpty ? DateTime.tryParse(raw) : null;
  }

  double? get latestInrValue {
    final latest = attention['latest_inr'];
    if (latest is! Map) return null;
    final val = latest['value'];
    if (val is num && val.isFinite) return val.toDouble();
    return double.tryParse(val?.toString() ?? '');
  }

  String? get latestInrDate {
    final latest = attention['latest_inr'];
    if (latest is! Map) return null;
    final raw = latest['test_date']?.toString();
    return (raw != null && raw.trim().isNotEmpty) ? raw.trim() : null;
  }

  double? get targetMin {
    final val = attention['target_min'];
    if (val is num && val.isFinite) return val.toDouble();
    return double.tryParse(val?.toString() ?? '');
  }

  double? get targetMax {
    final val = attention['target_max'];
    if (val is num && val.isFinite) return val.toDouble();
    return double.tryParse(val?.toString() ?? '');
  }

  bool? get outsideTarget => attention['outside_target'] is bool
      ? attention['outside_target'] as bool
      : null;

  String? get nextReviewDate {
    final raw = attention['next_review_date']?.toString().trim();
    return (raw != null && raw.isNotEmpty) ? raw : null;
  }

  int get recordingGaps => (attention['recording_gaps'] as num?)?.toInt() ?? 0;

  int get recordingWindowDays =>
      (attention['recording_window_days'] as num?)?.toInt() ?? 0;

  static Map<String, String> get reasonLabels => {
    'reports_pending': AppCopy.label('Reports awaiting review'),
    'review_overdue': AppCopy.label('Review overdue'),
    'review_today': AppCopy.label('Review due today'),
    'inr_monitoring_gap': AppCopy.label('INR monitoring gap'),
    'dose_recording_gap': AppCopy.label('Dose recording gaps'),
    'no_inr': AppCopy.label('No INR recorded'),
    'review_unknown': AppCopy.label('Review status unknown'),
  };
}
