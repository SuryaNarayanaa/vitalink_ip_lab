import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/auth/session_bootstrap_page.dart';

void main() {
  test('restores patient calendar and other authorized destinations', () {
    for (final route in [
      AppRoutes.patientDosageCalendar,
      AppRoutes.patientUpdateINR,
      AppRoutes.patientTakeDosage,
      AppRoutes.patientRecords,
    ]) {
      expect(resolveSessionLandingRoute('PATIENT', route), route);
    }
    expect(
      resolveSessionLandingRoute('DOCTOR', AppRoutes.doctorNotifications),
      AppRoutes.doctorNotifications,
    );
  });
  test('rejects cross-role, authentication and unknown routes', () {
    for (final route in [
      null,
      '/unknown',
      AppRoutes.adminDashboard,
      AppRoutes.doctorDashboard,
      AppRoutes.changePassword,
      AppRoutes.login,
    ]) {
      expect(resolveSessionLandingRoute('PATIENT', route), AppRoutes.patient);
    }
    expect(
      resolveSessionLandingRoute('ADMIN', AppRoutes.patientDosageCalendar),
      AppRoutes.adminDashboard,
    );
    expect(
      resolveSessionLandingRoute('unknown', AppRoutes.adminDashboard),
      AppRoutes.login,
    );
  });
}
