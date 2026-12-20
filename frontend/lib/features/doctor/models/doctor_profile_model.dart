import 'package:frontend/core/config/app_properties.dart';
class DoctorProfileModel {
  final String id;
  final String name;
  final String department;
  final String? contactNumber;
  final String? profilePictureUrl;
  final int patientsCount;

  const DoctorProfileModel({
    required this.id,
    required this.name,
    required this.department,
    this.contactNumber,
    this.profilePictureUrl,
    required this.patientsCount,
  });

  factory DoctorProfileModel.fromJson(Map<String, dynamic> json) {
    final doctor = json['doctor'] is Map
        ? Map<String, dynamic>.from(json['doctor'] as Map)
        : null;
    final profileId = doctor?['profile_id'] is Map
        ? Map<String, dynamic>.from(doctor!['profile_id'] as Map)
        : null;
    final rawCount = json['patients_count'];
    final patientsCount = rawCount is int
        ? rawCount
        : rawCount is num
        ? rawCount.toInt()
        : int.tryParse(rawCount?.toString() ?? '') ?? 0;
    final contact = profileId?['contact_number']?.toString().trim();
    final picture = profileId?['profile_picture_url']?.toString().trim();

    return DoctorProfileModel(
      id: (profileId?['_id'] ?? doctor?['_id'] ?? '').toString(),
      name: (profileId?['name']?.toString().trim().isNotEmpty == true)
          ? profileId!['name'].toString().trim()
          : AppCopy.label('Unknown'),
      department:
          (profileId?['department']?.toString().trim().isNotEmpty == true)
          ? profileId!['department'].toString().trim()
          : AppCopy.label('General'),
      contactNumber: (contact != null && contact.isNotEmpty) ? contact : null,
      profilePictureUrl:
          (picture != null && picture.isNotEmpty) ? picture : null,
      patientsCount: patientsCount,
    );
  }
}
