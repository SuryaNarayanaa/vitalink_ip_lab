import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/widgets/admin/admin_access_scope.dart';
import 'package:frontend/features/admin/analytics_dashboard_page.dart';
import 'package:frontend/features/admin/account_security_page.dart';
import 'package:frontend/features/admin/admin_capabilities.dart';
import 'package:frontend/features/admin/data/admin_access_repository.dart';
import 'package:frontend/features/admin/data/admin_repository.dart';
import 'package:frontend/features/admin/models/admin_access_model.dart';
import 'package:frontend/features/admin/models/admin_mfa_model.dart';
import 'package:frontend/features/admin/models/admin_stats_model.dart';
import 'package:frontend/features/admin/state/admin_access_controller.dart';

class AccessRepository extends AdminAccessRepository {
  AccessRepository(this.value) : super(apiClient: ApiClient());
  final AdminAccessModel value;
  @override
  Future<AdminAccessModel> getCurrentAccess() async => value;
}

class AnalyticsRepository extends AdminRepository {
  AnalyticsRepository() : super(apiClient: ApiClient());
  int complianceCalls = 0;
  @override
  Future<AdminStatsModel> getAdminStats() async => AdminStatsModel.fromJson({});
  @override
  Future<RegistrationTrends> getTrends({String period = '30d'}) async =>
      RegistrationTrends(period: period, doctors: [], patients: []);
  @override
  Future<InrComplianceStats> getCompliance() async {
    complianceCalls++;
    return InrComplianceStats();
  }

  @override
  Future<List<Map<String, dynamic>>> getOwnSessions() async => [];
  @override
  Future<AdminTotpStatus> getAdminTotpStatus() async =>
      AdminTotpStatus(factorType: 'TOTP', status: 'DISABLED', enabled: false);
}

AdminAccessModel access(AdminRole role) => AdminAccessModel(
  schemaVersion: 2,
  userId: 'qa',
  role: role,
  scope: role == AdminRole.hospitalAdmin
      ? AdminScope.tenant
      : AdminScope.global,
  hospital: role == AdminRole.hospitalAdmin
      ? const AdminHospitalIdentity(id: 'h', code: 'QA')
      : null,
  effectiveCapabilities: [
    role == AdminRole.hospitalAdmin
        ? AdminCapabilities.tenantAnalyticsRead
        : AdminCapabilities.platformAnalyticsRead,
  ],
  policyVersion: 1,
  readOnly: role == AdminRole.auditor,
);

Future<void> pumpPage(WidgetTester tester, AdminRole role, Widget page) async {
  final controller = AdminAccessController(
    repository: AccessRepository(access(role)),
    refreshInterval: Duration.zero,
  );
  await controller.refresh();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    QueryClientProvider(
      client: AppDependencies.createQueryClient(),
      child: MaterialApp(
        home: AdminAccessScope(
          controller: controller,
          child: Scaffold(
            appBar: AppBar(title: const Text('Personal Security')),
            body: page,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => QueryCache.instance.clear());
  for (final role in AdminRole.values) {
    testWidgets('analytics only loads tenant compliance for ${role.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = AnalyticsRepository();
      await pumpPage(tester, role, AnalyticsDashboardPage(repository: repo));
      expect(repo.complianceCalls, role == AdminRole.hospitalAdmin ? 1 : 0);
      expect(
        find.text('INR Compliance'),
        role == AdminRole.hospitalAdmin ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Access denied for this analytics capability'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('security has one content heading plus shell context on phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpPage(
      tester,
      AdminRole.appAdmin,
      AccountSecurityPage(repository: AnalyticsRepository()),
    );
    expect(find.text('Personal Security'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
