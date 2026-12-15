import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/core/widgets/common/dose_history_card.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';

class PatientDosageCalendarPage extends StatelessWidget {
  const PatientDosageCalendarPage({super.key, this.repository});
  final PatientRepository? repository;

  void _returnToDosage(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.patientTakeDosage);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<int>(
      options: QueryOptions<int>(
        queryKey: PatientQueryKeys.notificationsUnread(),
        refetchOnWindowFocus: false,
        queryFn: () => (repository ?? AppDependencies.patientRepository)
            .getNotificationsUnreadCount(),
      ),
      builder: (context, notifications) => UseQuery<Map<String, dynamic>>(
        options: QueryOptions<Map<String, dynamic>>(
          queryKey: PatientQueryKeys.dosageCalendar(3),
          refetchOnWindowFocus: false,
          queryFn: () => (repository ?? AppDependencies.patientRepository)
              .getDosageCalendar(),
        ),
        builder: (context, query) => PatientScaffold(
          pageTitle: AppCopy.text('screens.dosageCalendar.title'),
          currentNavIndex: 2,
          notificationBadgeCount: notifications.data ?? 0,
          onNotificationPressed: () async {
            await Navigator.of(
              context,
            ).pushNamed(AppRoutes.patientNotifications);
            if (!context.mounted) return;
            final client = QueryClientProvider.of(context);
            client.invalidateQueries(PatientQueryKeys.notificationsUnread());
            client.invalidateQueries(PatientQueryKeys.notifications());
            client.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
          },
          bodyDecoration: PatientScaffold.dosageBodyDecoration,
          onNavChanged: (index) {
            if (index == 2) {
              _returnToDosage(context);
              return;
            }
            final navigator = Navigator.of(context);
            if (navigator.canPop()) {
              navigator.pop(index);
              return;
            }
            final routes = [
              AppRoutes.patient,
              AppRoutes.patientUpdateINR,
              AppRoutes.patientTakeDosage,
              AppRoutes.patientHealthReports,
              AppRoutes.patientProfile,
            ];
            navigator.pushNamedAndRemoveUntil(routes[index], (_) => false);
          },
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('back-to-dosage'),
                    onPressed: () => _returnToDosage(context),
                    icon: const Icon(Icons.arrow_back),
                    label: Text(
                      AppCopy.text('text.dosage_management_e665ec7f'),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF31234B),
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: query.isError
                    ? ApiErrorState(
                        error: query.error,
                        onRetry: () => query.refetch(),
                      )
                    : query.isLoading || !query.hasData
                    ? const PageSkeleton(cardCount: 2)
                    : RefreshIndicator(
                        onRefresh: () async {
                          await query.refetch();
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: PortalLayout.pagePadding(
                            embedInShell: false,
                          ),
                          child: DoseHistoryCard(
                            history:
                                query.data!['dose_history']
                                    as Map<String, dynamic>?,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
