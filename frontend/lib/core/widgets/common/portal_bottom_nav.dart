import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:frontend/core/motion/app_motion.dart';
import 'package:frontend/core/motion/motion_widgets.dart';

class PortalNavDestination {
  const PortalNavDestination({
    required this.iconSvg,
    required this.label,
    this.tooltip,
    this.enabled = true,
    this.badgeCount,
  });

  final String iconSvg;
  final String label;
  final String? tooltip;
  final bool enabled;
  final int? badgeCount;
}

/// Floating portal navigation dock with a sliding active capsule indicator,
/// subtle icon scale feedback, and reduced-motion support.
class PortalBottomNav extends StatelessWidget {
  const PortalBottomNav({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onTap,
  });

  final int currentIndex;
  final List<PortalNavDestination> destinations;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final navTheme = theme.bottomNavigationBarTheme;
    final activeColor = navTheme.selectedItemColor ?? theme.colorScheme.primary;
    final inactiveColor =
        navTheme.unselectedItemColor ??
        theme.colorScheme.onSurface.withValues(alpha: 0.55);
    final navBackgroundColor =
        navTheme.backgroundColor ?? theme.colorScheme.surface;
    final reduce = AppMotion.reduce(context);
    final safeIndex = currentIndex.clamp(0, destinations.length - 1);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: navBackgroundColor,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.09),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = constraints.maxWidth / destinations.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: reduce ? Duration.zero : AppMotion.layout,
                    curve: AppMotion.easeOutExpo,
                    left: slotWidth * safeIndex,
                    top: 0,
                    bottom: 0,
                    width: slotWidth,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: activeColor.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(21),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(destinations.length, (i) {
                      final dest = destinations[i];
                      final selected = i == safeIndex;
                      final iconColor = selected ? activeColor : inactiveColor;
                      return Expanded(
                        child: Tooltip(
                          message: dest.tooltip ?? dest.label,
                          child: Semantics(
                            button: true,
                            enabled: dest.enabled,
                            selected: selected,
                            label: dest.enabled
                                ? dest.label
                                : '${dest.label} (select a patient first)',
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(21),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(21),
                                splashColor: activeColor.withValues(
                                  alpha: 0.12,
                                ),
                                highlightColor: activeColor.withValues(
                                  alpha: 0.06,
                                ),
                                onTap: () {
                                  if (!reduce &&
                                      dest.enabled &&
                                      i != safeIndex) {
                                    HapticFeedback.selectionClick();
                                  }
                                  onTap(i);
                                },
                                child: Opacity(
                                  opacity: dest.enabled ? 1 : 0.35,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AnimatedScale(
                                        scale: selected ? 1.08 : 1.0,
                                        duration: reduce
                                            ? Duration.zero
                                            : AppMotion.state,
                                        curve: AppMotion.easeOutExpo,
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            SvgPicture.string(
                                              dest.iconSvg,
                                              width: 21,
                                              height: 21,
                                              colorFilter: ColorFilter.mode(
                                                iconColor,
                                                BlendMode.srcIn,
                                              ),
                                            ),
                                            if (dest.badgeCount != null)
                                              Positioned(
                                                right: -10,
                                                top: -7,
                                                child: MotionBadge(
                                                  count: dest.badgeCount!,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        dest.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: iconColor,
                                          fontSize: 10.5,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          letterSpacing: selected ? -0.1 : 0.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
