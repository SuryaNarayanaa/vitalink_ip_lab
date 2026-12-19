import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/core/motion/motion_widgets.dart';

class AppNavBar extends StatelessWidget {
  final String pageTitle;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onNotificationPressed;
  final int notificationBadgeCount;
  final Color backgroundColor;

  const AppNavBar({
    super.key,
    required this.pageTitle,
    this.onMenuPressed,
    this.onNotificationPressed,
    this.notificationBadgeCount = 0,
    this.backgroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final size = MediaQuery.of(context).size;
    final horizontal = (size.width * 0.06).clamp(12.0, 32.0);
    final logoHeight = size.width < 340
        ? 52.0
        : size.width < 480
        ? 64.0
        : 76.0;
    final dividerHeight = (logoHeight * 0.85).clamp(42.0, 68.0);
    final gap = (size.width * 0.035).clamp(8.0, 16.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(vertical: 14, horizontal: horizontal),
          child: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          flex: 1,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              height: logoHeight,
                              child: PropertyImage(
                                'asset.instituteLogo',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.local_hospital_outlined,
                                  size: logoHeight * 0.7,
                                  color: Colors.indigo.shade700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: gap),
                        Container(
                          width: 1,
                          height: dividerHeight,
                          color: Colors.grey.shade300,
                        ),
                        SizedBox(width: gap),
                        Flexible(
                          flex: 1,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              height: logoHeight,
                              child: PropertyImage(
                                'asset.hospitalLogo',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.account_balance_outlined,
                                  size: logoHeight * 0.7,
                                  color: Colors.indigo.shade700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Static title — animated crossfade stacked old/new text and overlapped.
                    Text(
                      pageTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                if (onNotificationPressed != null)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          onPressed: onNotificationPressed,
                          icon: const Icon(Icons.notifications_outlined),
                          tooltip: AppCopy.text('text.notifications_381d190f'),
                        ),
                        Positioned(
                          right: 8,
                          top: 6,
                          child: MotionBadge(count: notificationBadgeCount),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Keeps each tab's existing scroll position and bottom navigation intact.
class ScrollablePortalBody extends StatefulWidget {
  const ScrollablePortalBody({
    super.key,
    required this.tabIndex,
    required this.header,
    required this.body,
  });

  final int tabIndex;
  final Widget header;
  final Widget body;

  @override
  State<ScrollablePortalBody> createState() => _ScrollablePortalBodyState();
}

class _ScrollablePortalBodyState extends State<ScrollablePortalBody>
    with SingleTickerProviderStateMixin {
  final _headerKey = GlobalKey();
  late final _shown = AnimationController(vsync: this, value: 1);
  double _travel = 0;
  bool _expanding = false;

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ScrollablePortalBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabIndex != widget.tabIndex) {
      _travel = 0;
      _shown.value = 1;
    }
  }

  bool _onScroll(ScrollNotification event) {
    final metrics = event.metrics;
    if (event.depth != 0 || metrics.axisDirection != AxisDirection.down) {
      return false;
    }

    if (event is ScrollEndNotification) {
      _travel = 0;
      if (_shown.value > 0 && _shown.value < 1) {
        // Favor the last deliberate direction, but undo very short drags.
        final reveal =
            metrics.extentBefore == 0 ||
            _shown.value >= (_expanding ? 0.32 : 0.68);
        _shown.animateTo(
          reveal ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
        );
      }
    } else if (event is ScrollUpdateNotification) {
      final delta = event.scrollDelta ?? 0;
      if (metrics.extentBefore == 0) {
        _travel = 0;
        _shown.value = 1;
      } else if (delta != 0 && !metrics.outOfRange) {
        // Discard bounce recovery and small corrections in finger position.
        final previous = metrics.pixels - delta;
        if (previous > metrics.maxScrollExtent ||
            previous < metrics.minScrollExtent) {
          return false;
        }
        if (_travel.sign != delta.sign) _travel = 0;
        final threshold = delta < 0 ? 12.0 : 6.0;
        final remaining = (threshold - _travel.abs()).clamp(0.0, threshold);
        _travel += delta;
        if (delta.abs() <= remaining) return false;
        _expanding = delta < 0;
        final height = _headerKey.currentContext?.size?.height;
        if (height != null && height > 0) {
          // A short page must retain enough scroll range to restore the bar.
          final available = metrics.maxScrollExtent - metrics.minScrollExtent;
          if (delta > 0 && available <= height * _shown.value) return false;
          final next = _shown.value - (delta - remaining * delta.sign) / height;
          if (next.clamp(0.0, 1.0) != _shown.value) _shown.value = next;
        }
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      left: false,
      right: false,
      child: Column(
        children: [
          SizeTransition(
            sizeFactor: _shown,
            alignment: Alignment.bottomCenter,
            child: KeyedSubtree(key: _headerKey, child: widget.header),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: widget.body,
            ),
          ),
        ],
      ),
    );
  }
}
