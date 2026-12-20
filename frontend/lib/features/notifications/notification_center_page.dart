import 'package:intl/intl.dart';
import 'package:frontend/app/routers.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/constants/layout.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/di/theme.dart';
import 'package:frontend/core/motion/app_motion.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/core/query/patient_query_keys.dart';
import 'package:frontend/core/widgets/common/api_error_state.dart';
import 'package:frontend/core/widgets/common/page_skeleton.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/notifications/notification_destination.dart';
import 'package:frontend/features/patient/data/patient_repository.dart';

class NotificationCenterPage extends StatefulWidget {
  const NotificationCenterPage({
    super.key,
    required this.forDoctor,
    this.doctorRepository,
    this.patientRepository,
  });

  final bool forDoctor;
  final DoctorRepository? doctorRepository;
  final PatientRepository? patientRepository;

  @override
  State<NotificationCenterPage> createState() => _NotificationCenterPageState();
}

class _NotificationCenterPageState extends State<NotificationCenterPage> {
  static const int _pageSize = 50;

  bool _markAllLoading = false;
  bool _showUnreadOnly = false;
  bool _isLoadingMore = false;
  int _loadedPage = 1;
  final Set<String> _markingIds = <String>{};
  final List<Map<String, dynamic>> _extraNotifications =
      <Map<String, dynamic>>[];
  Map<String, dynamic>? _latestPagination;

  DoctorRepository get _doctorRepo =>
      widget.doctorRepository ?? AppDependencies.doctorRepository;
  PatientRepository get _patientRepo =>
      widget.patientRepository ?? AppDependencies.patientRepository;

  Future<Map<String, dynamic>> _fetchPage(int page) {
    if (widget.forDoctor) {
      return _doctorRepo.getNotifications(page: page, limit: _pageSize);
    }
    return _patientRepo.getNotifications(page: page, limit: _pageSize);
  }

