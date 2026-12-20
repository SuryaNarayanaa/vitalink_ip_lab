import 'package:intl/intl.dart';
import 'package:frontend/core/widgets/common/portal_tabs.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/features/doctor/widgets/patient_attention_summary.dart';
import 'dart:async';
import 'dart:collection';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/patient_model.dart';
import 'package:styled_widget/styled_widget.dart';
import 'package:frontend/features/doctor/add_patient_page.dart';
import 'package:frontend/features/doctor/doctor_profile_page.dart';
import 'package:frontend/features/doctor/doctor_reports_page.dart';
import 'package:frontend/features/doctor/view_patient_page.dart';
import 'package:frontend/features/notifications/notification_destination.dart';
import 'package:frontend/features/patient/patient_dashboard_shell_page.dart'
    show computeActivatedTabsAfterSelection;
import 'package:frontend/services/realtime/doctor_update_realtime_service.dart';

class DoctorDashboardPage extends StatefulWidget {
  const DoctorDashboardPage({
    super.key,
    this.repository,
    this.realtimeService,
    this.initialNavIndex = 0,
    this.initialSelectedPatientOp,
    this.initialSelectedPatientName,
    this.initialDestination,
  });
  final DoctorRepository? repository;
  final DoctorUpdateRealtimeService? realtimeService;
  final int initialNavIndex;
  final String? initialSelectedPatientOp;
  final String? initialSelectedPatientName;
  final DoctorNotificationDestination? initialDestination;

  @override
  State<DoctorDashboardPage> createState() => _DoctorDashboardPageState();
}

