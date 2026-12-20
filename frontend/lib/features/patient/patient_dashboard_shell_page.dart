import 'package:frontend/core/widgets/common/portal_tabs.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/notifications/notification_destination.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';
import 'package:frontend/features/patient/patient_health_reports_page.dart';
import 'package:frontend/features/patient/patient_page.dart';
import 'package:frontend/features/patient/patient_profile_page.dart';
import 'package:frontend/features/patient/patient_take_dosage_page.dart';
import 'package:frontend/features/patient/patient_update_inr_page.dart';
import 'package:frontend/services/realtime/doctor_update_realtime_service.dart';

/// Pure function that computes the next activated-tabs set after selecting a
/// tab at [selectedIndex]. Used by [_PatientDashboardShellPageState] and
/// tested directly in patient_dashboard_shell_page_test.dart.
Set<int> computeActivatedTabsAfterSelection({
  required Set<int> activated,
  required int selectedIndex,
  required int tabCount,
}) {
  final next = Set<int>.from(activated);
  next.add(selectedIndex.clamp(0, tabCount - 1));
  return next;
}

bool shouldShowUnreadUpdatesPopup({
  required int unreadCount,
  required int? previousUnreadCount,
  required bool popupScheduled,
}) {
  if (popupScheduled || unreadCount <= 0) return false;
  if (previousUnreadCount != null && unreadCount <= previousUnreadCount) {
    return false;
  }
  return true;
}

bool shouldShowSystemAnnouncementPopup({
  required String? notificationId,
  required String? notificationType,
  required bool popupScheduled,
  required Set<String> seenNotificationIds,
}) {
  if (popupScheduled) return false;
  if (notificationType != 'SYSTEM_ANNOUNCEMENT') return false;
  if (notificationId == null || notificationId.isEmpty) return false;
  return !seenNotificationIds.contains(notificationId);
}

class PatientDashboardShellPage extends StatefulWidget {
  final int initialTabIndex;
  final PatientNotificationDestination? initialDestination;
  final PatientRepository? repository;
  final DoctorUpdateRealtimeService? realtimeService;

  const PatientDashboardShellPage({
    super.key,
    this.initialTabIndex = 0,
    this.initialDestination,
    this.repository,
    this.realtimeService,
  });

  @override
  State<PatientDashboardShellPage> createState() =>
      _PatientDashboardShellPageState();
}

