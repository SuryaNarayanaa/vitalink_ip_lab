import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/storage/secure_storage.dart';
import 'package:frontend/features/login/models/login_models.dart';

/// Resolves the correct landing route from persisted session state.
class SessionBootstrapPage extends StatefulWidget {
  const SessionBootstrapPage({super.key, this.requestedRoute});

  final String? requestedRoute;

  @override
  State<SessionBootstrapPage> createState() => _SessionBootstrapPageState();
}

class _SessionBootstrapPageState extends State<SessionBootstrapPage> {
  final SecureStorage _storage = AppDependencies.secureStorage;

  @override
  void initState() {
    super.initState();
    _resolveAndNavigate();
  }

  Future<void> _resolveAndNavigate() async {
    final destination = await _resolveDestination();
    if (!mounted) return;
    if (destination.allowPendingPush &&
        AppDependencies.pushNotifications.hasPendingNotificationTap) {
      final handled = await AppDependencies.pushNotifications
          .consumePendingNotificationTap();
      if (handled || !mounted) return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil(
      destination.route,
      (_) => false,
      arguments: destination.arguments,
    );
  }

  Future<_BootstrapDestination> _resolveDestination() async {
    try {
      final token = await _storage.readToken();
      final userJson = await _storage.readUser();

      if (token == null || token.isEmpty || userJson == null) {
        await _cleanupSession();
        return const _BootstrapDestination(AppRoutes.login);
      }

      final user = UserModel.fromJson(userJson);
      if (!user.isActive) {
        await _cleanupSession();
        return const _BootstrapDestination(AppRoutes.login);
      }

      AppProperties.instance.beginSession(
        admin: user.isAdmin, preferred: userJson['preferred_locale'] as String?,
      );
      // Password policy gate: only /auth/change-password is usable until
      // the temporary or expired password is replaced.
      if (user.mustChangePassword) {
        return const _BootstrapDestination(
          AppRoutes.changePassword,
          arguments: true,
        );
      }

      if (user.isAdmin) {
        return _BootstrapDestination(
          resolveSessionLandingRoute('ADMIN', widget.requestedRoute),
        );
      }
      if (user.isDoctor) {
        return _BootstrapDestination(
          resolveSessionLandingRoute('DOCTOR', widget.requestedRoute),
          allowPendingPush: true,
        );
      }
      if (user.isPatient) {
        return _BootstrapDestination(
          resolveSessionLandingRoute('PATIENT', widget.requestedRoute),
          allowPendingPush: true,
        );
      }

      await _cleanupSession();
      return const _BootstrapDestination(AppRoutes.login);
    } catch (_) {
      await _cleanupSession();
      return const _BootstrapDestination(AppRoutes.login);
    }
  }

  Future<void> _cleanupSession() async {
    AppDependencies.pushNotifications.clearPendingNotificationTap();
    AppProperties.instance.endSession();
    try {
      await _storage.clearAuthData();
    } catch (_) {
      // Session fallback must still reach login if secure storage is unavailable.
    }
    try {
      await QueryCache.instance.clear();
    } catch (_) {
      // Cache cleanup is best-effort and must not block login navigation.
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

/// Only restore routes belonging to the authenticated role. Password and
/// inactive-account gates are evaluated before this function is used.
String resolveSessionLandingRoute(String role, String? requestedRoute) {
  final routes = switch (role) {
    'PATIENT' => [
      AppRoutes.patient,
      AppRoutes.patientProfile,
      AppRoutes.patientUpdateINR,
      AppRoutes.patientTakeDosage,
      AppRoutes.patientDosageCalendar,
      AppRoutes.patientHealthReports,
      AppRoutes.patientNotifications,
    ],
    'DOCTOR' => [
      AppRoutes.doctorDashboard,
      AppRoutes.doctorAddPatient,
      AppRoutes.doctorNotifications,
    ],
    'ADMIN' => [AppRoutes.adminDashboard],
    _ => [AppRoutes.login],
  };
  return routes.contains(requestedRoute) ? requestedRoute! : routes.first;
}

class _BootstrapDestination {
  const _BootstrapDestination(
    this.route, {
    this.arguments,
    this.allowPendingPush = false,
  });

  final String route;
  final Object? arguments;
  final bool allowPendingPush;
}
