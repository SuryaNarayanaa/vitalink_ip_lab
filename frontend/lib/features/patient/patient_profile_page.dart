import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';

class PatientProfilePage extends StatefulWidget {
  final bool embedInShell;
  final ValueChanged<int>? onTabChanged;
  final PatientRepository? repository;

  const PatientProfilePage({
    super.key,
    this.embedInShell = false,
    this.onTabChanged,
    this.repository,
  });

  @override
  State<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends State<PatientProfilePage> {
  final int _currentNavIndex = 4;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return UseQuery<Map<String, dynamic>>(
      options: QueryOptions<Map<String, dynamic>>(
        queryKey: PatientQueryKeys.profileFull(),
        refetchOnWindowFocus: false,
        queryFn: () async {
          // Profile UI only needs profile + recent doctor updates.
          final repo = widget.repository ?? AppDependencies.patientRepository;
          final results = await Future.wait([
            repo.getProfile(),
            repo.getDoctorUpdates(limit: 5),
          ]);
          return {
            'profile': results[0] as Map<String, dynamic>,
            'doctorUpdates': results[1] as List<Map<String, dynamic>>,
          };
        },
      ),
      builder: (context, query) {
        final Widget body;
        if (query.isError) {
          body = KeyedSubtree(
            key: const ValueKey('patient-profile-error'),
            child: ApiErrorState(
              error: query.error,
              onRetry: () => query.refetch(),
            ),
          );
        } else if (query.isLoading || !query.hasData) {
          body = const KeyedSubtree(
            key: ValueKey('patient-profile-loading'),
            child: PageSkeleton(cardCount: 3),
          );
        } else {
          final data = query.data!;
          final profile = data['profile'] as Map<String, dynamic>;
          final doctorUpdates =
              (data['doctorUpdates'] as List?)?.cast<Map<String, dynamic>>() ??
              [];
          final unreadCount =
              (profile['doctorUpdatesUnreadCount'] as num?)?.toInt() ?? 0;

          body = KeyedSubtree(
            key: const ValueKey('patient-profile-ready'),
            child: RefreshIndicator(
              color: ProfilePalette.emerald,
              onRefresh: () async => query.refetch(),
              child: SingleChildScrollView(
                padding: PortalLayout.pagePadding(
                  embedInShell: widget.embedInShell,
                  top: PortalLayout.pageTop,
                ),
                physics: const AlwaysScrollableScrollPhysics(),
                child: PatientProfileContent(
                  profile: profile,
                  onProfileUpdated: () {
                    final queryClient = QueryClientProvider.of(context);
                    queryClient.invalidateQueries(PatientQueryKeys.homeData());
                    query.refetch();
                  },
                  doctorUpdatesSection: _DoctorUpdatesSection(
                    updates: doctorUpdates,
                    unreadCount: unreadCount,
                    onMarkRead: (eventId) =>
                        _markDoctorUpdateRead(eventId, query),
                    onMarkAllRead: () => _markAllDoctorUpdatesRead(query),
                    onViewAll: () => _openNotificationCenter(query),
                  ),
                ),
              ),
            ),
          );
        }

        return _buildPageContainer(
          bodyDecoration: const BoxDecoration(color: ProfilePalette.canvas),
          body: body,
        );
      },
    );
  }

  Widget _buildPageContainer({
    required Widget body,
    Decoration? bodyDecoration,
  }) {
    if (widget.embedInShell) {
      return ColoredBox(color: ProfilePalette.canvas, child: body);
    }

    return PatientScaffold(
      pageTitle: AppCopy.text('text.my_profile_bbf9687a'),
      currentNavIndex: _currentNavIndex,
      onNavChanged: _handleNav,
      bodyDecoration: bodyDecoration,
      body: body,
    );
  }

