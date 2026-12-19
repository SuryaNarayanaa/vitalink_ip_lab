import 'package:flutter/material.dart';
import 'package:frontend/core/motion/app_motion.dart';

/// Press feedback for tappable surfaces (cards, rows).
/// Scale only — no stacking, no layout shift.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.985,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final HitTestBehavior behavior;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context, AppMotion.instant);
    final enabled = widget.onTap != null || widget.onLongPress != null;

    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: duration,
        curve: AppMotion.easeOutQuint,
        child: widget.child,
      ),
    );
  }
}

/// Badge that smoothly morphs its capsule width and rolls digits vertically
/// without blinking the badge surface on count updates.
class MotionBadge extends StatefulWidget {
  const MotionBadge({
    super.key,
    required this.count,
    this.max = 99,
    this.color = const Color(0xFFDC2626),
    this.textColor = Colors.white,
  });

  final int count;
  final int max;
  final Color color;
  final Color textColor;

  @override
  State<MotionBadge> createState() => _MotionBadgeState();
}

class _MotionBadgeState extends State<MotionBadge>
    with SingleTickerProviderStateMixin {
  int _direction = 1;
  late final AnimationController _pulse;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.18,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.18,
          end: 1.0,
        ).chain(CurveTween(curve: AppMotion.easeOutQuart)),
        weight: 55,
      ),
    ]).animate(_pulse);
  }

  @override
  void didUpdateWidget(covariant MotionBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count != oldWidget.count) {
      _direction = widget.count > oldWidget.count ? 1 : -1;
      if (oldWidget.count > 0 &&
          widget.count > oldWidget.count &&
          !AppMotion.reduce(context)) {
        _pulse.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduce(context);
    final visible = widget.count > 0;
    final label = widget.count > widget.max
        ? '${widget.max}+'
        : '${widget.count}';

    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        label: '${widget.count} unread',
        excludeSemantics: true,
        child: AnimatedSwitcher(
          duration: reduce ? Duration.zero : AppMotion.state,
          reverseDuration: reduce ? Duration.zero : AppMotion.instant,
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: AppMotion.easeInSoft,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: !visible
              ? const SizedBox.shrink(key: ValueKey('badge-hidden'))
              : ScaleTransition(
                  key: const ValueKey('badge-visible'),
                  scale: reduce
                      ? const AlwaysStoppedAnimation(1.0)
                      : _pulseScale,
                  child: AnimatedSize(
                    duration: reduce ? Duration.zero : AppMotion.state,
                    curve: AppMotion.easeOutExpo,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: widget.color,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: widget.color.withValues(alpha: 0.32),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: reduce ? Duration.zero : AppMotion.state,
                          switchInCurve: AppMotion.easeOutExpo,
                          switchOutCurve: AppMotion.easeInSoft,
                          layoutBuilder: (currentChild, previousChildren) =>
                              Stack(
                                alignment: Alignment.center,
                                children: [...previousChildren, ?currentChild],
                              ),
                          transitionBuilder: (child, animation) {
                            if (reduce) return child;
                            final isIncoming = child.key == ValueKey(label);
                            final beginY = isIncoming
                                ? (_direction >= 0 ? 0.85 : -0.85)
                                : (_direction >= 0 ? -0.85 : 0.85);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: Offset(0, beginY),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            label,
                            key: ValueKey(label),
                            style: TextStyle(
                              color: widget.textColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Soft pulse shimmer for skeleton placeholders (loading feedback only).
class Shimmer extends StatefulWidget {
  const Shimmer({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFFE5E7EB),
    this.highlightColor = const Color(0xFFF3F4F6),
  });

  final Widget child;
  final Color baseColor;
  final Color highlightColor;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduce(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduce(context)) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 - t * 2, 0),
              end: Alignment(1.0 - t * 2, 0),
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: const [0.25, 0.5, 0.75],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Subtle fade+slide for secondary routes (push/pop), not bottom-nav tabs.
class FadeSlidePageRoute<T> extends PageRouteBuilder<T> {
  FadeSlidePageRoute({
    required WidgetBuilder builder,
    super.settings,
    Duration duration = AppMotion.layout,
  }) : super(
         transitionDuration: duration,
         reverseTransitionDuration: AppMotion.exitOf(duration),
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           return AppMotion.buildFadeSlidePageTransition(
             context: context,
             animation: animation,
             child: child,
           );
         },
       );
}