  bool _hasMorePages(
    Map<String, dynamic>? pagination,
    int loadedCount,
  ) {
    if (pagination == null) return false;
    final hasMore = pagination['hasMore'] ?? pagination['has_more'];
    if (hasMore is bool) return hasMore;
    final page = (pagination['page'] as num?)?.toInt();
    final totalPages =
        (pagination['totalPages'] ?? pagination['total_pages']) as num?;
    if (page != null && totalPages != null) {
      return page < totalPages.toInt();
    }
    final total = (pagination['total'] as num?)?.toInt();
    if (total != null) {
      return loadedCount < total;
    }
    return false;
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final nextPage = _loadedPage + 1;
      final res = await _fetchPage(nextPage);
      if (!mounted) return;
      final nextItems =
          (res['notifications'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          const <Map<String, dynamic>>[];
      final pagination = res['pagination'] is Map
          ? Map<String, dynamic>.from(res['pagination'] as Map)
          : null;
      setState(() {
        _loadedPage = nextPage;
        _extraNotifications.addAll(nextItems);
        if (pagination != null) {
          _latestPagination = pagination;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load more notifications: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pageTop = isDark
        ? const Color(0xFF1B1E28)
        : Color.alphaBlend(
            AppColors.primary.withValues(alpha: 0.10),
            Colors.white,
          );
    final pageBottom = isDark
        ? const Color(0xFF12141C)
        : Color.alphaBlend(
            AppColors.secondary.withValues(alpha: 0.06),
            Colors.white,
          );

    return UseQuery<Map<String, dynamic>>(
      options: QueryOptions<Map<String, dynamic>>(
        queryKey: widget.forDoctor
            ? DoctorQueryKeys.notifications()
            : PatientQueryKeys.notifications(),
        queryFn: () => _fetchPage(1),
      ),
      builder: (context, query) {
        final data = query.data ?? <String, dynamic>{};
        final firstPageNotifications =
            (data['notifications'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            <Map<String, dynamic>>[];
        final seenIds = <String>{};
        final notifications = <Map<String, dynamic>>[];
        for (final item in [...firstPageNotifications, ..._extraNotifications]) {
          final id = item['id']?.toString() ?? '';
          if (id.isNotEmpty) {
            if (!seenIds.add(id)) continue;
          }
          notifications.add(item);
        }
        final pagination =
            _latestPagination ??
            (data['pagination'] is Map
                ? Map<String, dynamic>.from(data['pagination'] as Map)
                : null);
        final serverTotal = (pagination?['total'] as num?)?.toInt();
        final displayTotal = serverTotal ?? notifications.length;
        final hasMore = _hasMorePages(pagination, notifications.length);
        final unreadCount = (data['unreadCount'] as num?)?.toInt() ?? 0;
        final filteredNotifications = _showUnreadOnly
            ? notifications.where((item) => item['isRead'] != true).toList()
            : notifications;

        Future<void> refreshAll() async {
          if (mounted) {
            setState(() {
              _loadedPage = 1;
              _extraNotifications.clear();
              _latestPagination = null;
            });
          }
          await query.refetch();
        }

        return Scaffold(
          backgroundColor: pageBottom,
          appBar: AppBar(
            backgroundColor: pageTop,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(AppCopy.text('text.notifications_381d190f')),
            actions: [
              TextButton.icon(
                onPressed: (!_markAllLoading && unreadCount > 0)
                    ? () => _markAllAsRead(refreshAll)
                    : null,
                icon: _markAllLoading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done_all_rounded, size: 18),
                label: _markAllLoading
                    ? Text(AppCopy.text('text.updating_7b1c87a7'))
                    : Text(AppCopy.text('text.mark_all_read_227d7889')),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [pageTop, pageBottom],
              ),
            ),
            child: query.isLoading && !query.hasData
                ? const _LoadingState()
                : query.isError && !query.hasData
                ? ApiErrorState(
                    error: query.error,
                    onRetry: () => refreshAll(),
                  )
                : RefreshIndicator(
                    onRefresh: refreshAll,
                    child: notifications.isEmpty
                        ? CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: _EmptyState(
                                  isFiltered: false,
                                  forDoctor: widget.forDoctor,
                                ),
                              ),
                            ],
                          )
                        : CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverToBoxAdapter(
                                child: _NotificationSummaryCard(
                                  totalCount: displayTotal,
                                  unreadCount: unreadCount,
                                  showUnreadOnly: _showUnreadOnly,
                                  onToggleFilter: (value) {
                                    setState(() => _showUnreadOnly = value);
                                  },
                                ),
                              ),
                              if (filteredNotifications.isEmpty)
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: _EmptyState(
                                    isFiltered: true,
                                    forDoctor: widget.forDoctor,
                                  ),
                                )
                              else
                                SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(
                                    PortalLayout.pageGutter,
                                    AppSpacing.xs - 2,
                                    PortalLayout.pageGutter,
                                    PortalLayout.pageBottomStandalone,
                                  ),
                                  sliver: SliverList.separated(
                                    itemCount:
                                        filteredNotifications.length +
                                        (hasMore ? 1 : 0),
                                    separatorBuilder: (_, _) =>
                                        PortalLayout.itemSpacer,
                                    itemBuilder: (context, index) {
                                      if (index == filteredNotifications.length) {
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          child: Center(
                                            child: OutlinedButton(
                                              onPressed: _isLoadingMore
                                                  ? null
                                                  : _loadMore,
                                              child: _isLoadingMore
                                                  ? const SizedBox(
                                                      width: 16,
                                                      height: 16,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                  : Text(AppCopy.label('Load more')),
                                            ),
                                          ),
                                        );
                                      }
                                      final item = filteredNotifications[index];
                                      final id = item['id']?.toString() ?? '';
                                      final destination =
                                          resolveNotificationDestination(
                                            item,
                                            forDoctor: widget.forDoctor,
                                          );
                                      return _NotificationTile(
                                        item: item,
                                        destination: destination,
                                        isBusy:
                                            id.isNotEmpty &&
                                            _markingIds.contains(id),
                                        onTap: () => _handleNotificationTap(
                                          item,
                                          destination,
                                          refreshAll,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                  ),
          ),
        );
      },
    );
  }

  Future<void> _handleNotificationTap(
    Map<String, dynamic> item,
    NotificationDestination? destination,
    Future<void> Function() refetch,
  ) async {
    final markedOk = await _markSingleAsReadIfNeeded(item, refetch);
    if (!markedOk || destination == null || !mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(destination);
      return;
    }
    final targetRoute = widget.forDoctor
        ? AppRoutes.doctorDashboard
        : AppRoutes.patient;
    await navigator.pushNamedAndRemoveUntil(
      targetRoute,
      (_) => false,
      arguments: destination,
    );
  }

  Future<bool> _markSingleAsReadIfNeeded(
    Map<String, dynamic> item,
    Future<void> Function() refetch,
  ) async {
    if (item['isRead'] == true) return true;
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return true;
    if (_markingIds.contains(id)) return false;

    setState(() => _markingIds.add(id));
    try {
      if (widget.forDoctor) {
        await _doctorRepo.markNotificationAsRead(id);
      } else {
        await _patientRepo.markNotificationAsRead(id);
      }
      await _invalidateNotificationKeys();
      await refetch();
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to mark notification as read: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _markingIds.remove(id));
      }
    }
  }

  Future<void> _markAllAsRead(Future<void> Function() refetch) async {
    if (_markAllLoading) return;
    setState(() => _markAllLoading = true);
    try {
      if (widget.forDoctor) {
        await _doctorRepo.markAllNotificationsAsRead();
      } else {
        await _patientRepo.markAllNotificationsAsRead();
      }
      await _invalidateNotificationKeys();
      await refetch();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to mark all notifications as read: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _markAllLoading = false);
    }
  }

  Future<void> _invalidateNotificationKeys() async {
    if (!mounted) return;
    final queryClient = QueryClientProvider.of(context);
    if (widget.forDoctor) {
      queryClient.invalidateQueries(DoctorQueryKeys.notifications());
      queryClient.invalidateQueries(DoctorQueryKeys.notificationsUnread());
      return;
    }

    queryClient.invalidateQueries(PatientQueryKeys.notifications());
    queryClient.invalidateQueries(PatientQueryKeys.notificationsUnread());
    queryClient.invalidateQueries(PatientQueryKeys.doctorUpdatesUnread());
    queryClient.invalidateQueries(PatientQueryKeys.profileFull());
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.onTap,
    this.destination,
    this.isBusy = false,
  });

  final Map<String, dynamic> item;
  final NotificationDestination? destination;
  final VoidCallback onTap;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isRead = item['isRead'] == true;
    final priority = item['priority']?.toString() ?? 'MEDIUM';
    final priorityVisual = _priorityVisual(priority, scheme);
    final titleText =
        AppCopy.notification(item,'title');

    return Semantics(
      button: true,
      selected: !isRead,
      label: '$titleText, ${isRead ? "read" : "unread"}',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isBusy ? null : onTap,
          child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isRead
                ? [scheme.surface, scheme.surface]
                : [scheme.primary.withValues(alpha: 0.08), scheme.surface],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isRead
                ? scheme.outlineVariant.withValues(alpha: 0.6)
                : priorityVisual.color.withValues(alpha: 0.45),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: priorityVisual.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    priorityVisual.icon,
                    size: 18,
                    color: priorityVisual.color,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleText,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTimeAgo(item['createdAt']),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isRead)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      AppCopy.text('text.new_aad4ae31'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              AppCopy.notification(item,'message'),
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.35,
                color: scheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _PriorityChip(priority: priority),
                const Spacer(),
                if (destination != null) ...[
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              destination!.actionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF4338CA),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 13.5,
                            color: Color(0xFF4338CA),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Icon(
                  isRead ? Icons.drafts_outlined : Icons.markunread_outlined,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  isRead
                      ? AppCopy.text('text.read_4f0befe5')
                      : AppCopy.text('text.unread_eb8c982'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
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
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({required this.priority});
  final String priority;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final visual = _priorityVisual(priority, Theme.of(context).colorScheme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: visual.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        priority,
        style: TextStyle(
          color: visual.color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _NotificationSummaryCard extends StatelessWidget {
  const _NotificationSummaryCard({
    required this.totalCount,
    required this.unreadCount,
    required this.showUnreadOnly,
    required this.onToggleFilter,
  });

  final int totalCount;
  final int unreadCount;
  final bool showUnreadOnly;
  final ValueChanged<bool> onToggleFilter;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary.withValues(alpha: 0.2),
              AppColors.secondary.withValues(alpha: 0.2),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppCopy.text('text.inbox_880e46db'),
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _StatBadge(
                  label: AppCopy.text('text.unread_eb8c982'),
                  value: unreadCount.toString(),
                ),
                const SizedBox(width: 8),
                _StatBadge(
                  label: AppCopy.text('text.total_ad066d9d'),
                  value: totalCount.toString(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _FilterPill(
                    label: AppCopy.text('text.all_75afe364'),
                    selected: !showUnreadOnly,
                    onTap: () => onToggleFilter(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterPill(
                    label: AppCopy.text('text.unread_eb8c982'),
                    selected: showUnreadOnly,
                    onTap: () => onToggleFilter(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
      ),
      child: RichText(
        text: TextSpan(
          style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurface),
          children: [
            TextSpan(
              text: value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(
              text: " ${(label).toString()}",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.state),
            curve: AppMotion.easeOutQuint,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primary
                  : scheme.surface.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.duration(context, AppMotion.instant),
                curve: AppMotion.easeOutQuint,
                style: (theme.textTheme.labelLarge ?? const TextStyle())
                    .copyWith(
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: ListSkeleton(itemCount: 5, shrinkWrap: true),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isFiltered, required this.forDoctor});

  final bool isFiltered;
  final bool forDoctor;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = isFiltered ? AppCopy.label('No unread notifications') : AppCopy.label('All caught up');
    final subtitle = isFiltered
        ? AppCopy.label("Switch to 'All' to review older updates.")
        : forDoctor
        ? AppCopy.label('You will see new patient alerts and INR report updates here.')
        : AppCopy.label('You will see new updates from your care team here.');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered
                    ? Icons.mark_email_read_rounded
                    : Icons.notifications,
                color: scheme.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityVisual {
  const _PriorityVisual({required this.color, required this.icon});

  final Color color;
  final IconData icon;
}

_PriorityVisual _priorityVisual(String priority, ColorScheme scheme) {
  return switch (priority) {
    'URGENT' => _PriorityVisual(
      color: scheme.error,
      icon: Icons.notification_important_rounded,
    ),
    'HIGH' => _PriorityVisual(
      color: AppColors.warning,
      icon: Icons.priority_high_rounded,
    ),
    'LOW' => _PriorityVisual(
      color: AppColors.success,
      icon: Icons.task_alt_rounded,
    ),
    _ => _PriorityVisual(
      color: scheme.primary,
      icon: Icons.notifications_active_rounded,
    ),
  };
}

String _formatTimeAgo(dynamic raw) {
  final timestamp = raw?.toString();
  if (timestamp == null || timestamp.isEmpty) {
    return AppCopy.text('text.unknown_time_b6ebfaf2');
  }

  final createdAt = DateTime.tryParse(timestamp)?.toLocal();
  if (createdAt == null) return timestamp;

  final now = DateTime.now();
  final diff = now.difference(createdAt);

  if (diff.inMinutes < 1) return AppCopy.text('text.just_now_8440e32f');
  if (diff.inHours < 1) {
    return AppCopy.text(
      'text.value1_m_ago_bb8a165d',
      arguments: {'value1': (diff.inMinutes).toString()},
    );
  }
  if (diff.inDays < 1) {
    return AppCopy.text(
      'text.value1_h_ago_ac584f3e',
      arguments: {'value1': (diff.inHours).toString()},
    );
  }
  if (diff.inDays < 7) {
    return AppCopy.text(
      'text.value1_d_ago_a78c0d92',
      arguments: {'value1': (diff.inDays).toString()},
    );
  }

  return DateFormat.yMMMd().format(createdAt);

}