class _PatientDashboardShellPageState extends State<PatientDashboardShellPage>
    with WidgetsBindingObserver {
  static const int _tabCount = 5;

  late int _currentNavIndex;

  /// Tabs that have been opened at least once. Unvisited tabs stay unmounted
  /// so their UseQuery data loaders do not fire on shell open.
  final Set<int> _activatedTabs = <int>{};

  /// Keep built tab widgets so revisiting a tab preserves local UI state.
  final _tabs = PortalTabs(_tabCount);
  final List<Widget?> _tabCache = List<Widget?>.filled(_tabCount, null);
  Timer? _unreadRefreshTimer;
  bool _announcementPopupScheduled = false;
  final Set<String> _seenAnnouncementIds = <String>{};
  String? _homeFocusSection;
  int _homeFocusNonce = 0;
  String? _inrHighlightReportId;
  int _inrFocusNonce = 0;
  int _unreadDoctorUpdatesCount = 0;
  Map<String, dynamic>? _latestDoctorUpdate;
  late final PatientRepository _patientRepository =
      widget.repository ?? AppDependencies.patientRepository;
  late final DoctorUpdateRealtimeService _realtimeService =
      widget.realtimeService ?? DoctorUpdateRealtimeService();

  static const Duration _unreadFallbackInterval = Duration(minutes: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final dest = widget.initialDestination;
    _currentNavIndex = (dest?.tabIndex ?? widget.initialTabIndex).clamp(
      0,
      _tabCount - 1,
    );
    _homeFocusSection = dest?.focusSection;
    _inrHighlightReportId = dest?.highlightReportId;
    _activateTab(_currentNavIndex);
    _startUnreadRefreshTimer();
    unawaited(
      _realtimeService.start(
        onDoctorUpdate: _handleRealtimeDoctorUpdate,
        onNotification: _handleRealtimeNotification,
      ),
    );
  }

  void _startUnreadRefreshTimer() {
    _unreadRefreshTimer?.cancel();
    _unreadRefreshTimer = Timer.periodic(
      _unreadFallbackInterval,
      (_) => _refreshUnreadUpdates(),
    );
  }

  void _stopUnreadRefreshTimer() {
    _unreadRefreshTimer?.cancel();
    _unreadRefreshTimer = null;
  }

  @override
  void dispose() {
    _tabs.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _stopUnreadRefreshTimer();
    unawaited(_realtimeService.stop());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startUnreadRefreshTimer();
      _refreshUnreadUpdates();
      _refreshNotificationsUnread();
    } else {
      _stopUnreadRefreshTimer();
    }
  }

  @override
  void didUpdateWidget(covariant PatientDashboardShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = widget.initialTabIndex.clamp(0, _tabCount - 1);
    if (newIndex != _currentNavIndex) {
      setState(() {
        _currentNavIndex = newIndex;
        _activateTab(newIndex);
      });
    }
  }

  void _activateTab(int index) {
    final updated = computeActivatedTabsAfterSelection(
      activated: _activatedTabs,
      selectedIndex: index,
      tabCount: _tabCount,
    );
    _activatedTabs.clear();
    _activatedTabs.addAll(updated);
  }

  Widget _tabForIndex(int index) {
    if (!_activatedTabs.contains(index)) {
      // Placeholder keeps IndexedStack child count stable without mounting
      // heavy tab trees (and their network queries).
      return const SizedBox.expand();
    }
    // Home and Update INR accept live notification focus/banner updates while
    // keeping their State alive via stable keys.
    if (index == 0) {
      return KeyedSubtree(
        key: const ValueKey<String>('patient-shell-tab-0'),
        child: PatientPage(
          embedInShell: true,
          repository: _patientRepository,
          onTabChanged: _onNavChanged,
          focusSection: _homeFocusSection,
          focusNonce: _homeFocusNonce,
          unreadDoctorUpdatesCount: _unreadDoctorUpdatesCount,
          latestDoctorUpdate: _latestDoctorUpdate,
          onOpenDoctorUpdate: _latestDoctorUpdate != null
              ? () => unawaited(_openLatestDoctorUpdate(_latestDoctorUpdate!))
              : null,
          onDismissDoctorUpdate: _latestDoctorUpdate != null
              ? () => unawaited(_dismissLatestDoctorUpdate(_latestDoctorUpdate!))
              : null,
          onOpenAllUpdates: () => unawaited(_openNotificationsCenter()),
        ),
      );
    }
    if (index == 1) {
      return KeyedSubtree(
        key: const ValueKey<String>('patient-shell-tab-1'),
        child: PatientUpdateINRPage(
          embedInShell: true,
          repository: _patientRepository,
          onTabChanged: _onNavChanged,
          highlightReportId: _inrHighlightReportId,
          focusNonce: _inrFocusNonce,
        ),
      );
    }
    return _tabCache[index] ??= KeyedSubtree(
      key: ValueKey<String>('patient-shell-tab-$index'),
      child: _createTab(index),
    );
  }

  Widget _createTab(int index) {
    switch (index) {
      case 2:
        return PatientTakeDosagePage(
          embedInShell: true,
          repository: _patientRepository,
          onTabChanged: _onNavChanged,
        );
      case 3:
        return PatientHealthReportsPage(
          embedInShell: true,
          repository: _patientRepository,
          onTabChanged: _onNavChanged,
        );
      case 4:
        return PatientProfilePage(
          embedInShell: true,
          repository: _patientRepository,
          onTabChanged: _onNavChanged,
        );
      default:
        return const SizedBox.expand();
    }
  }

  Future<void> _openNotificationsCenter() async {
    final result = await Navigator.of(
      context,
    ).pushNamed(AppRoutes.patientNotifications);
    _refreshUnreadUpdates();
    _refreshNotificationsUnread();
    if (result is PatientNotificationDestination && mounted) {
      _applyPatientDestination(result);
    }
  }

  void _applyPatientDestination(PatientNotificationDestination destination) {
    final clamped = destination.tabIndex.clamp(0, _tabCount - 1);
    setState(() {
      _currentNavIndex = clamped;
      _activateTab(clamped);
      if (clamped == 0) {
        _homeFocusSection = destination.focusSection;
        _homeFocusNonce++;
      } else if (clamped == 1) {
        _inrHighlightReportId = destination.highlightReportId;
        _inrFocusNonce++;
      }
    });
  }

  Future<void> _openLatestDoctorUpdate(Map<String, dynamic> update) async {
    final normalized = <String, dynamic>{
      ...update,
      'type': 'DOCTOR_UPDATE',
      'changeType': update['change_type'] ?? update['changeType'],
    };
    final destination = resolveNotificationDestination(
      normalized,
      forDoctor: false,
    );
    await _dismissLatestDoctorUpdate(update);
    if (!mounted) return;
    if (destination is PatientNotificationDestination) {
      _applyPatientDestination(destination);
    } else {
      await _openNotificationsCenter();
    }
  }

  Future<void> _dismissLatestDoctorUpdate(Map<String, dynamic> update) async {
    final id = (update['_id'] ?? update['id'])?.toString().trim() ?? '';
    if (id.isNotEmpty) {
      try {
        await _patientRepository.markDoctorUpdateAsRead(id);
      } catch (_) {
        // Keep navigation responsive; refresh will reconcile read state.
      }
    }
    _refreshUnreadUpdates();
    _refreshNotificationsUnread();
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<Map<String, dynamic>>(
      options: QueryOptions<Map<String, dynamic>>(
        queryKey: PatientQueryKeys.doctorUpdatesUnread(),
        refetchOnWindowFocus: false,
        queryFn: _patientRepository.getDoctorUpdatesSummary,
      ),
      builder: (context, updatesQuery) {
        final summary = updatesQuery.data;
        final unreadDoctorUpdates =
            (summary?['unread_count'] as num?)?.toInt() ?? 0;
        final rawLatest = summary?['latest'];
        final latestMap = rawLatest is Map
            ? Map<String, dynamic>.from(rawLatest)
            : null;
        _unreadDoctorUpdatesCount = unreadDoctorUpdates;
        _latestDoctorUpdate = (latestMap != null && latestMap['is_read'] != true)
            ? latestMap
            : null;

        return UseQuery<int>(
          options: QueryOptions<int>(
            queryKey: PatientQueryKeys.notificationsUnread(),
            refetchOnWindowFocus: false,
            queryFn: _patientRepository.getNotificationsUnreadCount,
          ),
          builder: (context, notificationsQuery) {
            final unreadNotifications = notificationsQuery.data ?? 0;

            return PatientScaffold(
              pageTitle: _titleForIndex(_currentNavIndex),
              currentNavIndex: _currentNavIndex,
              onNavChanged: _onNavChanged,
              unreadDoctorUpdatesCount: unreadDoctorUpdates,
              notificationBadgeCount: unreadNotifications,
              onNotificationPressed: () => unawaited(_openNotificationsCenter()),
              bodyDecoration: _currentNavIndex == 4
                  ? const BoxDecoration(color: ProfilePalette.canvas)
                  : _portalBodyDecoration,
              // Instant tab switch — no crossfade/stack (avoids overlapping content).
              body: IndexedStack(
                index: _currentNavIndex,
                sizing: StackFit.expand,
                children: List<Widget>.generate(
                  _tabCount,
                  (i) => _tabs.wrap(i, _tabForIndex(i)),
                  growable: false,
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onNavChanged(int index) {
    final clamped = index.clamp(0, _tabCount - 1);
    if (clamped == _currentNavIndex && _activatedTabs.contains(clamped)) {
      _tabs.returnToTop(context, clamped);
      return;
    }
    setState(() {
      _currentNavIndex = clamped;
      if (clamped == 1) {
        _inrHighlightReportId = null;
        _inrFocusNonce++;
      }
      _activateTab(clamped);
    });
  }

  void _refreshUnreadUpdates() {
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    queryClient.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
  }

  void _refreshNotificationsUnread() {
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    queryClient.invalidateQueries(PatientQueryKeys.notificationsUnread());
    queryClient.invalidateQueries(PatientQueryKeys.notifications());
  }

  void _handleRealtimeDoctorUpdate() {
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    queryClient.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
    queryClient.invalidateQueries(PatientQueryKeys.profileFull());
    queryClient.invalidateQueries(PatientQueryKeys.homeData());
    queryClient.invalidateQueries(PatientQueryKeys.dosageCalendar(3));
    queryClient.invalidateQueries(PatientQueryKeys.missedDoses());
    queryClient.invalidateQueries(PatientQueryKeys.recordsFull());
    _refreshNotificationsUnread();
  }

  void _handleRealtimeNotification(Map<String, dynamic> notification) {
    if (!mounted) return;
    _refreshNotificationsUnread();

    final id = notification['id']?.toString();
    final type = notification['type']?.toString();

    if (!shouldShowSystemAnnouncementPopup(
      notificationId: id,
      notificationType: type,
      popupScheduled: _announcementPopupScheduled,
      seenNotificationIds: _seenAnnouncementIds,
    )) {
      return;
    }

    _announcementPopupScheduled = true;
    _seenAnnouncementIds.add(id!);

    final title = notification['title']?.toString().trim().isNotEmpty == true
        ? AppCopy.notification(notification,'title')
        : AppCopy.label('System announcement');
    final message =
        notification['message']?.toString().trim().isNotEmpty == true
        ? AppCopy.notification(notification,'message')
        : AppCopy.label('You have a new system notification.');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppCopy.text('text.ok_85e4b82f')),
            ),
          ],
        ),
      ).whenComplete(() {
        _announcementPopupScheduled = false;
      });
    });
  }

  String _titleForIndex(int index) {
    switch (index) {
      case 1:
        return AppCopy.text('text.update_inr_6061f393');
      case 2:
        return AppCopy.text('text.dosage_management_e665ec7f');
      case 3:
        return AppCopy.text('text.health_reports_28813ca0');
      case 4:
        return AppCopy.text('text.my_profile_bbf9687a');
      case 0:
      default:
        return AppCopy.text('text.dashboard_11f6d87b');
    }
  }

  /// Same surface for every tab so the switcher never fights a background cut.
  static const Decoration _portalBodyDecoration = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFC8B5E1), Color(0xFFF8C7D7)],
    ),
  );
}
