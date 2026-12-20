import 'package:frontend/core/config/app_properties.dart';

/// Typed in-app destination resolved from an authenticated notification payload.
sealed class NotificationDestination {
  const NotificationDestination({required this.actionLabel});

  /// Short contextual action prompt shown on notification center cards.
  final String actionLabel;
}

class PatientNotificationDestination extends NotificationDestination {
  const PatientNotificationDestination({
    required this.tabIndex,
    required super.actionLabel,
    this.focusSection,
    this.highlightReportId,
  });

  final int tabIndex;
  final String? focusSection;
  final String? highlightReportId;
}

class DoctorNotificationDestination extends NotificationDestination {
  const DoctorNotificationDestination({
    required this.tabIndex,
    required super.actionLabel,
    this.patientOp,
    this.patientName,
    this.openPatientDetail = false,
  });

  final int tabIndex;
  final String? patientOp;
  final String? patientName;
  final bool openPatientDetail;
}

String? _nonEmpty(dynamic value) {
  final text = value?.toString().trim();
  return (text != null && text.isNotEmpty) ? text : null;
}

Map<String, dynamic> _dataMap(Map<String, dynamic> notification) {
  final raw = notification['data'];
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const <String, dynamic>{};
}

/// Resolves an authenticated notification or doctor-update record to its
/// direct destination inside the authorized role portal.
NotificationDestination? resolveNotificationDestination(
  Map<String, dynamic> notification, {
  required bool forDoctor,
}) {
  final type = notification['type']?.toString().trim().toUpperCase() ?? '';
  final data = _dataMap(notification);
  final changeType =
      (_nonEmpty(notification['changeType']) ??
              _nonEmpty(notification['change_type']) ??
              _nonEmpty(data['change_type']))
          ?.toUpperCase() ??
      '';
  final route = _nonEmpty(data['route'])?.toLowerCase() ?? '';
  final reminderType = _nonEmpty(data['reminderType'])?.toLowerCase() ?? '';

  if (forDoctor) {
    final patientOp =
        _nonEmpty(data['patient_op']) ??
        _nonEmpty(data['patient_login_id']) ??
        _nonEmpty(data['op_num']);
    final patientName =
        _nonEmpty(data['patient']) ?? _nonEmpty(data['patient_name']);

    if (type == 'REPORT_AVAILABLE' || changeType == 'INR_REPORT_SUBMITTED') {
      if (patientOp != null) {
        return DoctorNotificationDestination(
          tabIndex: 2,
          patientOp: patientOp,
          patientName: patientName,
          actionLabel: AppCopy.label('Review patient reports'),
        );
      }
      return DoctorNotificationDestination(
        tabIndex: 0,
        actionLabel: AppCopy.label('Open patient queue'),
      );
    }

    if (type == 'PATIENT_REASSIGNED' || type == 'CRITICAL_ALERT') {
      if (patientOp != null) {
        return DoctorNotificationDestination(
          tabIndex: 0,
          patientOp: patientOp,
          patientName: patientName,
          openPatientDetail: true,
          actionLabel: AppCopy.label('Open patient chart'),
        );
      }
      return DoctorNotificationDestination(
        tabIndex: 0,
        actionLabel: AppCopy.label('Open patient queue'),
      );
    }

    return null;
  }

  // Patient destinations
  if (type == 'DOSAGE_REMINDER' ||
      route == 'patient-take-dosage' ||
      reminderType == 'dosage' ||
      (type == 'CRITICAL_ALERT' && reminderType == 'missed-dose') ||
      type == 'CRITICAL_ALERT') {
    return PatientNotificationDestination(
      tabIndex: 2,
      actionLabel: AppCopy.label("Open today's dose"),
    );
  }

  if (type == 'INR_REMINDER' ||
      route == 'patient-update-inr' ||
      reminderType == 'inr') {
    return PatientNotificationDestination(
      tabIndex: 1,
      actionLabel: AppCopy.label('Open INR form'),
    );
  }

  if (type == 'APPOINTMENT_REMINDER' || reminderType == 'review') {
    return PatientNotificationDestination(
      tabIndex: 0,
      focusSection: 'next_review',
      actionLabel: AppCopy.label('View review date'),
    );
  }

  if (type == 'DOCTOR_UPDATE' || changeType.isNotEmpty) {
    switch (changeType) {
      case 'REPORT_UPDATED':
        return PatientNotificationDestination(
          tabIndex: 1,
          highlightReportId: _nonEmpty(data['report_id']),
          actionLabel: AppCopy.label('View report feedback'),
        );
      case 'DOSAGE_UPDATED':
        return PatientNotificationDestination(
          tabIndex: 0,
          focusSection: 'prescription',
          actionLabel: AppCopy.label('View prescription'),
        );
      case 'NEXT_REVIEW_UPDATED':
        return PatientNotificationDestination(
          tabIndex: 0,
          focusSection: 'next_review',
          actionLabel: AppCopy.label('View review date'),
        );
      case 'INSTRUCTIONS_UPDATED':
        return PatientNotificationDestination(
          tabIndex: 0,
          focusSection: 'instructions',
          actionLabel: AppCopy.label('View instructions'),
        );
      case 'DOCTOR_REASSIGNED':
        return PatientNotificationDestination(
          tabIndex: 4,
          actionLabel: AppCopy.label('View care team'),
        );
      default:
        return PatientNotificationDestination(
          tabIndex: 0,
          actionLabel: AppCopy.label('View care plan'),
        );
    }
  }

  return null;
}
