import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/features/patient/widgets/inr_history_trend.dart';
import 'package:frontend/features/patient/widgets/today_dose_card.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';

class PatientPage extends StatefulWidget {
  final bool embedInShell;
  final ValueChanged<int>? onTabChanged;
  final PatientRepository? repository;
  final String? focusSection;
  final int focusNonce;
  final int unreadDoctorUpdatesCount;
  final Map<String, dynamic>? latestDoctorUpdate;
  final VoidCallback? onOpenDoctorUpdate;
  final VoidCallback? onDismissDoctorUpdate;
  final VoidCallback? onOpenAllUpdates;

  const PatientPage({
    super.key,
    this.embedInShell = false,
    this.onTabChanged,
    this.repository,
    this.focusSection,
    this.focusNonce = 0,
    this.unreadDoctorUpdatesCount = 0,
    this.latestDoctorUpdate,
    this.onOpenDoctorUpdate,
    this.onDismissDoctorUpdate,
    this.onOpenAllUpdates,
  });

  @override
  State<PatientPage> createState() => _PatientPageState();
}

class _PatientPageState extends State<PatientPage> {
  final int _currentNavIndex = 0;
  final GlobalKey _instructionsKey = GlobalKey();
  final GlobalKey _nextReviewKey = GlobalKey();
  final GlobalKey _prescriptionKey = GlobalKey();
  String? _pendingFocusSection;

  @override
  void initState() {
    super.initState();
    _pendingFocusSection = widget.focusSection;
  }

