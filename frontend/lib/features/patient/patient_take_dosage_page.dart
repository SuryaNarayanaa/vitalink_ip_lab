import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/widgets/today_dose_card.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';

class PatientTakeDosagePage extends StatefulWidget {
  final PatientRepository? repository;
  final bool embedInShell;
  final ValueChanged<int>? onTabChanged;

  const PatientTakeDosagePage({
    super.key,
    this.embedInShell = false,
    this.repository,
    this.onTabChanged,
  });

  @override
  State<PatientTakeDosagePage> createState() => _PatientTakeDosagePageState();
}

class _PatientTakeDosagePageState extends State<PatientTakeDosagePage> {
  final int _currentNavIndex = 2;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<Map<String, dynamic>>(
      options: QueryOptions<Map<String, dynamic>>(
        queryKey: PatientQueryKeys.missedDoses(),
        refetchOnWindowFocus: false,
        queryFn: () async {
          return await (widget.repository ?? AppDependencies.patientRepository)
              .getMissedDoses();
        },
      ),
      builder: (context, query) {
        final data = query.data;
        final recentDoses =
            (data?['recent_missed_doses'] as List<dynamic>?) ?? const [];

        return UseMutation<void, Map<String, dynamic>>(
          options: MutationOptions<void, Map<String, dynamic>>(
            mutationFn: (variables) =>
                (widget.repository ?? AppDependencies.patientRepository)
                    .markDoseAsTaken(date: variables['date']),
            onSuccess: (data, variables) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    AppCopy.text('text.dose_marked_as_taken_10499f6f'),
                  ),
                  backgroundColor: Colors.green,
                ),
              );
              final queryClient = QueryClientProvider.of(context);
              queryClient.invalidateQueries(PatientQueryKeys.homeData());
              queryClient.invalidateQueries(PatientQueryKeys.recordsFull());
              queryClient.invalidateQueries(PatientQueryKeys.dosageCalendar(3));
              query.refetch();
            },
            onError: (error, variables) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(error.toString()),
                  backgroundColor: Colors.red,
                ),
              );
            },
          ),
          builder: (context, mutation) {
            final Widget body;
            if (query.isError) {
              body = KeyedSubtree(
                key: const ValueKey('patient-dosage-error'),
                child: ApiErrorState(
                  error: query.error,
                  onRetry: () => query.refetch(),
                ),
              );
            } else if (!query.hasData) {
              body = KeyedSubtree(
                key: const ValueKey('patient-dosage-loading'),
                child: PageSkeleton(
                  cardCount: 3,
                  padding: PortalLayout.pagePadding(
                    embedInShell: widget.embedInShell,
                  ),
                ),
              );
            } else {
              body = KeyedSubtree(
                key: const ValueKey('patient-dosage-ready'),
                child: RefreshIndicator(
                  onRefresh: () async {
                    QueryClientProvider.of(context).invalidateQueries(
                      PatientQueryKeys.dosageCalendar(3),
                    );
                    await query.refetch();
                  },
                  child: SingleChildScrollView(
                    padding: PortalLayout.pagePadding(
                      embedInShell: widget.embedInShell,
                    ),
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Container(
                      padding: PortalLayout.cardInsetsComfortable,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(
                          PortalLayout.cardRadius,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TodayDoseSection(
                            repository:
                                widget.repository ??
                                AppDependencies.patientRepository,
                            recording: mutation.isLoading,
                            onRecord: (date, dose) => _showMarkAsTakenDialog(
                              date,
                              mutation,
                              dose: dose,
                            ),
                          ),
                          PortalLayout.sectionSpacerTight,
                          DosageSection(
                            title: AppCopy.label('Doses not recorded'),
                            subtitle: AppCopy.label(
                              'Unrecorded doses from the last 7 days.\nTap a date to record it as taken.',
                            ),
                            children: [
                              if (recentDoses.isEmpty)
                                Center(
                                  child: Padding(
                                    padding: PortalLayout.cardInsetsComfortable,
                                    child: Text(
                                      AppCopy.label(
                                        'No unrecorded doses in the last 7 days',
                                      ),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cardWidth = constraints.maxWidth < 380
                                        ? ((constraints.maxWidth -
                                                      PortalLayout.itemGap) /
                                                  2)
                                              .clamp(120.0, 180.0)
                                        : 180.0;
                                    return Wrap(
                                      spacing: PortalLayout.itemGap,
                                      runSpacing: PortalLayout.itemGap,
                                      children: [
                                        for (final value in recentDoses)
                                          SizedBox(
                                            width: cardWidth,
                                            height: 64,
                                            child: DosageDateCard(
                                              date: value.toString(),
                                              isClickable: !mutation.isLoading,
                                              onTap: () =>
                                                  _showMarkAsTakenDialog(
                                                    value.toString(),
                                                    mutation,
                                                  ),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                            ],
                          ),
                          PortalLayout.sectionSpacerTight,
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final targetTab = await Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.patientDosageCalendar);
                                if (targetTab is int && mounted) {
                                  _handleNav(targetTab);
                                }
                              },
                              icon: const Icon(
                                Icons.calendar_month_rounded,
                                size: 20,
                              ),
                              label: Text(
                                AppCopy.text(
                                  'text.view_dosage_calendar_9b4abf99',
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF4338CA),
                                side: const BorderSide(
                                  color: Color(0xFFC7D2FE),
                                  width: 1.4,
                                ),
                                backgroundColor: const Color(0xFFF8FAFC),
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal:
                                      PortalLayout.cardPaddingComfortable,
                                  vertical: PortalLayout.itemGap,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    PortalLayout.controlRadius,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            return _buildPageContainer(
              bodyDecoration: PatientScaffold.dosageBodyDecoration,
              body: body,
            );
          },
        );
      },
    );
  }

  Widget _buildPageContainer({
    required Widget body,
    Decoration? bodyDecoration,
  }) {
    if (widget.embedInShell) {
      return body;
    }

    return PatientScaffold(
      pageTitle: AppCopy.text('text.dosage_management_e665ec7f'),
      currentNavIndex: _currentNavIndex,
      bodyDecoration: bodyDecoration,
      onNavChanged: _handleNav,
      body: body,
    );
  }

  void _showMarkAsTakenDialog(
    String date,
    MutationResult<void, Map<String, dynamic>> mutation, {
    double? dose,
  }) {
    showMarkDoseConfirmationDialog(
      context,
      date: date,
      dose: dose,
      onConfirm: () => mutation.mutate({'date': date}),
    );
  }

  void _handleNav(int index) {
    if (index == _currentNavIndex) return;
    if (widget.embedInShell) {
      widget.onTabChanged?.call(index);
      return;
    }
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patient);
        break;
      case 1:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientUpdateINR);
        break;
      case 2:
        break;
      case 3:
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRoutes.patientHealthReports);
        break;
      case 4:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientProfile);
        break;
    }
  }
}

/// Uses the server's clinical date and recording state, never the device clock.
class _TodayDoseSection extends StatelessWidget {
  const _TodayDoseSection({
    required this.repository,
    required this.recording,
    required this.onRecord,
  });
  final PatientRepository repository;
  final bool recording;
  final void Function(String date, double? dose) onRecord;

  @override
  Widget build(BuildContext context) => UseQuery<Map<String, dynamic>>(
    options: QueryOptions<Map<String, dynamic>>(
      queryKey: PatientQueryKeys.dosageCalendar(3),
      refetchOnWindowFocus: false,
      queryFn: () => repository.getDosageCalendar(),
    ),
    builder: (context, query) {
      if (query.isError) {
        return ApiErrorState(
          error: query.error,
          onRetry: () => query.refetch(),
          compact: true,
        );
      }
      if (query.isLoading || !query.hasData) {
        return const LinearProgressIndicator();
      }
      final history = query.data!['dose_history'] as Map?;
      final info = TodayDoseInfo.fromDoseHistoryMap(history);
      return TodayDoseCard(
        info: info,
        recording: recording,
        onRecord: onRecord,
        elevated: false,
      );
    },
  );
}