class _DoctorDashboardPageState extends State<DoctorDashboardPage>
    with WidgetsBindingObserver {
  static const int _tabCount = 4;

  int _currentNavIndex = 0;
  PatientModel? _selectedPatient;
  int _reportActivation = 0;
  bool _onlyAttention = true;
  bool _isTableView = false;
  bool _notificationPopupScheduled = false;

  /// Lazy-mount tabs (same pattern as patient) so heavy screens load on demand.
  final Set<int> _activatedTabs = <int>{0};
  final _tabs = PortalTabs(_tabCount);
  final List<Widget?> _tabCache = List<Widget?>.filled(_tabCount, null);
  final Set<String> _seenAnnouncementIds = <String>{};
  final Queue<Map<String, String>> _pendingPopups =
      Queue<Map<String, String>>();
  final TextEditingController _searchController = TextEditingController();
  late final DoctorRepository _doctorRepository =
      widget.repository ?? AppDependencies.doctorRepository;
  late final DoctorUpdateRealtimeService _realtimeService =
      widget.realtimeService ?? DoctorUpdateRealtimeService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final dest = widget.initialDestination;
    final initialOp = (dest?.patientOp ?? widget.initialSelectedPatientOp)
        ?.trim();
    final initialName =
        (dest?.patientName ?? widget.initialSelectedPatientName)?.trim();
    if (initialOp != null && initialOp.isNotEmpty) {
      _selectedPatient = PatientModel(
        id: initialOp,
        name: (initialName != null && initialName.isNotEmpty)
            ? initialName
            : initialOp,
        opNumber: initialOp,
      );
    }
    final targetIndex = (dest?.tabIndex ?? widget.initialNavIndex)
        .clamp(0, _tabCount - 1)
        .toInt();
    if (targetIndex != 2 || _selectedPatient != null) {
      _currentNavIndex = targetIndex;
      _activatedTabs.add(targetIndex);
    }
    if (dest != null && dest.openPatientDetail && initialOp != null && initialOp.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_openDirectPatientChart(initialOp));
      });
    }
    unawaited(
      _realtimeService.start(
        onDoctorUpdate: _refreshNotificationsUnread,
        onNotification: _handleRealtimeNotification,
      ),
    );
  }

  Future<void> _openDirectPatientChart(String opNumber) async {
    final client = QueryClientProvider.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ViewPatientPage(opNumber: opNumber, repository: _doctorRepository),
      ),
    );
    if (mounted) {
      client.invalidateQueries(DoctorQueryKeys.patients());
    }
  }

  void _applyDoctorDestination(DoctorNotificationDestination destination) {
    final op = destination.patientOp?.trim();
    if (destination.openPatientDetail && op != null && op.isNotEmpty) {
      unawaited(_openDirectPatientChart(op));
      return;
    }
    if (destination.tabIndex == 2 && op != null && op.isNotEmpty) {
      _openPatientReports(
        PatientModel(
          id: op,
          name: destination.patientName?.trim().isNotEmpty == true
              ? destination.patientName!.trim()
              : op,
          opNumber: op,
        ),
      );
      return;
    }
    _onNavChanged(destination.tabIndex);
  }

  @override
  void dispose() {
    _tabs.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_realtimeService.stop());
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_realtimeService.reconnect());
      _refreshClinicalData(patientOp: _selectedPatient?.opNumber);
    }
  }

  void _handleRealtimeNotification(Map<String, dynamic> notification) {
    if (!mounted) return;
    _refreshNotificationsUnread();

    final type = notification['type']?.toString();
    // Patient INR uploads arrive as REPORT_AVAILABLE without inferred urgency.
    // Bust patient list + that patient's report cache so Reports tab updates.
    if (type == 'REPORT_AVAILABLE' || type == 'CRITICAL_ALERT') {
      final data = notification['data'];
      final dataMap = data is Map<String, dynamic>
          ? data
          : data is Map
          ? Map<String, dynamic>.from(data)
          : const <String, dynamic>{};
      final patientOp =
          (dataMap['patient_login_id'] ??
                  dataMap['patient_op'] ??
                  dataMap['op_num'] ??
                  '')
              .toString()
              .trim();
      _refreshClinicalData(patientOp: patientOp.isEmpty ? null : patientOp);
    }

    if (type != 'SYSTEM_ANNOUNCEMENT' &&
        type != 'REPORT_AVAILABLE' &&
        type != 'CRITICAL_ALERT') {
      return;
    }

    final id = notification['id']?.toString();
    if (id == null || id.isEmpty) return;
    if (!_seenAnnouncementIds.add(id)) return;

    final title = notification['title']?.toString().trim().isNotEmpty == true
        ? AppCopy.notification(notification,'title')
        : type == 'CRITICAL_ALERT'
        ? AppCopy.label('Critical alert')
        : AppCopy.label('System announcement');
    final message =
        notification['message']?.toString().trim().isNotEmpty == true
        ? AppCopy.notification(notification,'message')
        : AppCopy.label('You have a new notification.');

    _pendingPopups.add({'title': title, 'message': message});
    _drainPopupQueue();
  }

  void _drainPopupQueue() {
    if (_notificationPopupScheduled || _pendingPopups.isEmpty || !mounted) {
      return;
    }
    _notificationPopupScheduled = true;
    final next = _pendingPopups.removeFirst();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _notificationPopupScheduled = false;
        return;
      }

      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(next['title'] ?? ''),
          content: Text(next['message'] ?? ''),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppCopy.text('text.ok_85e4b82f')),
            ),
          ],
        ),
      ).whenComplete(() {
        _notificationPopupScheduled = false;
        _drainPopupQueue();
      });
    });
  }

  List<PatientModel> _filteredPatients(List<PatientModel> patients) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return patients;
    return patients
        .where(
          (p) =>
              p.name.toLowerCase().contains(query) ||
              (p.opNumber ?? '').toLowerCase().contains(query) ||
              (p.condition ?? '').toLowerCase().contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<int>(
      options: QueryOptions<int>(
        queryKey: DoctorQueryKeys.notificationsUnread(),
        refetchOnWindowFocus: false,
        queryFn: () async {
          return _doctorRepository.getNotificationsUnreadCount();
        },
      ),
      builder: (context, notificationQuery) {
        final unreadNotifications = notificationQuery.data ?? 0;
        return DoctorScaffold(
          pageTitle: _titleForIndex(_currentNavIndex),
          currentNavIndex: _currentNavIndex,
          onNavChanged: _onNavChanged,
          reportsEnabled: _selectedPatient != null,
          notificationBadgeCount: unreadNotifications,
          onNotificationPressed: () async {
            final result = await Navigator.of(
              context,
            ).pushNamed(AppRoutes.doctorNotifications);
            _refreshNotificationsUnread();
            if (result is DoctorNotificationDestination && mounted) {
              _applyDoctorDestination(result);
            }
          },
          bodyDecoration: _currentNavIndex == 3
              ? const BoxDecoration(color: ProfilePalette.canvas)
              : const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFC8B5E1), Color(0xFFF8C7D7)],
                  ),
                ),
          body: SafeArea(
            top: false,
            // Instant tab switch — no crossfade/stack (avoids overlapping content).
            child: IndexedStack(
              index: _currentNavIndex,
              sizing: StackFit.expand,
              children: List<Widget>.generate(
                _tabCount,
                (i) => _tabs.wrap(i, _tabForIndex(i)),
                growable: false,
              ),
            ),
          ),
        );
      },
    );
  }

  void _onNavChanged(int index) {
    if (index == 2 && _selectedPatient == null) return;
    if (index == 2 && _currentNavIndex != 2) {
      _tabCache[2] = null;
      _reportActivation++;
    }
    final clamped = index.clamp(0, _tabCount - 1).toInt();
    if (clamped == _currentNavIndex && _activatedTabs.contains(clamped)) {
      _tabs.returnToTop(context, clamped);
      // Re-tapping Reports should still refresh clinical caches.
      if (clamped == 2) {
        _refreshClinicalData(patientOp: _selectedPatient?.opNumber);
      }
      return;
    }
    setState(() {
      _currentNavIndex = clamped;
      final updated = computeActivatedTabsAfterSelection(
        activated: _activatedTabs,
        selectedIndex: clamped,
        tabCount: _tabCount,
      );
      _activatedTabs
        ..clear()
        ..addAll(updated);
    });
    // Entering Patients or Reports: drop stale list/report caches.
    if (clamped == 0 || clamped == 2) {
      _refreshClinicalData(
        patientOp: clamped == 2 ? _selectedPatient?.opNumber : null,
      );
    }
  }

  void _openPatientReports(PatientModel patient) {
    final op = patient.opNumber?.trim();
    if (op == null || op.isEmpty) return;
    setState(() {
      _selectedPatient = patient;
      _tabCache[2] = null;
      _reportActivation++;
      _currentNavIndex = 2;
      final updated = computeActivatedTabsAfterSelection(
        activated: _activatedTabs,
        selectedIndex: 2,
        tabCount: _tabCount,
      );
      _activatedTabs
        ..clear()
        ..addAll(updated);
    });
    _refreshClinicalData(patientOp: op);
  }

  Widget _tabForIndex(int index) {
    if (!_activatedTabs.contains(index)) {
      return const SizedBox.expand();
    }
    // Patients tab binds to parent toggle/search state — rebuild, don't cache.
    if (index == 0) {
      return KeyedSubtree(
        key: const ValueKey<String>('doctor-shell-tab-0'),
        child: _PatientsView(
          repository: _doctorRepository,
          selectedPatientId: _selectedPatient?.id,
          selectedPatientOp: _selectedPatient?.opNumber,
          isTableView: _isTableView,
          onToggleView: (value) => setState(() => _isTableView = value),
          onPatientSelected: (patient) => setState(() {
            _selectedPatient = patient;
            _tabCache[2] = null;
          }),
          onReviewReports: _openPatientReports,
          searchController: _searchController,
          filterPatients: _filteredPatients,
          onlyAttention: _onlyAttention,
          onAttentionChanged: (only) => setState(() {
            _onlyAttention = only;
          }),
        ),
      );
    }
    return _tabCache[index] ??= KeyedSubtree(
      key: ValueKey<String>('doctor-shell-tab-$index'),
      child: _createTab(index),
    );
  }

  Widget _createTab(int index) {
    switch (index) {
      case 1:
        return AddPatientForm(
          repository: _doctorRepository,
          onSuccess: () => _onNavChanged(0),
        );
      case 2:
        return DoctorReportsPage(
          key: ValueKey('${_selectedPatient?.id}:$_reportActivation'),
          repository: _doctorRepository,
          initialPatientOp: _selectedPatient?.opNumber,
          initialPatientName: _selectedPatient?.name,
        );
      case 3:
        return DoctorProfilePage(repository: _doctorRepository);
      case 0:
      default:
        return const SizedBox.expand();
    }
  }

  void _refreshNotificationsUnread() {
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    queryClient.invalidateQueries(DoctorQueryKeys.notificationsUnread());
    queryClient.invalidateQueries(DoctorQueryKeys.notifications());
  }

  /// Invalidate patient roster and optional per-patient report/detail caches.
  /// Also purges Hive entries so reopen does not restore a stale empty list.
  void _refreshClinicalData({String? patientOp}) {
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    queryClient.invalidateQueries(DoctorQueryKeys.patients());
    queryClient.invalidateQueries(DoctorQueryKeys.notificationsUnread());
    queryClient.invalidateQueries(DoctorQueryKeys.notifications());
    unawaited(
      QueryCache.instance.remove(DoctorQueryKeys.patients().toString()),
    );
    final op = patientOp?.trim();
    if (op != null && op.isNotEmpty) {
      final reportsKey = DoctorQueryKeys.patientReports(op);
      final detailKey = DoctorQueryKeys.patientDetail(op);
      queryClient.invalidateQueries(reportsKey);
      queryClient.invalidateQueries(detailKey);
      unawaited(QueryCache.instance.remove(reportsKey.toString()));
      unawaited(QueryCache.instance.remove(detailKey.toString()));
    }
  }

  String _titleForIndex(int index) {
    switch (index) {
      case 1:
        return AppCopy.text('text.add_patient_243c1f9d');
      case 2:
        return AppCopy.text('text.reports_769d4ae8');
      case 3:
        return AppCopy.text('text.profile_cd17328e');
      case 0:
      default:
        return AppCopy.text('text.patient_overview_55ab78f9');
    }
  }
}