  @override
  void didUpdateWidget(covariant PatientPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusSection != null &&
        (widget.focusSection != oldWidget.focusSection ||
            widget.focusNonce != oldWidget.focusNonce)) {
      _pendingFocusSection = widget.focusSection;
      _scheduleFocusScroll();
    }
  }

  void _scheduleFocusScroll() {
    final target = _pendingFocusSection;
    if (target == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pendingFocusSection != target) return;
      final key = switch (target) {
        'prescription' => _prescriptionKey,
        'next_review' => _nextReviewKey,
        'instructions' => _instructionsKey,
        _ => null,
      };
      final ctx = key?.currentContext;
      if (ctx == null) return;
      _pendingFocusSection = null;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.08,
        duration: AppMotion.duration(context, AppMotion.layout),
        curve: AppMotion.easeOutQuart,
      );
    });
  }

  PatientRepository get _repo =>
      widget.repository ?? AppDependencies.patientRepository;

  void _openUpdateInr() {
    if (widget.embedInShell) {
      widget.onTabChanged?.call(1);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.patientUpdateINR);
    }
  }

  void _openDosageTab() {
    if (widget.embedInShell) {
      widget.onTabChanged?.call(2);
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.patientTakeDosage);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<Map<String, dynamic>>(
      options: QueryOptions<Map<String, dynamic>>(
        queryKey: PatientQueryKeys.homeData(),
        // Package default staleTime is already 5m; only cut focus-driven refetches.
        refetchOnWindowFocus: false,
        queryFn: _repo.getHomeData,
      ),
      builder: (context, query) {
        return UseMutation<void, Map<String, dynamic>>(
          options: MutationOptions<void, Map<String, dynamic>>(
            mutationFn: (variables) =>
                _repo.markDoseAsTaken(date: variables['date']),
            onSuccess: (_, _) {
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
              queryClient.invalidateQueries(PatientQueryKeys.missedDoses());
              query.refetch();
            },
            onError: (error, _) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(error.toString()),
                  backgroundColor: Colors.red,
                ),
              );
            },
          ),
          builder: (context, doseMutation) {
            final Widget body;
            // Error first so a failed fetch without data is not masked as loading.
            if (query.isError && !query.hasData) {
              body = KeyedSubtree(
                key: const ValueKey('patient-home-error'),
                child: ApiErrorState(
                  error: query.error,
                  onRetry: () => query.refetch(),
                ),
              );
            } else if (query.isLoading || !query.hasData) {
              body = const KeyedSubtree(
                key: ValueKey('patient-home-loading'),
                child: PageSkeleton(cardCount: 4),
              );
            } else {
              if (_pendingFocusSection != null) {
                _scheduleFocusScroll();
              }
              final data = query.data!;
              final profile = data['profile'] as Map<String, dynamic>;
              final latestINR = (data['latestINR'] as num?)?.toDouble() ?? 0.0;
              final latestINRDate = data['latestINRDate']?.toString() ?? 'N/A';
              final history = data['history'] as List;
              final latestInrHasData = data['latestINRHasData'] == true;
              final todayDoseRaw = data['todayDose'] is Map
                  ? Map<String, dynamic>.from(data['todayDose'] as Map)
                  : null;
              final todayDose = TodayDoseInfo.fromTodayDoseMap(todayDoseRaw);
              final opNumber = profile['opNumber']?.toString().trim() ?? '';

              body = KeyedSubtree(
                key: const ValueKey('patient-home-ready'),
                child: RefreshIndicator(
                  onRefresh: () async => query.refetch(),
                  child: SingleChildScrollView(
                    padding: PortalLayout.pagePadding(
                      embedInShell: widget.embedInShell,
                      top: PortalLayout.pageTop,
                    ),
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Compact greeting header
                        _buildSectionCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (profile['name'] ??
                                          AppCopy.text(
                                            'text.guest_patient_8f1027a',
                                          ))
                                      .toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF2D3748),
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              if (opNumber.isNotEmpty) ...[
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEEF2FF),
                                    borderRadius: BorderRadius.circular(
                                      PortalLayout.pillRadius,
                                    ),
                                    border: Border.all(
                                      color: const Color(0xFFC7D2FE),
                                    ),
                                  ),
                                  child: Text(
                                    AppCopy.text(
                                      'text.op_value1_38c57f2b',
                                      arguments: {'value1': opNumber},
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF4338CA),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        PortalLayout.sectionSpacerTight,

                        // Priority 1: Today's prescribed dose action card
                        if (todayDose != null) ...[
                          TodayDoseCard(
                            info: todayDose,
                            recording: doseMutation.isLoading,
                            therapyDrug: profile['therapyDrug']?.toString(),
                            onOpenDosageHistory: _openDosageTab,
                            onRecord: (date, dose) =>
                                showMarkDoseConfirmationDialog(
                                  context,
                                  date: date,
                                  dose: dose,
                                  onConfirm: () =>
                                      doseMutation.mutate({'date': date}),
                                ),
                          ),
                          PortalLayout.sectionSpacerTight,
                        ],

                        // Priority 2: Contextual unread doctor update (replaces repetitive blocking dialog)
                        if (widget.unreadDoctorUpdatesCount > 0 &&
                            widget.latestDoctorUpdate != null) ...[
                          _buildDoctorUpdateBanner(
                            widget.latestDoctorUpdate!,
                            widget.unreadDoctorUpdatesCount,
                          ),
                          PortalLayout.sectionSpacerTight,
                        ],

                        // Priority 2b: Current doctor instructions
                        KeyedSubtree(
                          key: _instructionsKey,
                          child: Column(
                            children: [
                              if (profile['instructions'] is List &&
                                  (profile['instructions'] as List).isNotEmpty)
                                ...List.generate(
                                  (profile['instructions'] as List).length,
                                  (index) {
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: PortalLayout.sectionGapTight,
                                      ),
                                      child: _buildSectionCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              AppCopy.text(
                                                'text.instruction_6effe3ff',
                                              ),
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                            PortalLayout.labelSpacer,
                                            Text(
                                              profile['instructions'][index]
                                                      ?.toString() ??
                                                  '',
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF2D3748),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: PortalLayout.sectionGapTight,
                                  ),
                                  child: _buildSectionCard(
                                    child: Text(
                                      AppCopy.text(
                                        'text.no_special_instructions_recorded_c6379614',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // Priority 3 & 4: Upcoming review + Latest INR & target range
                        KeyedSubtree(
                          key: _nextReviewKey,
                          child: _buildSectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: PatientInrContext(
                                        reading: latestInrHasData
                                            ? latestINR
                                            : null,
                                        min: profile['targetINRMin'] as num?,
                                        max: profile['targetINRMax'] as num?,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.tonalIcon(
                                      key: const ValueKey('home-submit-inr'),
                                      onPressed: _openUpdateInr,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFFEEF2FF),
                                        foregroundColor: const Color(0xFF4338CA),
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.add_chart_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        AppCopy.text('text.update_inr_6061f393'),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: PortalLayout.itemGap,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                                _buildRowItem(
                                  label: AppCopy.text(
                                    'text.next_review_date_6e505a90',
                                  ),
                                  value: profile['nextReviewDate'] ?? 'N/A',
                                  valueStyle: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF2D3748),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: PortalLayout.itemGap,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                                _buildRowItem(
                                  label: AppCopy.text('text.target_inr_625b0bf'),
                                  value: patientTargetDisplay(
                                    profile['targetINRMin'] as num?,
                                    profile['targetINRMax'] as num?,
                                  ),
                                  valueStyle: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1A365D),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: PortalLayout.itemGap,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final isCompact =
                                        constraints.maxWidth < 340;
                                    return isCompact
                                        ? Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                AppCopy.text(
                                                  'text.latest_inr_f6ce811d',
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF718096),
                                                  letterSpacing: 1.0,
                                                ),
                                              ),
                                              PortalLayout.labelSpacer,
                                              Text(
                                                latestInrHasData
                                                    ? latestINR.toStringAsFixed(
                                                        1,
                                                      )
                                                    : '—',
                                                style: TextStyle(
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.w900,
                                                  color: latestInrHasData
                                                      ? const Color(0xFF6366F1)
                                                      : const Color(0xFF64748B),
                                                ),
                                              ),
                                              if (latestInrHasData)
                                                Text(
                                                  latestINRDate,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                            ],
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                AppCopy.text(
                                                  'text.latest_inr_f6ce811d',
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF718096),
                                                  letterSpacing: 1.0,
                                                ),
                                              ),
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    latestInrHasData
                                                        ? latestINR
                                                              .toStringAsFixed(
                                                                1,
                                                              )
                                                        : '—',
                                                    style: TextStyle(
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: latestInrHasData
                                                          ? const Color(
                                                              0xFF6366F1,
                                                            )
                                                          : const Color(
                                                              0xFF64748B,
                                                            ),
                                                    ),
                                                  ),
                                                  if (latestInrHasData)
                                                    Text(
                                                      latestINRDate,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Color(
                                                          0xFF64748B,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        PortalLayout.sectionSpacer,

                        // Priority 4b: INR History Trend
                        _buildSectionCard(
                          child: InrHistoryTrend(
                            history: history.cast<Map<String, dynamic>>(),
                            targetMin: (profile['targetINRMin'] as num?)
                                ?.toDouble(),
                            targetMax: (profile['targetINRMax'] as num?)
                                ?.toDouble(),
                          ),
                        ),
                        PortalLayout.sectionSpacer,

                        // Priority 5: Prescription Grid Card
                        KeyedSubtree(
                          key: _prescriptionKey,
                          child: _buildSectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppCopy.text(
                                    'text.current_prescription_920c9de6',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF2D3748),
                                  ),
                                ),
                                PortalLayout.sectionSpacerTight,
                                _buildPrescriptionTable(
                                  profile['weeklyDosage'] ?? {},
                                ),
                              ],
                            ),
                          ),
                        ),
                        PortalLayout.sectionSpacerTight,

                        // Monitoring & Side Effects Card
                        _buildSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppCopy.text('text.monitoring_logs_6584b3a6'),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF2D3748),
                                ),
                              ),
                              PortalLayout.sectionSpacerTight,
                              _buildHealthNote(
                                AppCopy.label('Side Effects'),
                                _monitoringValue(
                                  profile,
                                  type: 'SIDE_EFFECT',
                                  mappedKey: 'sideEffects',
                                  fallback: AppCopy.label('None Reported'),
                                ),
                              ),
                              _buildHealthNote(
                                AppCopy.label('Lifestyle'),
                                _monitoringValue(
                                  profile,
                                  type: 'LIFESTYLE',
                                  mappedKey: 'lifestyleChanges',
                                  fallback: AppCopy.label('Not recorded'),
                                ),
                              ),
                              _buildHealthNote(
                                AppCopy.label('Other Meds'),
                                _monitoringValue(
                                  profile,
                                  type: 'OTHER_MEDS',
                                  mappedKey: 'otherMedication',
                                  fallback: AppCopy.label('Not recorded'),
                                ),
                              ),
                              _buildHealthNote(
                                AppCopy.label('Illness'),
                                _monitoringValue(
                                  profile,
                                  type: 'ILLNESS',
                                  mappedKey: 'prolongedIllness',
                                  fallback: AppCopy.label('Not recorded'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        PortalLayout.sectionSpacerTight,

                        // Care Team & Reference Details (secondary to daily actions)
                        _buildSectionCard(
                          child: _buildSummaryTable([
                            {
                              'label': AppCopy.label('Assigned Doctor'),
                              'value':
                                  profile['doctorName'] ??
                                  AppCopy.label('Unassigned'),
                            },
                            {
                              'label': AppCopy.label('Assigned Therapy'),
                              'value': _displayTherapyDrug(
                                profile['therapyDrug'],
                              ),
                            },
                            {
                              'label': AppCopy.label('Primary Caregiver'),
                              'value': profile['caregiver'] ?? 'N/A',
                            },
                            {
                              'label': AppCopy.label('Patient Phone'),
                              'value': profile['phone'] ?? 'N/A',
                            },
                            {
                              'label': AppCopy.label('Emergency Kin'),
                              'value': profile['kinName'] ?? 'N/A',
                            },
                            {
                              'label': AppCopy.label('Kin Contact'),
                              'value': profile['kinPhone'] ?? 'N/A',
                            },
                          ]),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return _buildPageContainer(
              bodyDecoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFC0C9FA), Color(0xFFFDC5DF)],
                ),
              ),
              body: body,
            );
          },
        );
      },
    );
  }

  Widget _buildDoctorUpdateBanner(Map<String, dynamic> update, int count) {
    final title = AppCopy.notification(update, 'title').trim();
    final message = AppCopy.notification(update, 'message').trim();
    return Container(
      key: const ValueKey('home-doctor-update-banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFA5B4FC), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                size: 18,
                color: Color(0xFF4338CA),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.isNotEmpty
                      ? title
                      : AppCopy.text('text.new_doctor_updates_9bf78676'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E1B4B),
                  ),
                ),
              ),
              if (count > 1)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4F46E5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+${count - 1}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF312E81),
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (widget.onOpenDoctorUpdate != null)
                FilledButton(
                  onPressed: widget.onOpenDoctorUpdate,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    AppCopy.label('Open update'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (count > 1 && widget.onOpenAllUpdates != null)
                OutlinedButton(
                  onPressed: widget.onOpenAllUpdates,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4338CA),
                    side: const BorderSide(color: Color(0xFFA5B4FC)),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(AppCopy.text('text.view_updates_c103f88e')),
                ),
              if (widget.onDismissDoctorUpdate != null)
                TextButton(
                  onPressed: widget.onDismissDoctorUpdate,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF475569),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(AppCopy.label('Mark read')),
                ),
            ],
          ),
        ],
      ),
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
      pageTitle: AppCopy.text('text.dashboard_11f6d87b'),
      currentNavIndex: _currentNavIndex,
      onNavChanged: _handleNav,
      bodyDecoration: bodyDecoration,
      body: body,
    );
  }

  Widget _buildSectionCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: padding ?? PortalLayout.cardInsetsComfortable,
      child: child,
    );
  }

  Widget _buildRowItem({
    required String label,
    required String value,
    TextStyle? valueStyle,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 340;

        return isCompact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF718096),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style:
                        valueStyle ??
                        const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF2D3748),
                        ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF718096),
                      letterSpacing: 1.0,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style:
                          valueStyle ??
                          const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2D3748),
                          ),
                    ),
                  ),
                ],
              );
      },
    );
  }

  Widget _buildSummaryTable(List<Map<String, String>> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: items.map((item) {
          final isLast = item == items.last;
          return Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: isLast
                    ? BorderSide.none
                    : const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 340;

                return isCompact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 16,
                            ),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF8FAFC),
                              border: Border(
                                bottom: BorderSide(
                                  color: Color(0xFFE2E8F0),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Text(
                              item['label']!.toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                color: Color(0xFF64748B),
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                              horizontal: 16,
                            ),
                            child: Text(
                              item['value']!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF8FAFC),
                                border: Border(
                                  right: BorderSide(
                                    color: Color(0xFFE2E8F0),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: Text(
                                item['label']!.toUpperCase(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              child: Text(
                                item['value']!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPrescriptionTable(Map<String, dynamic> dosage) {
    final days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final dayKeys = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      border: Border(
                        right: BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                      ),
                    ),
                    child: Text(
                      AppCopy.text('text.day_2905d15d'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      AppCopy.text('text.dose_mg_d8858ca3'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...List.generate(days.length, (index) {
            final day = days[index];
            final dayKey = dayKeys[index];
            final isLast = day == 'SUN';
            final doseValue = dosage[dayKey];
            final dose = (doseValue is num)
                ? doseValue
                : (doseValue is String ? double.tryParse(doseValue) ?? 0 : 0);
            return Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: isLast
                      ? BorderSide.none
                      : const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        border: Border(
                          right: BorderSide(
                            color: Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: Text(
                        AppCopy.label(day[0]+day.substring(1).toLowerCase()),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        dose.toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFF4F46E5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _displayTherapyDrug(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty || text.toUpperCase() == 'N/A') return AppCopy.label('Not recorded');
    return text;
  }

  /// Prefer flattened profile fields; fall back to raw healthLogs by type.
  String _monitoringValue(
    Map<String, dynamic> profile, {
    required String type,
    required String mappedKey,
    required String fallback,
  }) {
    final fromLogs = PatientRepository.healthLogDescription(
      profile['healthLogs'] as List? ??
          profile['health_logs'] as List? ??
          const [],
      type,
    );
    if (fromLogs != null && fromLogs.isNotEmpty) return fromLogs;

    final mapped = profile[mappedKey]?.toString().trim();
    if (mapped != null && mapped.isNotEmpty) return mapped;
    return fallback;
  }

  Widget _buildHealthNote(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 340;

          return isCompact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF64748B),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        label.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF64748B),
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                );
        },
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
        break;
      case 1:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientUpdateINR);
        break;
      case 2:
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientTakeDosage);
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

/// Factual target comparison, never a clinician condition or urgency assessment.
class PatientInrContext extends StatelessWidget {
  const PatientInrContext({super.key, this.reading, this.min, this.max});
  final double? reading;
  final num? min;
  final num? max;
  @override
  Widget build(BuildContext context) {
    final validTarget = patientTargetDisplay(min, max) != AppCopy.label('Not recorded');
    final hasReading = reading != null && reading!.isFinite && reading! > 0;
    final within =
        hasReading && validTarget && reading! >= min! && reading! <= max!;
    final outOfRange = hasReading && validTarget && !within;
    final label = !hasReading
        ? AppCopy.label('No INR recorded')
        : !validTarget
        ? AppCopy.label('INR target not available')
        : reading! < min!
        ? AppCopy.label('Latest INR: Below target')
        : reading! > max!
        ? AppCopy.label('Latest INR: Above target')
        : AppCopy.label('Latest INR: Within target');
    final bgColor = within
        ? const Color(0xFFDCFCE7)
        : outOfRange
        ? const Color(0xFFFEF3C7)
        : const Color(0xFFF3F4F6);
    final fgColor = within
        ? const Color(0xFF166534)
        : outOfRange
        ? const Color(0xFF92400E)
        : const Color(0xFF374151);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PortalLayout.itemGap,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(PortalLayout.pillRadius),
        border: outOfRange
            ? Border.all(color: const Color(0xFFF59E0B), width: 1)
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fgColor,
        ),
      ),
    );
  }
}

String patientTargetDisplay(num? min, num? max) {
  if (min == null ||
      max == null ||
      !min.isFinite ||
      !max.isFinite ||
      min <= 0 ||
      min >= max) {
    return AppCopy.label('Not recorded');
  }
  return '$min - $max';
}
