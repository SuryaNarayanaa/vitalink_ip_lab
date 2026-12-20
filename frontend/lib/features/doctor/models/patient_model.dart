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
