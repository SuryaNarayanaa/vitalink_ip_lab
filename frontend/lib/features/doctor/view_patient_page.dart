import 'dart:async';

import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/widgets/common/dose_history_card.dart';
import 'package:frontend/features/doctor/doctor_reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/patient_detail_model.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';
import 'package:intl/intl.dart';

/// Page to view and manage a single patient's details.
class ViewPatientPage extends StatefulWidget {
  final String opNumber;
  final DoctorRepository? repository;
  final List<PatientModel>? allPatients;
  final int? initialIndex;

  const ViewPatientPage({
    super.key,
    required this.opNumber,
    this.repository,
    this.allPatients,
    this.initialIndex,
  });

  @override
  State<ViewPatientPage> createState() => _ViewPatientPageState();
}

class _ViewPatientPageState extends State<ViewPatientPage> {
  late final DoctorRepository _repo =
      widget.repository ?? AppDependencies.doctorRepository;
  late PageController _pageController;
  late int _currentIndex;
  late String _currentOpNumber;

  @override
  void initState() {
    super.initState();
    final patients = widget.allPatients;
    if (patients != null && patients.isNotEmpty) {
      _currentIndex = (widget.initialIndex ?? 0).clamp(0, patients.length - 1);
      final initialOp = patients[_currentIndex].opNumber?.trim();
      _currentOpNumber = (initialOp != null && initialOp.isNotEmpty)
          ? initialOp
          : widget.opNumber;
    } else {
      _currentIndex = 0;
      _currentOpNumber = widget.opNumber;
    }
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleAdjacentPrefetch();
  }

