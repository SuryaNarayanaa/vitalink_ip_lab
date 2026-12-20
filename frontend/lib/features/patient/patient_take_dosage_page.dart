import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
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
                        color: Colors.white.withValues(alpha: 0.9),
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
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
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
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade600,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal:
                                      PortalLayout.cardPaddingComfortable,
                                  vertical: PortalLayout.itemGap,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    PortalLayout.controlRadius,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          PortalLayout.sectionSpacerTight,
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
                            title: AppCopy.text('text.missed_doses_22386d06'),
                            subtitle: AppCopy.text(
                              'text.missed_doses_from_the_last_7_days_tap_a_date_to__6902e33d',
                            ),
                            children: [
                              if (recentDoses.isEmpty)
                                Center(
                                  child: Padding(
                                    padding: PortalLayout.cardInsetsComfortable,
                                    child: Text(
                                      AppCopy.text(
                                        'text.no_missed_doses_in_the_last_7_days_93fe0353',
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
    final doseLabel = dose != null ? _formatDoseMg(dose) : null;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(24),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.medication_rounded,
                color: Colors.green.shade700,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppCopy.text('text.mark_dose_as_taken_e1d250c0'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              AppCopy.text(
                'text.are_you_sure_you_want_to_mark_this_dose_as_taken_567c56a5',
              ),
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF666666),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade50, Colors.green.shade100],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200, width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 20,
                    color: Colors.green.shade700,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      doseLabel != null ? '$date • $doseLabel' : date,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    AppCopy.text('text.cancel_35afca3b'),
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    mutation.mutate({'date': date});
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    AppCopy.text('text.confirm_a183c9ef'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      ),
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

String _formatDoseMg(num amount) {
  final formatted = amount == amount.roundToDouble()
      ? amount.toInt().toString()
      : amount.toString();
  return '$formatted mg';
}

String _copyOrFallback(String key, String fallback) {
  final value = AppCopy.text(key);
  return value == key ? AppCopy.label(fallback) : value;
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
      Widget content;
      if (query.isError) {
        content = ApiErrorState(
          error: query.error,
          onRetry: () => query.refetch(),
          compact: true,
        );
      } else if (query.isLoading || !query.hasData) {
        content = const LinearProgressIndicator();
      } else {
        final history = query.data!['dose_history'] as Map?;
        final todayKey = history?['today']?.toString();
        final today = DateTime.tryParse(todayKey ?? '');
        final days = history?['days'] as List? ?? const [];
        final matches = days.whereType<Map>().where(
          (day) => day['date'] == todayKey,
        );
        final day = matches.isEmpty ? null : matches.first;
        final state = day?['state'];
        final amount = day?['amount'];
        final hasAmount = amount is num && amount.isFinite && amount > 0;
        final canRecord = today != null && state == 'pending' && hasAmount;
        final message = switch (state) {
          'taken' => _copyOrFallback(
            'text.todays_dose_taken',
            "Today's dose is recorded as taken.",
          ),
          'not_scheduled' => _copyOrFallback(
            'text.todays_dose_not_scheduled',
            AppCopy.label('No dose is scheduled for today.'),
          ),
          'pending' when canRecord => _copyOrFallback(
            'text.todays_dose_pending',
            "Record today's scheduled dose after taking it.",
          ),
          _ => _copyOrFallback(
            'text.todays_dose_unavailable',
            "Today's schedule is unavailable. Refresh or contact your doctor.",
          ),
        };
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (today != null)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(DateFormat('dd-MM-yyyy', 'en_US').format(today)),
                  if (hasAmount)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFC7D2FE)),
                      ),
                      child: Text(
                        _formatDoseMg(amount),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4338CA),
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            Text(message),
            if (canRecord)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ElevatedButton.icon(
                  key: const ValueKey('record-todays-dose'),
                  onPressed: recording
                      ? null
                      : () => onRecord(
                          DateFormat('dd-MM-yyyy', 'en_US').format(today),
                          amount.toDouble(),
                        ),
                  icon: const Icon(Icons.check),
                  label: Text(
                    recording
                        ? _copyOrFallback(
                            'text.recording_dose',
                            AppCopy.label('Recording dose...'),
                          )
                        : _copyOrFallback(
                            'text.mark_todays_dose_as_taken',
                            "Mark today's dose as taken",
                          ),
                  ),
                ),
              ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _copyOrFallback('text.todays_dose_title', "Today's dose"),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          content,
        ],
      );
    },
  );
}