class _PatientsView extends StatelessWidget {
  const _PatientsView({
    required this.repository,
    required this.selectedPatientId,
    required this.selectedPatientOp,
    required this.isTableView,
    required this.onToggleView,
    required this.onPatientSelected,
    required this.onReviewReports,
    required this.searchController,
    required this.filterPatients,
    required this.onlyAttention,
    required this.onAttentionChanged,
  });

  final bool onlyAttention;
  final ValueChanged<bool> onAttentionChanged;
  final DoctorRepository repository;
  final String? selectedPatientId;
  final String? selectedPatientOp;
  final bool isTableView;
  final ValueChanged<bool> onToggleView;
  final ValueChanged<PatientModel?> onPatientSelected;
  final ValueChanged<PatientModel> onReviewReports;
  final TextEditingController searchController;
  final List<PatientModel> Function(List<PatientModel>) filterPatients;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<List<PatientModel>>(
      options: QueryOptions<List<PatientModel>>(
        queryKey: DoctorQueryKeys.patients(),
        staleTime: Duration.zero,
        refetchOnWindowFocus: true,
        queryFn: repository.getPatients,
      ),
      builder: (context, query) {
        final patients = query.data ?? <PatientModel>[];
        if (query.hasData &&
            !query.isLoading &&
            !query.isError &&
            selectedPatientId != null &&
            !patients.any(
              (p) =>
                  (p.id == selectedPatientId ||
                      (selectedPatientOp != null &&
                          p.opNumber == selectedPatientOp)) &&
                  p.opNumber?.trim().isNotEmpty == true,
            )) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) onPatientSelected(null);
          });
        }
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: searchController,
          builder: (context, _, _) {
            final isSearching = searchController.text.trim().isNotEmpty;
            // Search spans all assigned patients regardless of the attention filter;
            // clearing search restores the doctor's previous attention view.
            final filtered = isSearching
                ? filterPatients(patients)
                : patients
                    .where(
                      (p) => !onlyAttention || p.attentionReasons.isNotEmpty,
                    )
                    .toList();

            final padding = PortalLayout.doctorShellPadding;
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: padding.copyWith(bottom: 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final selection = _ToggleGroup(
                          children: [
                            _TogglePill(
                              label: AppCopy.text(
                                'text.needs_attention_value1_143944af',
                                arguments: {
                                  'value1':
                                      (patients
                                              .where(
                                                (p) => p
                                                    .attentionReasons
                                                    .isNotEmpty,
                                              )
                                              .length)
                                          .toString(),
                                },
                              ),
                              isActive: !isSearching && onlyAttention,
                              onTap: () {
                                if (isSearching) searchController.clear();
                                onAttentionChanged(true);
                              },
                            ),
                            _TogglePill(
                              label: AppCopy.text(
                                'text.all_patients_value1_9b60fd61',
                                arguments: {
                                  'value1': (patients.length).toString(),
                                },
                              ),
                              isActive: isSearching || !onlyAttention,
                              onTap: () => onAttentionChanged(false),
                            ),
                          ],
                        );
                        final refresh = IconButton(
                          tooltip: AppCopy.text(
                            'text.refresh_patient_overview_4d662000',
                          ),
                          onPressed: () => query.refetch(),
                          icon: const Icon(Icons.refresh),
                        );
                        final views = _ToggleGroup(
                          children: [
                            _TogglePill(
                              label: AppCopy.text('text.cards_2a273ae4'),
                              isActive: !isTableView,
                              onTap: () => onToggleView(false),
                            ),
                            _TogglePill(
                              label: AppCopy.text('text.table_d70ceb7f'),
                              isActive: isTableView,
                              onTap: () => onToggleView(true),
                            ),
                          ],
                        );
                        if (constraints.maxWidth >= 900) {
                          return Row(
                            children: [
                              Flexible(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: selection,
                                ),
                              ),
                              const SizedBox(width: 12),
                              views,
                              const SizedBox(width: 8),
                              refresh,
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: selection,
                            ),
                            const SizedBox(height: 12),
                            Row(children: [views, const Spacer(), refresh]),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _MorphingSearchHeaderDelegate(
                    controller: searchController,
                    filteredCount: filtered.length,
                    totalCount: patients.length,
                    onlyAttention: onlyAttention,
                    isSearching: isSearching,
                    onToggleAttention: () => onAttentionChanged(!onlyAttention),
                    horizontalPadding: padding.left,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: padding.copyWith(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isSearching && onlyAttention)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.manage_search_rounded,
                                  size: 16,
                                  color: Color(0xFF4F46E5),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    AppCopy.label(
                                      'Searching all assigned patients',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF4338CA),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (query.isLoading && !query.hasData)
                          const ListSkeleton(itemCount: 4, shrinkWrap: true),
                        if (query.isError)
                          ApiErrorState(
                            error: query.error,
                            onRetry: () => query.refetch(),
                            compact: true,
                          ),
                        if (query.isError && query.hasData)
                          Text(
                            AppCopy.text(
                              'text.showing_the_last_loaded_patient_data_refresh_fai_46adcc1e',
                            ),
                          ),
                        if (query.hasData ||
                            (!query.isLoading && !query.isError))
                          if (isTableView)
                            DoctorPatientTable(
                              filtered,
                              selectedPatientId: selectedPatientId,
                              onPatientSelected: onPatientSelected,
                              onReviewReports: onReviewReports,
                              isSearching: isSearching,
                              key: const ValueKey('patients-table-view'),
                            )
                          else
                            DoctorPatientCards(
                              filtered,
                              selectedPatientId: selectedPatientId,
                              onPatientSelected: onPatientSelected,
                              onReviewReports: onReviewReports,
                              isSearching: isSearching,
                              key: const ValueKey('patients-card-view'),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _MorphingSearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _MorphingSearchHeaderDelegate({
    required this.controller,
    required this.filteredCount,
    required this.totalCount,
    required this.onlyAttention,
    required this.isSearching,
    required this.onToggleAttention,
    required this.horizontalPadding,
  });

  final TextEditingController controller;
  final int filteredCount;
  final int totalCount;
  final bool onlyAttention;
  final bool isSearching;
  final VoidCallback onToggleAttention;
  final double horizontalPadding;

  @override
  double get maxExtent => 72;

  @override
  double get minExtent => 60;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final pinned = overlapsContent || t > 0.08;
    final surfaceT = pinned
        ? (t < 0.25 ? 0.25 + t * 3.0 : 1.0).clamp(0.0, 1.0)
        : t;
    final reduce = AppMotion.reduce(context);
    final vPad = lerpDouble(10, 6, t)!;
    // Show compact attention filter only once the top filter bar has scrolled away.
    final showPinnedFilter = surfaceT > 0.35 && !isSearching;

    return SizedBox.expand(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94 * surfaceT),
          border: Border(
            bottom: BorderSide(
              color: const Color(0xFFE5E7EB).withValues(alpha: surfaceT),
            ),
          ),
          boxShadow: [
            if (surfaceT > 0.02)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07 * surfaceT),
                blurRadius: 12 * surfaceT,
                offset: Offset(0, 4 * surfaceT),
              ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          vPad,
          horizontalPadding,
          vPad,
        ),
        alignment: Alignment.center,
        child: Row(
          children: [
            Expanded(
              child: _SearchBar(
                controller: controller,
                count: totalCount,
                condenseT: surfaceT,
              ),
            ),
            if (showPinnedFilter) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: onlyAttention
                    ? AppCopy.label('Showing needs attention. Show all patients')
                    : AppCopy.label('Showing all patients. Show needs attention'),
                child: Semantics(
                  button: true,
                  toggled: onlyAttention,
                  label: onlyAttention
                      ? AppCopy.label(
                          'Attention filter active ({value1})',
                          {'value1': (filteredCount).toString()},
                        )
                      : AppCopy.label(
                          'Showing all patients ({value1})',
                          {'value1': (totalCount).toString()},
                        ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        if (!reduce) HapticFeedback.selectionClick();
                        onToggleAttention();
                      },
                      child: AnimatedContainer(
                        duration: reduce ? Duration.zero : AppMotion.state,
                        curve: AppMotion.easeOutExpo,
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: onlyAttention
                              ? const Color(0xFF5940AB)
                              : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: onlyAttention
                                ? const Color(0xFF5940AB)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              onlyAttention
                                  ? Icons.filter_alt_rounded
                                  : Icons.filter_alt_outlined,
                              size: 18,
                              color: onlyAttention
                                  ? Colors.white
                                  : const Color(0xFF4B5563),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              onlyAttention
                                  ? '$filteredCount'
                                  : AppCopy.label('All'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: onlyAttention
                                    ? Colors.white
                                    : const Color(0xFF374151),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MorphingSearchHeaderDelegate old) =>
      old.controller != controller ||
      old.filteredCount != filteredCount ||
      old.totalCount != totalCount ||
      old.onlyAttention != onlyAttention ||
      old.isSearching != isSearching ||
      old.horizontalPadding != horizontalPadding;
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.count,
    this.condenseT = 0,
  });
  final TextEditingController controller;
  final int count;
  final double condenseT;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final fillColor = Color.lerp(
      Colors.white,
      const Color(0xFFF3F4F6),
      condenseT,
    )!;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PortalLayout.pillRadius),
        boxShadow: [
          if (condenseT < 0.95)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06 * (1 - condenseT)),
              blurRadius: 8 * (1 - condenseT),
              offset: Offset(0, 4 * (1 - condenseT)),
            ),
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 14, right: 8),
            child: Icon(Icons.search, size: 20, color: Color(0xFF6B7280)),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  tooltip: AppCopy.label('Clear search'),
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: Color(0xFF6B7280),
                  ),
                  onPressed: controller.clear,
                )
              : null,
          hintText: MediaQuery.sizeOf(context).width < 540
              ? AppCopy.label('Name or OP number')
              : AppCopy.text(
                  'text.search_value1_patients_by_name_or_op_number_89e85dcc',
                  arguments: {'value1': (count).toString()},
                ),
          filled: true,
          fillColor: fillColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: PortalLayout.cardPadding,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(PortalLayout.pillRadius),
            borderSide: BorderSide(
              color: const Color(0xFFE5E7EB).withValues(alpha: condenseT),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(PortalLayout.pillRadius),
            borderSide: BorderSide(
              color: const Color(0xFFE5E7EB).withValues(alpha: condenseT),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(PortalLayout.pillRadius),
            borderSide: const BorderSide(color: Color(0xFF5940AB), width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _ToggleGroup extends StatelessWidget {
  final List<Widget> children;
  const _ToggleGroup({required this.children});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: children),
  );
}

class DoctorPatientTable extends StatelessWidget {
  const DoctorPatientTable(
    this.patients, {
    super.key,
    this.selectedPatientId,
    this.onPatientSelected,
    this.onReviewReports,
    this.isSearching = false,
  });
  final List<PatientModel> patients;
  final String? selectedPatientId;
  final ValueChanged<PatientModel?>? onPatientSelected;
  final ValueChanged<PatientModel>? onReviewReports;
  final bool isSearching;

  Future<void> _openPatient(BuildContext context, int index) async {
    await _openPatientDetails(context, patients, index);
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    if (patients.isEmpty) return _EmptyState(isSearching: isSearching);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: (constraints.maxWidth - 8).clamp(0, double.infinity),
          ),
          child:
              DataTable(
                showCheckboxColumn: false,
                horizontalMargin: 12,
                columnSpacing: 20,
                dataRowMinHeight: 64,
                dataRowMaxHeight: double.infinity,
                columns: [
                  DataColumn(label: Text(AppCopy.text('text.name_fe07306'))),
                  DataColumn(label: Text(AppCopy.text('text.op_bb558927'))),
                  DataColumn(label: Text(AppCopy.text('text.action_a77a91f'))),
                  DataColumn(
                    label: Text(AppCopy.text('text.attention_8c14359')),
                  ),
                ],
                rows: patients.asMap().entries.map((entry) {
                  final patient = entry.value;
                  final canOpen = patient.opNumber?.trim().isNotEmpty == true;
                  final showReviewAction =
                      canOpen &&
                      patient.hasPendingReports &&
                      onReviewReports != null;
                  return DataRow(
                    selected: canOpen && selectedPatientId == patient.id,
                    onSelectChanged: canOpen && onPatientSelected != null
                        ? (_) => onPatientSelected!(patient)
                        : null,
                    cells: [
                      DataCell(
                        SizedBox(
                          width: constraints.maxWidth >= 900 ? 220 : 110,
                          child: PatientIdentity(patient: patient),
                        ),
                      ),
                      DataCell(Text(patient.opNumber ?? '-')),
                      DataCell(
                        canOpen
                            ? Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (showReviewAction)
                                    FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFFEEF2FF),
                                        foregroundColor: const Color(0xFF4338CA),
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                      ),
                                      onPressed: () => onReviewReports!(patient),
                                      child: Text(
                                        AppCopy.label('Review report'),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  TextButton(
                                    onPressed: () =>
                                        _openPatient(context, entry.key),
                                    child: Text(
                                      AppCopy.text('text.view_5e4baa18'),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                AppCopy.text('text.doctor_table_missing_op'),
                              ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 290,
                          child: PatientAttentionSummary(
                            patient: patient,
                            stacked: true,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ).decorated(
                color: Colors.white,
                borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
              ),
        ).padding(all: AppSpacing.xxs),
      ),
    );
  }
}

Future<void> _openPatientDetails(
  BuildContext context,
  List<PatientModel> patients,
  int index,
) async {
  final patient = patients[index];
  final op = patient.opNumber;
  if (op == null || op.trim().isEmpty) return;
  final client = QueryClientProvider.of(context);
  final reduce = AppMotion.reduce(context);
  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: reduce ? Duration.zero : AppMotion.layout,
      reverseTransitionDuration: reduce
          ? Duration.zero
          : AppMotion.exitOf(AppMotion.layout),
      pageBuilder: (_, _, _) => ViewPatientPage(
        opNumber: op,
        allPatients: patients,
        initialIndex: index,
      ),
      transitionsBuilder: (context, animation, _, child) {
        if (reduce) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.easeOutQuart,
          reverseCurve: AppMotion.easeInSoft,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.025),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
  client.invalidateQueries(DoctorQueryKeys.patients());
}

class DoctorPatientCards extends StatelessWidget {
  const DoctorPatientCards(
    this.patients, {
    super.key,
    this.selectedPatientId,
    this.onPatientSelected,
    this.onReviewReports,
    this.isSearching = false,
  });
  final List<PatientModel> patients;
  final String? selectedPatientId;
  final ValueChanged<PatientModel?>? onPatientSelected;
  final ValueChanged<PatientModel>? onReviewReports;
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    if (patients.isEmpty) return _EmptyState(isSearching: isSearching);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 360).floor().clamp(1, 4);
        final rowCount = (patients.length + columns - 1) ~/ columns;
        return ListView.builder(
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rowCount,
          itemBuilder: (context, rowIndex) {
            final start = rowIndex * columns;
            return Padding(
              padding: EdgeInsets.only(
                bottom: rowIndex == rowCount - 1 ? 0 : 16,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: 16),
                    Expanded(
                      child: start + col < patients.length
                          ? _buildCard(context, start + col)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, int index) {
    final patient = patients[index];
    final canOpen = patient.opNumber?.trim().isNotEmpty == true;
    final selected = canOpen && patient.id == selectedPatientId;
    final showReviewAction =
        canOpen && patient.hasPendingReports && onReviewReports != null;
    final metrics = _buildClinicalMetrics(patient);

    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? const Color(0xFFEDE7F6) : Colors.white,
        borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canOpen && onPatientSelected != null
              ? () => onPatientSelected!(patient)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PatientAvatarHero(
                      name: patient.name,
                      opNumber: patient.opNumber,
                      size: 42,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PatientIdentity(patient: patient),
                          const SizedBox(height: 2),
                          Text(
                            AppCopy.text(
                              'text.op_value1_3a304631',
                              arguments: {'value1': patient.opNumber ?? '-'},
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (metrics.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 6, children: metrics),
                ],
                const SizedBox(height: 12),
                PatientAttentionSummary(patient: patient),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: canOpen
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  _openPatientDetails(context, patients, index),
                              child: Text(
                                AppCopy.text('text.view_details_e2c15a0e'),
                              ),
                            ),
                            if (showReviewAction)
                              FilledButton.icon(
                                key: ValueKey('review-report-${patient.opNumber}'),
                                onPressed: () => onReviewReports!(patient),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF5940AB),
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.rate_review_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  patient.pendingReportsCount > 1
                                      ? AppCopy.label(
                                          'Review reports ({value1})',
                                          {
                                            'value1': patient
                                                .pendingReportsCount
                                                .toString(),
                                          },
                                        )
                                      : AppCopy.label('Review report'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Text(AppCopy.text('text.doctor_table_missing_op')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildClinicalMetrics(PatientModel patient) {
    final pills = <Widget>[];
    final inr = patient.latestInrValue;
    if (inr != null) {
      final targetMin = patient.targetMin;
      final targetMax = patient.targetMax;
      final targetText = (targetMin != null && targetMax != null)
          ? ' · ${targetMin.toStringAsFixed(1)}–${targetMax.toStringAsFixed(1)}'
          : '';
      final outside = patient.outsideTarget == true;
      pills.add(
        _MetricPill(
          icon: Icons.water_drop_outlined,
          label: 'INR ${inr.toStringAsFixed(1)}$targetText',
          background: outside
              ? const Color(0xFFFEF3C7)
              : const Color(0xFFECFDF5),
          foreground: outside
              ? const Color(0xFF92400E)
              : const Color(0xFF065F46),
        ),
      );
    }
    if (patient.pendingReportsCount > 0) {
      final waiting = _formatWaitingAge(patient.waitingSince);
      final countText = patient.pendingReportsCount == 1
          ? AppCopy.label('1 pending')
          : AppCopy.label('{value1} pending', {
              'value1': patient.pendingReportsCount.toString(),
            });
      pills.add(
        _MetricPill(
          icon: Icons.schedule_rounded,
          label: waiting != null ? '$countText · $waiting' : countText,
          background: const Color(0xFFEEF2FF),
          foreground: const Color(0xFF4338CA),
        ),
      );
    }
    final review = _formatShortIsoDate(patient.nextReviewDate);
    if (review != null) {
      final overdue = patient.attentionReasons.contains('review_overdue');
      pills.add(
        _MetricPill(
          icon: Icons.event_outlined,
          label: AppCopy.label('Review {value1}', {'value1': review}),
          background: overdue
              ? const Color(0xFFFEF2F2)
              : const Color(0xFFF3F4F6),
          foreground: overdue
              ? const Color(0xFFB91C1C)
              : const Color(0xFF374151),
        ),
      );
    }
    if (patient.recordingGaps > 0) {
      pills.add(
        _MetricPill(
          icon: Icons.medication_outlined,
          label: AppCopy.label('{value1} not recorded', {
            'value1': patient.recordingGaps.toString(),
          }),
          background: const Color(0xFFF8FAFC),
          foreground: const Color(0xFF475569),
        ),
      );
    }
    return pills;
  }

  static String? _formatWaitingAge(DateTime? since) {
    if (since == null) return null;
    final diff = DateTime.now().difference(since);
    if (diff.isNegative) return null;
    if (diff.inDays >= 1) return '${diff.inDays}d';
    if (diff.inHours >= 1) return '${diff.inHours}h';
    final mins = diff.inMinutes;
    return mins <= 1 ? '1m' : '${mins}m';
  }

  static String? _formatShortIsoDate(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd MMM').format(parsed);
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: foreground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.isSearching = false});
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return Column(
          children: [
            const Icon(Icons.search_off, size: 36, color: Colors.black54),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isSearching
                  ? AppCopy.label('No patients match your search.')
                  : AppCopy.text(
                      'text.no_patients_match_this_view_try_all_patients_or__71870c3',
                    ),
            ),
          ],
        )
        .center()
        .padding(vertical: PortalLayout.pageBottomStandalone)
        .decorated(
          color: Colors.white,
          borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        );
  }
}

class _TogglePill extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _TogglePill({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: isActive,
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        foregroundColor: isActive ? Colors.white : const Color(0xFF6B7280),
        backgroundColor: isActive
            ? const Color(0xFF5940AB)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PortalLayout.controlRadius),
        ),
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    ),
  );
}