  void _scheduleAdjacentPrefetch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final patients = widget.allPatients;
      if (patients == null || patients.length < 2) return;
      final client = QueryClientProvider.of(context);
      for (final index in [_currentIndex + 1, _currentIndex - 1]) {
        if (index < 0 || index >= patients.length) continue;
        final op = patients[index].opNumber;
        if (op == null || op.trim().isEmpty || op == _currentOpNumber) continue;
        // Creating the existing query starts its fetch. Opening that page uses
        // the same instance, including an in-flight request or completed data.
        client.getQuery<PatientDetailModel>(
          DoctorQueryKeys.patientDetail(op),
          () => _repo.getPatientDetail(op),
        );
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToPatient(int index) {
    if (widget.allPatients == null ||
        index < 0 ||
        index >= widget.allPatients!.length) {
      return;
    }
    final patient = widget.allPatients![index];
    setState(() {
      _currentIndex = index;
      _currentOpNumber = patient.opNumber?.trim() ?? '';
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final hasMultiple =
        widget.allPatients != null && widget.allPatients!.length > 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          AppCopy.text('text.patient_details_d6e0a188'),
          style: const TextStyle(
            color: Color(0xFF1F2937),
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          if (hasMultiple)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text(
                  '${_currentIndex + 1}/${widget.allPatients!.length}',
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: hasMultiple
          ? PageView.builder(
              allowImplicitScrolling: true,
              controller: _pageController,
              itemCount: widget.allPatients!.length,
              onPageChanged: (index) {
                final patient = widget.allPatients![index];
                final op = patient.opNumber?.trim() ?? '';
                setState(() {
                  _currentIndex = index;
                  _currentOpNumber = op;
                });
                if (op.isNotEmpty) {
                  _scheduleAdjacentPrefetch();
                }
              },
              itemBuilder: (context, index) {
                final patient = widget.allPatients![index];
                final op = patient.opNumber?.trim();
                if (op == null || op.isEmpty) {
                  return Center(
                    child: Text(AppCopy.text('text.invalid_patient_fcb41989')),
                  );
                }
                return _PatientDetailContent(
                  key: ValueKey(op),
                  opNumber: op,
                  repository: _repo,
                  previewPatient: patient,
                  heroEnabled: index == _currentIndex,
                );
              },
            )
          : _PatientDetailContent(
              opNumber: _currentOpNumber,
              repository: _repo,
              previewPatient: widget.allPatients?.isNotEmpty == true
                  ? widget.allPatients!.first
                  : null,
              heroEnabled: true,
            ),
      bottomNavigationBar: hasMultiple
          ? Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: PortalLayout.pageGutter,
                vertical: PortalLayout.itemGap,
              ),
              child: SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _NavButton(
                      icon: Icons.chevron_left,
                      label: AppCopy.text('text.previous_ead1fb48'),
                      enabled: _currentIndex > 0,
                      onTap: () => _navigateToPatient(_currentIndex - 1),
                    ),
                    _NavButton(
                      icon: Icons.chevron_right,
                      label: AppCopy.text('text.next_dce2da08'),
                      iconAfter: true,
                      enabled: _currentIndex < widget.allPatients!.length - 1,
                      onTap: () => _navigateToPatient(_currentIndex + 1),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool iconAfter;

  const _NavButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.iconAfter = false,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return TextButton(
      onPressed: enabled ? onTap : null,
      style: TextButton.styleFrom(
        foregroundColor: enabled
            ? const Color(0xFF6366F1)
            : const Color(0xFFD1D5DB),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconAfter
            ? [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 4),
                Icon(icon, size: 20),
              ]
            : [
                Icon(icon, size: 20),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
      ),
    );
  }
}

class _PatientDetailContent extends StatefulWidget {
  final String opNumber;
  final DoctorRepository repository;
  final PatientModel? previewPatient;
  final bool heroEnabled;

  const _PatientDetailContent({
    super.key,
    required this.opNumber,
    required this.repository,
    this.previewPatient,
    this.heroEnabled = false,
  });

  @override
  State<_PatientDetailContent> createState() => _PatientDetailContentState();
}

class _PatientDetailContentState extends State<_PatientDetailContent> {
  bool _showReports = false;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<PatientDetailModel>(
      options: QueryOptions<PatientDetailModel>(
        queryKey: DoctorQueryKeys.patientDetail(widget.opNumber),
        queryFn: () => widget.repository.getPatientDetail(widget.opNumber),
      ),
      builder: (context, patientQuery) {
        if (patientQuery.isLoading && !patientQuery.hasData) {
          final preview = widget.previewPatient;
          if (preview == null) {
            return const Center(child: CircularProgressIndicator());
          }
          // Render the matching Hero identity card on frame 1 so the shared
          // element lands seamlessly while clinical detail cards load below.
          return SingleChildScrollView(
            padding: PortalLayout.pagePadding(embedInShell: false),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PatientHeaderCard(
                  patient: PatientDetailModel(
                    id: preview.id,
                    name: preview.name,
                    opNumber: preview.opNumber ?? widget.opNumber,
                    age: preview.age,
                    gender: preview.gender,
                    weeklyDosage: const {},
                  ),
                  opNumber: widget.opNumber,
                  heroEnabled: widget.heroEnabled,
                ),
                PortalLayout.sectionSpacer,
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const ListSkeleton(itemCount: 3, shrinkWrap: true),
              ],
            ),
          );
        }

        if (patientQuery.isError && !patientQuery.hasData) {
          return ApiErrorState(
            error: patientQuery.error,
            onRetry: () => patientQuery.refetch(),
          );
        }

        final patient = patientQuery.data;
        if (patient == null) {
          return Center(
            child: Text(AppCopy.text('text.patient_not_found_ae477cdf')),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await patientQuery.refetch();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: PortalLayout.pagePadding(embedInShell: false),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (patientQuery.isLoading) const LinearProgressIndicator(),
                if (patientQuery.isError)
                  ApiErrorState(
                    error: patientQuery.error,
                    onRetry: () => patientQuery.refetch(),
                    compact: true,
                  ),
                // Patient Header Card — primary identity
                _PatientHeaderCard(
                  patient: patient,
                  opNumber: widget.opNumber,
                  heroEnabled: widget.heroEnabled,
                ),

                PortalLayout.sectionSpacer,

                // Quick Actions
                _QuickActionsCard(
                  opNumber: widget.opNumber,
                  patient: patient,
                  repository: widget.repository,
                  onPatientUpdated: () => patientQuery.refetch(),
                ),

                PortalLayout.sectionSpacer,

                // Medical Configuration
                _MedicalConfigCard(patient: patient),

                PortalLayout.sectionSpacerTight,

                // Weekly Dosage
                _DosageCard(
                  opNumber: widget.opNumber,
                  patient: patient,
                  repository: widget.repository,
                  onUpdated: () => patientQuery.refetch(),
                ),

                PortalLayout.sectionSpacerTight,

                // Next of Kin
                _NextOfKinCard(patient: patient),

                PortalLayout.sectionSpacerTight,

                // Medical History
                _MedicalHistoryCard(patient: patient),

                PortalLayout.sectionSpacerTight,

                // Side effects & other monitoring logs from patient health reports
                _MonitoringLogsCard(patient: patient),

                PortalLayout.sectionSpacer,

                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          title: Text(
                            AppCopy.text(
                              'text.review_patient_reports_cfde8ef7',
                            ),
                          ),
                        ),
                        body: DoctorReportsPage(
                          repository: widget.repository,
                          initialPatientOp: widget.opNumber,
                          initialPatientName: patient.name,
                        ),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(
                    AppCopy.text('text.review_patient_reports_cfde8ef7'),
                  ),
                ),
                PortalLayout.sectionSpacerTight,
                // INR Reports Section
                _InrReportsCard(
                  opNumber: widget.opNumber,
                  repository: widget.repository,
                  isExpanded: _showReports,
                  onToggle: () => setState(() => _showReports = !_showReports),
                ),
                PortalLayout.sectionSpacer,
                DoseHistoryCard(
                  key: ValueKey(widget.opNumber),
                  history: patient.doseHistory,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PatientHeaderCard extends StatelessWidget {
  final PatientDetailModel patient;
  final String opNumber;
  final bool heroEnabled;

  const _PatientHeaderCard({
    required this.patient,
    required this.opNumber,
    this.heroEnabled = false,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final effectiveOp = (patient.opNumber ?? opNumber).trim();
    return Container(
      padding: PortalLayout.cardInsetsComfortable,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          PatientAvatarHero(
            name: patient.name,
            opNumber: effectiveOp,
            size: 72,
            heroEnabled: heroEnabled,
          ),
          const SizedBox(width: PortalLayout.cardPadding),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PatientIdentity(
                  name: patient.name,
                  opNumber: effectiveOp,
                  heroEnabled: heroEnabled,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
                PortalLayout.metaSpacer,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _InfoChip(
                      icon: Icons.badge_outlined,
                      label: AppCopy.text(
                        'text.op_value1_38c57f2b',
                        arguments: {
                          'value1': (patient.opNumber ?? opNumber).toString(),
                        },
                      ),
                      color: const Color(0xFF6366F1),
                    ),
                    if (patient.age != null)
                      _InfoChip(
                        icon: Icons.cake_outlined,
                        label: AppCopy.text(
                          'text.value1_yrs_bf2538c5',
                          arguments: {'value1': (patient.age).toString()},
                        ),
                        color: const Color(0xFF059669),
                      ),
                    if (patient.gender != null)
                      _InfoChip(
                        icon: switch (patient.gender) {
                          'Male' => Icons.male,
                          'Female' => Icons.female,
                          _ => Icons.person,
                        },
                        label: patient.gender!,
                        color: const Color(0xFFF59E0B),
                      ),
                  ],
                ),
                if (patient.phone != null) ...[
                  PortalLayout.labelSpacer,
                  Row(
                    children: [
                      const Icon(
                        Icons.phone,
                        size: 14,
                        color: Color(0xFF6B7280),
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        patient.phone!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  final String opNumber;
  final PatientDetailModel patient;
  final DoctorRepository repository;
  final VoidCallback onPatientUpdated;

  const _QuickActionsCard({
    required this.opNumber,
    required this.patient,
    required this.repository,
    required this.onPatientUpdated,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Container(
      padding: PortalLayout.cardInsets,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppCopy.text('text.quick_actions_8d04349f'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
          ),
          PortalLayout.itemSpacer,
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.calendar_month,
                  label: AppCopy.label('Change date'),
                  color: const Color(0xFF6366F1),
                  onTap: () => _showUpdateReviewDialog(context),
                ),
              ),
              PortalLayout.columnSpacer,
              Expanded(
                child: _ActionButton(
                  icon: Icons.swap_horiz,
                  label: AppCopy.text('text.reassign_9376a1e1'),
                  color: const Color(0xFFF59E0B),
                  onTap: () => _showReassignDialog(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showUpdateReviewDialog(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final queryClient = QueryClientProvider.of(context);
    final rawCurrent = patient.medicalConfig?['next_review_date'];
    DateTime? currentReviewDate;
    if (rawCurrent is DateTime) {
      currentReviewDate = DateTime(
        rawCurrent.year,
        rawCurrent.month,
        rawCurrent.day,
      );
    } else if (rawCurrent != null) {
      final parsed = DateTime.tryParse(rawCurrent.toString());
      if (parsed != null) {
        currentReviewDate = DateTime(parsed.year, parsed.month, parsed.day);
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDate = today.add(const Duration(days: 365));
    final initialCalendarDate =
        (currentReviewDate != null &&
            !currentReviewDate.isBefore(today) &&
            !currentReviewDate.isAfter(lastDate))
        ? currentReviewDate
        : today.add(const Duration(days: 7));

    DateTime? selectedDate;
    var isSaving = false;
    String? saveError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final currentLabel = currentReviewDate != null
              ? DateFormat('dd-MM-yyyy', 'en_US').format(currentReviewDate)
              : AppCopy.text('text.not_set_d7958fc6');
          return PopScope(
            canPop: !isSaving,
            child: AlertDialog(
              title: Text(
                AppCopy.text('text.update_next_review_date_c90de269'),
              ),
              contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              content: SizedBox(
                width: 340,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_outlined,
                              size: 16,
                              color: Color(0xFF4F46E5),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppCopy.label(
                                  'Current review date: {value1}',
                                  {'value1': currentLabel},
                                ),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      IgnorePointer(
                        ignoring: isSaving,
                        child: Opacity(
                          opacity: isSaving ? 0.55 : 1,
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: Theme.of(context).colorScheme
                                  .copyWith(primary: const Color(0xFF6366F1)),
                            ),
                            child: CalendarDatePicker(
                              initialDate: selectedDate ?? initialCalendarDate,
                              firstDate: today,
                              lastDate: lastDate,
                              onDateChanged: (date) {
                                setDialogState(() {
                                  selectedDate = date;
                                  saveError = null;
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          selectedDate != null
                              ? AppCopy.label('Selected date: {value1}', {
                                  'value1': DateFormat(
                                    'dd-MM-yyyy',
                                    'en_US',
                                  ).format(selectedDate!),
                                })
                              : AppCopy.label(
                                  'Choose a day on the calendar to save.',
                                ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: selectedDate != null
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selectedDate != null
                                ? const Color(0xFF4338CA)
                                : const Color(0xFF6B7280),
                          ),
                        ),
                      ),
                      if (saveError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              saveError!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
                  child: Text(AppCopy.text('text.cancel_35afca3b')),
                ),
                ElevatedButton(
                  onPressed: selectedDate == null || isSaving
                      ? null
                      : () async {
                          if (isSaving) return;
                          setDialogState(() {
                            isSaving = true;
                            saveError = null;
                          });
                          final dateStr = DateFormat(
                            'dd-MM-yyyy',
                            'en_US',
                          ).format(selectedDate!);
                          try {
                            await repository.updateNextReview(
                              opNumber,
                              dateStr,
                            );
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppCopy.text(
                                      'text.review_date_updated_successfully_1e37dfc5',
                                    ),
                                  ),
                                ),
                              );
                              queryClient.invalidateQueries(
                                DoctorQueryKeys.patients(),
                              );
                              onPatientUpdated();
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setDialogState(() {
                                isSaving = false;
                                saveError = AppCopy.text(
                                  'text.error_value1_caf169bf',
                                  arguments: {'value1': e.toString()},
                                );
                              });
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? Semantics(
                          liveRegion: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(AppCopy.text('text.updating_7b1c87a7')),
                            ],
                          ),
                        )
                      : Text(AppCopy.label('Save date')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showReassignDialog(BuildContext context) {
    final queryClient = QueryClientProvider.of(context);
    final navigator = Navigator.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ReassignDialog(
        opNumber: opNumber,
        repository: repository,
        onSuccess: () {
          Navigator.of(ctx).pop();
          queryClient.invalidateQueries(DoctorQueryKeys.patients());
          queryClient.invalidateQueries(DoctorQueryKeys.profile());
          final detailKey = DoctorQueryKeys.patientDetail(opNumber);
          final reportsKey = DoctorQueryKeys.patientReports(opNumber);
          unawaited(QueryCache.instance.remove(detailKey.toString()));
          unawaited(QueryCache.instance.remove(reportsKey.toString()));
          if (navigator.canPop()) {
            navigator.pop(true);
          }
        },
      ),
    );
  }
}

class _ReassignDialog extends StatefulWidget {
  final String opNumber;
  final DoctorRepository repository;
  final VoidCallback onSuccess;

  const _ReassignDialog({
    required this.opNumber,
    required this.repository,
    required this.onSuccess,
  });

  @override
  State<_ReassignDialog> createState() => _ReassignDialogState();
}

class _ReassignDialogState extends State<_ReassignDialog> {
  String? _selectedDoctorId;
  bool _isLoading = false;
  List<dynamic> _doctors = [];
  bool _loadingDoctors = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  Future<void> _loadDoctors() async {
    setState(() {
      _loadingDoctors = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        widget.repository.getDoctors(),
        AppDependencies.secureStorage
            .readUser()
            .timeout(const Duration(milliseconds: 500), onTimeout: () => null)
            .catchError((_) => null),
      ]);
      final rawDoctors = results[0] as List<dynamic>;
      final currentUser = results[1] as Map<String, dynamic>?;
      final currentLoginId = currentUser?['login_id']?.toString().trim();
      final currentUserId = currentUser?['_id']?.toString().trim();
      final currentProfileId = currentUser?['profile_id'] is Map
          ? (currentUser!['profile_id'] as Map)['_id']?.toString().trim()
          : currentUser?['profile_id']?.toString().trim();

      final filteredDoctors = rawDoctors.where((doc) {
        if (doc is! Map) return false;
        final loginId = doc['login_id']?.toString().trim();
        final id = doc['_id']?.toString().trim();
        final profileId = doc['profile_id'] is Map
            ? (doc['profile_id'] as Map)['_id']?.toString().trim()
            : doc['profile_id']?.toString().trim();
        if (currentLoginId != null &&
            currentLoginId.isNotEmpty &&
            loginId == currentLoginId) {
          return false;
        }
        if (currentUserId != null &&
            currentUserId.isNotEmpty &&
            id == currentUserId) {
          return false;
        }
        if (currentProfileId != null &&
            currentProfileId.isNotEmpty &&
            profileId == currentProfileId) {
          return false;
        }
        return true;
      }).toList();

      if (!mounted) return;
      setState(() {
        _doctors = filteredDoctors;
        _loadingDoctors = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loadingDoctors = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return PopScope(
      canPop: !_isLoading,
      child: AlertDialog(
        title: Text(AppCopy.text('text.reassign_patient_8d604fc4')),
        content: SizedBox(
          width: double.maxFinite,
          child: _loadingDoctors
              ? const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                )
              : _error != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppCopy.text(
                        'text.error_value1_caf169bf',
                        arguments: {'value1': (_error).toString()},
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _loadDoctors,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(AppCopy.label('Retry')),
                    ),
                  ],
                )
              : _doctors.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    AppCopy.label('No other doctors are available for reassignment.'),
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppCopy.text(
                        'text.select_a_doctor_to_reassign_this_patient_d5fef877',
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _doctors.length,
                        itemBuilder: (context, index) {
                          final doctor = _doctors[index] as Map;
                          final loginId = doctor['login_id']?.toString();
                          final profile = doctor['profile_id'] is Map
                              ? Map<String, dynamic>.from(
                                  doctor['profile_id'] as Map,
                                )
                              : null;
                          final name =
                              profile?['name']?.toString() ??
                              loginId ??
                              AppCopy.label('Unknown');
                          final doctorId = loginId ?? '';
                          final selected = _selectedDoctorId == doctorId;

                          return ListTile(
                            dense: true,
                            onTap: (doctorId.isEmpty || _isLoading)
                                ? null
                                : () => setState(
                                    () => _selectedDoctorId = doctorId,
                                  ),
                            leading: Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: selected
                                  ? const Color(0xFFF59E0B)
                                  : Colors.grey,
                            ),
                            title: Text(name),
                            subtitle: loginId != null
                                ? Text(
                                    AppCopy.text(
                                      'text.id_value1_33495a',
                                      arguments: {
                                        'value1': (loginId).toString(),
                                      },
                                    ),
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
            child: Text(AppCopy.text('text.cancel_35afca3b')),
          ),
          ElevatedButton(
            onPressed: _selectedDoctorId == null || _isLoading
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    setState(() => _isLoading = true);
                    try {
                      await widget.repository.reassignPatient(
                        widget.opNumber,
                        _selectedDoctorId!,
                      );
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            AppCopy.text(
                              'text.patient_reassigned_successfully_a95fba9c',
                            ),
                          ),
                        ),
                      );
                      widget.onSuccess();
                    } catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            AppCopy.text(
                              'text.error_value1_caf169bf',
                              arguments: {'value1': (e).toString()},
                            ),
                          ),
                        ),
                      );
                    } finally {
                      if (mounted) {
                        setState(() => _isLoading = false);
                      }
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: Colors.white,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(AppCopy.text('text.reassign_9376a1e1')),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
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

class _MedicalConfigCard extends StatelessWidget {
  final PatientDetailModel patient;

  const _MedicalConfigCard({required this.patient});

  String _formatDate(dynamic date) {
    if (date == null) return AppCopy.text('text.not_set_d7958fc6');
    try {
      final DateTime dt = date is DateTime
          ? date
          : DateTime.parse(date.toString());
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return date.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final config = patient.medicalConfig;
    final targetInr = config?['target_inr'] as Map<String, dynamic>?;

    return InfoCard(
      title: AppCopy.text('text.medical_configuration_ba44351e'),
      child: Column(
        children: [
          InfoRow(
            icon: Icons.medication,
            label: AppCopy.text('text.therapy_drug_5d5334d0'),
            value: config?['therapy_drug']?.toString() ?? AppCopy.label('Not specified'),
          ),
          InfoRow(
            icon: Icons.play_arrow,
            label: AppCopy.text('text.start_date_1a637601'),
            value: _formatDate(config?['therapy_start_date']),
          ),
          InfoRow(
            icon: Icons.analytics,
            label: AppCopy.text('text.target_inr_625b0bf'),
            value: targetInr != null
                ? '${targetInr['min'] ?? 2.0} - ${targetInr['max'] ?? 3.0}'
                : '2.0 - 3.0',
            valueColor: const Color(0xFF059669),
          ),
          InfoRow(
            icon: Icons.event,
            label: AppCopy.text('text.next_review_fbb4bd7c'),
            value: _formatDate(config?['next_review_date']),
            valueColor: const Color(0xFF6366F1),
          ),
          if (config?['instructions'] != null &&
              (config!['instructions'] as List).isNotEmpty) ...[
            const Divider(height: PortalLayout.sectionGap),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                AppCopy.text('text.instructions_48d33564'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
            PortalLayout.labelSpacer,
            ...((config['instructions'] as List).map(
              (instr) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                    Expanded(
                      child: Text(
                        instr.toString(),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF4B5563),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )),
          ],
        ],
      ),
    );
  }
}

class _DosageCard extends StatefulWidget {
  final String opNumber;
  final PatientDetailModel patient;
  final DoctorRepository repository;
  final VoidCallback onUpdated;

  const _DosageCard({
    required this.opNumber,
    required this.patient,
    required this.repository,
    required this.onUpdated,
  });

  @override
  State<_DosageCard> createState() => _DosageCardState();
}

class _DosageCardState extends State<_DosageCard> {
  bool _isEditing = false;

  Future<void> _saveDosage(Map<String, double> dosage) async {
    await widget.repository.updatePatientDosage(widget.opNumber, dosage);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppCopy.text('text.dosage_updated_successfully_9ac4e458'),
        ),
      ),
    );
    widget.onUpdated();
    setState(() => _isEditing = false);
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return InfoCard(
      title: AppCopy.text('text.weekly_dosage_ce5489d7'),
      actions: [
        if (!_isEditing)
          IconButton(
            icon: const Icon(Icons.edit, size: 20, color: Color(0xFF6366F1)),
            onPressed: () => setState(() => _isEditing = true),
            tooltip: AppCopy.text('text.edit_dosage_ba49486e'),
          ),
      ],
      child: _isEditing
          ? DosageEditor(
              initialDosage: widget.patient.weeklyDosage,
              readOnly: false,
              onSave: _saveDosage,
              onCancel: () => setState(() => _isEditing = false),
            )
          : DosageDisplay(dosage: widget.patient.weeklyDosage),
    );
  }
}

class _NextOfKinCard extends StatelessWidget {
  final PatientDetailModel patient;

  const _NextOfKinCard({required this.patient});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final kin = patient.nextOfKin;
    if (kin == null || (kin['name'] == null && kin['phone'] == null)) {
      return InfoCard(
        title: AppCopy.text('text.next_of_kin_3c1ef5f'),
        child: Text(
          AppCopy.text('text.no_next_of_kin_information_available_ad71489f'),
          style: TextStyle(
            color: Color(0xFF6B7280),
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    return InfoCard(
      title: AppCopy.text('text.next_of_kin_3c1ef5f'),
      child: Column(
        children: [
          if (kin['name'] != null)
            InfoRow(
              icon: Icons.person,
              label: AppCopy.text('text.name_fe07306'),
              value: kin['name'].toString(),
            ),
          if (kin['relation'] != null)
            InfoRow(
              icon: Icons.family_restroom,
              label: AppCopy.text('text.relation_b4b329c1'),
              value: kin['relation'].toString(),
            ),
          if (kin['phone'] != null)
            InfoRow(
              icon: Icons.phone,
              label: AppCopy.text('text.phone_4930944f'),
              value: kin['phone'].toString(),
            ),
        ],
      ),
    );
  }
}

class _MedicalHistoryCard extends StatelessWidget {
  final PatientDetailModel patient;

  const _MedicalHistoryCard({required this.patient});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final history = patient.medicalHistory;
    if (history == null || history.isEmpty) {
      return InfoCard(
        title: AppCopy.text('text.medical_history_880a54f4'),
        child: Text(
          AppCopy.text('text.no_medical_history_recorded_ba32ccf3'),
          style: TextStyle(
            color: Color(0xFF6B7280),
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    return InfoCard(
      title: AppCopy.text('text.medical_history_880a54f4'),
      child: Column(
        children: history.map((item) {
          final diagnosis = item['diagnosis'];
          final durationValue = item['duration_value'];
          final durationUnit = item['duration_unit'];

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.medical_information,
                    size: 20,
                    color: Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        diagnosis?.toString() ??
                            AppCopy.text('text.unknown_cc200e59'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      if (durationValue != null && durationUnit != null)
                        Text(
                          AppCopy.text(
                            'text.duration_value1_value2_2c32b336',
                            arguments: {
                              'value1': (durationValue).toString(),
                              'value2': (durationUnit).toString(),
                            },
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MonitoringLogsCard extends StatelessWidget {
  final PatientDetailModel patient;

  const _MonitoringLogsCard({required this.patient});

  static List<({String type, String label, String fallback})> get _entries =>
      <({String type, String label, String fallback})>[
        (
          type: 'SIDE_EFFECT',
          label: AppCopy.text('text.side_effects_f5502c5c'),
          fallback: AppCopy.label('None reported'),
        ),
        (
          type: 'ILLNESS',
          label: AppCopy.text('text.illness_e44308a7'),
          fallback: AppCopy.label('None reported'),
        ),
        (
          type: 'LIFESTYLE',
          label: AppCopy.text('text.lifestyle_ae65f0a0'),
          fallback: AppCopy.label('Stable'),
        ),
        (
          type: 'OTHER_MEDS',
          label: AppCopy.text('text.other_medications_41658fc9'),
          fallback: AppCopy.label('None reported'),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final logs = patient.healthLogs;
    final hasAny =
        logs != null &&
        logs.any((log) {
          if (log is! Map) return false;
          final description = log['description']?.toString().trim();
          return description != null && description.isNotEmpty;
        });

    return InfoCard(
      title: AppCopy.text('text.monitoring_logs_6584b3a6'),
      child: hasAny
          ? Column(
              children: _entries.map((entry) {
                final description = patient.healthLogDescription(
                  entry.type,
                  fallback: entry.fallback,
                );
                final dateRaw = patient.healthLogDate(entry.type);
                final dateLabel = _formatLogDate(dateRaw);
                final isReported = description != entry.fallback;

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isReported
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isReported
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isReported
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline,
                            size: 18,
                            color: isReported
                                ? const Color(0xFFD97706)
                                : const Color(0xFF9CA3AF),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isReported
                                    ? const Color(0xFF92400E)
                                    : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                          if (dateLabel != null)
                            Text(
                              dateLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isReported
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: isReported
                              ? const Color(0xFF1F2937)
                              : const Color(0xFF9CA3AF),
                          fontStyle: isReported
                              ? FontStyle.normal
                              : FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            )
          : Text(
              AppCopy.text(
                'text.no_monitoring_logs_reported_by_the_patient_yet_e7b66bf',
              ),
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontStyle: FontStyle.italic,
              ),
            ),
    );
  }

  String? _formatLogDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd-MM-yyyy').format(parsed.toLocal());
  }
}

class _InrReportsCard extends StatelessWidget {
  final String opNumber;
  final DoctorRepository repository;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _InrReportsCard({
    required this.opNumber,
    required this.repository,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: onToggle,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(PortalLayout.cardRadius),
            ),
            child: Padding(
              padding: PortalLayout.cardInsets,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(AppSpacing.xs),
                    ),
                    child: const Icon(
                      Icons.science,
                      size: 20,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                  PortalLayout.columnSpacer,
                  Expanded(
                    child: Text(
                      AppCopy.text('text.inr_reports_1bb989f7'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: const Color(0xFF6B7280),
                  ),
                ],
              ),
            ),
          ),
          // Content
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PortalLayout.cardPadding,
                0,
                PortalLayout.cardPadding,
                PortalLayout.cardPadding,
              ),
              child: UseQuery<List<dynamic>>(
                options: QueryOptions<List<dynamic>>(
                  queryKey: DoctorQueryKeys.patientReports(opNumber),
                  staleTime: Duration.zero,
                  refetchOnWindowFocus: true,
                  queryFn: () =>
                      repository.getPatientReports(opNumber, includeUrls: true),
                ),
                builder: (context, query) {
                  return InrReportsSection(
                    reports: query.data ?? [],
                    isLoading: query.isLoading && !query.hasData,
                    error: query.isError ? _formatApiError(query.error) : null,
                    onRefresh: () async {
                      // Single refresh path: drop Hive entry, then one forced
                      // network refetch (do not also invalidate — that double-fetches).
                      final key = DoctorQueryKeys.patientReports(opNumber);
                      await QueryCache.instance.remove(key.toString());
                      await query.refetch();
                    },
                    enableReportViewAction: true,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

String _formatApiError(Object? error) {
  if (error is ApiException) {
    return "${(error.title).toString()}: ${(error.message).toString()}";
  }
  return error?.toString() ??
      AppCopy.text('text.something_went_wrong_76fc465e');
}

/// Shared avatar circle that morphs cleanly between patient cards and detail header.
class PatientAvatarHero extends StatelessWidget {
  const PatientAvatarHero({
    super.key,
    required this.name,
    required this.opNumber,
    this.size = 44,
    this.heroEnabled = true,
  });

  final String name;
  final String? opNumber;
  final double size;
  final bool heroEnabled;

  @override
  Widget build(BuildContext context) {
    final op = opNumber?.trim();
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF6366F1),
          width: size >= 60 ? 2 : 1.5,
        ),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initial,
            style: TextStyle(
              fontSize: size * 0.39,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF6366F1),
            ),
          ),
        ),
      ),
    );
    if (!heroEnabled ||
        op == null ||
        op.isEmpty ||
        MediaQuery.disableAnimationsOf(context)) {
      return avatar;
    }
    return Hero(
      tag: ('patient-avatar', op),
      child: Material(type: MaterialType.transparency, child: avatar),
    );
  }
}

/// Shared patient name that morphs from roster card/row directly into the detail header.
class PatientIdentity extends StatelessWidget {
  const PatientIdentity({
    super.key,
    this.patient,
    this.name,
    this.opNumber,
    this.heroEnabled = true,
    this.style,
  });

  final PatientModel? patient;
  final String? name;
  final String? opNumber;
  final bool heroEnabled;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final displayName = name ?? patient?.name ?? '';
    final op = (opNumber ?? patient?.opNumber)?.trim();
    final effectiveStyle =
        style ??
        const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1F2937),
        );
    final label = Text(
      displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: effectiveStyle,
    );
    if (!heroEnabled ||
        op == null ||
        op.isEmpty ||
        MediaQuery.disableAnimationsOf(context)) {
      return label;
    }
    return Hero(
      tag: ('patient-identity', op),
      flightShuttleBuilder: (_, animation, _, fromHeroContext, toHeroContext) {
        return Material(
          type: MaterialType.transparency,
          child: Align(
            alignment: Alignment.centerLeft,
            child: DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: toHeroContext.widget,
            ),
          ),
        );
      },
      child: Material(type: MaterialType.transparency, child: label),
    );
  }
}