  Future<void> _markDoctorUpdateRead(
    String eventId,
    QueryResult<Map<String, dynamic>> query,
  ) async {
    if (eventId.isEmpty) {
      await _openNotificationCenter(query);
      return;
    }
    try {
      await AppDependencies.patientRepository.markDoctorUpdateAsRead(eventId);
      if (!mounted) return;
      final queryClient = QueryClientProvider.of(context);
      queryClient.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
      queryClient.invalidateQueries(PatientQueryKeys.notificationsUnread());
      queryClient.invalidateQueries(PatientQueryKeys.notifications());
      await query.refetch();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: ProfilePalette.danger,
        ),
      );
    }
  }

  Future<void> _markAllDoctorUpdatesRead(
    QueryResult<Map<String, dynamic>> query,
  ) async {
    try {
      await AppDependencies.patientRepository.markAllDoctorUpdatesAsRead();
      if (!mounted) return;
      final queryClient = QueryClientProvider.of(context);
      queryClient.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
      queryClient.invalidateQueries(PatientQueryKeys.notificationsUnread());
      queryClient.invalidateQueries(PatientQueryKeys.notifications());
      await query.refetch();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: ProfilePalette.danger,
        ),
      );
    }
  }

  Future<void> _openNotificationCenter(
    QueryResult<Map<String, dynamic>> query,
  ) async {
    await Navigator.of(context).pushNamed(AppRoutes.patientNotifications);
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    queryClient.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
    queryClient.invalidateQueries(PatientQueryKeys.notificationsUnread());
    queryClient.invalidateQueries(PatientQueryKeys.notifications());
    await query.refetch();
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
        Navigator.of(context).pushReplacementNamed(AppRoutes.patientTakeDosage);
        break;
      case 3:
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRoutes.patientHealthReports);
        break;
      case 4:
        break;
    }
  }
}

class _DoctorUpdatesSection extends StatelessWidget {
  const _DoctorUpdatesSection({
    required this.updates,
    required this.unreadCount,
    required this.onMarkRead,
    required this.onMarkAllRead,
    required this.onViewAll,
  });

  final List<Map<String, dynamic>> updates;
  final int unreadCount;
  final ValueChanged<String> onMarkRead;
  final VoidCallback onMarkAllRead;
  final VoidCallback onViewAll;
  static const int _maxVisibleUpdates = 3;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final shown = updates.take(_maxVisibleUpdates).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionLabel(
          title: AppCopy.text('text.doctor_updates_d43a65a4'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (unreadCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: ProfilePalette.emeraldSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: ProfilePalette.emeraldBorder),
                  ),
                  child: Text(
                    AppCopy.text(
                      'text.value1_new_333e3213',
                      arguments: {'value1': unreadCount.toString()},
                    ),
                    style: const TextStyle(
                      color: ProfilePalette.emerald,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: onMarkAllRead,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      AppCopy.label('Mark all read'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ProfilePalette.navy,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: onViewAll,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    AppCopy.label('View all'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ProfilePalette.emerald,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ProfileGroupedCard(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: ProfilePalette.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ProfilePalette.border),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 18,
                          color: ProfilePalette.inkMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppCopy.text(
                            'text.no_recent_doctor_changes_d6024971',
                          ),
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: ProfilePalette.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      _DoctorUpdateTile(
                        event: shown[i],
                        showDivider: i < shown.length - 1,
                        onTap: shown[i]['isRead'] == true
                            ? onViewAll
                            : () =>
                                  onMarkRead(shown[i]['id']?.toString() ?? ''),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DoctorUpdateTile extends StatelessWidget {
  const _DoctorUpdateTile({
    required this.event,
    required this.onTap,
    required this.showDivider,
  });

  final Map<String, dynamic> event;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final isRead = event['isRead'] == true;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: isRead
              ? ProfilePalette.surface
              : ProfilePalette.emeraldSoft.withValues(alpha: 0.42),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 6, right: 12),
                    decoration: BoxDecoration(
                      color: isRead
                          ? ProfilePalette.border
                          : ProfilePalette.emerald,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppCopy.notification(event,'title'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isRead
                                ? FontWeight.w600
                                : FontWeight.w700,
                            color: ProfilePalette.inkPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          AppCopy.notification(event,'message'),
                          style: const TextStyle(
                            color: ProfilePalette.inkSecondary,
                            fontSize: 13,
                            height: 1.35,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event['createdAt']?.toString() ?? '',
                          style: const TextStyle(
                            color: ProfilePalette.inkMuted,
                            fontSize: 11.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: ProfilePalette.inkMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 1,
            indent: 36,
            endIndent: 16,
            color: ProfilePalette.divider,
          ),
      ],
    );
  }
}
