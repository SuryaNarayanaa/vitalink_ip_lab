import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/motion/app_motion.dart';

/// Isolate the primary scroll position of each lazily mounted portal tab.
class PortalTabs {
  PortalTabs(int count)
    : _controllers = List.generate(count, (_) => ScrollController());
  final List<ScrollController> _controllers;

  Widget wrap(int index, Widget child) => PrimaryScrollController(
    controller: _controllers[index],
    automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
    child: child,
  );

  void returnToTop(BuildContext context, int index) {
    final controller = _controllers[index];
    if (!controller.hasClients) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (controller.offset <= 1.0) return;
    if (AppMotion.reduce(context)) {
      controller.jumpTo(0);
    } else {
      HapticFeedback.lightImpact();
      controller.animateTo(
        0,
        duration: AppMotion.layout,
        curve: AppMotion.easeOutQuart,
      );
    }
  }

  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
  }
}
