import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/motion/app_motion.dart';

/// Cohesive neutral-slate + clinical-indigo profile tokens aligned with the
/// VitaLink portal chrome (bottom navigation, detail views, and review flows).
class ProfilePalette {
  ProfilePalette._();

  static const Color canvas = Color(0xFFF5F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8F9FC);
  static const Color surfaceQuiet = Color(0xFFFAFAFC);
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF1F3F7);

  // Unified portal ink & accent family (zero teal/green vs purple clash)
  static const Color inkDark = Color(0xFF1E1B4B);
  static const Color accent = Color(0xFF4F46E5);
  static const Color accentSoft = Color(0xFFEEF2FF);
  static const Color accentBorder = Color(0xFFDCE2FF);

  // Keep legacy aliases aligned so callers stay consistent
  static const Color navy = inkDark;
  static const Color navyTint = surfaceMuted;
  static const Color navyBorder = border;
  static const Color emerald = accent;
  static const Color emeraldSoft = accentSoft;
  static const Color emeraldBorder = accentBorder;
  static const Color statusDot = Color(0xFF10B981);

  // Typography
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF475569);
  static const Color inkMuted = Color(0xFF64748B);

  // Semantic danger (destructive actions only)
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static String cleanValue(dynamic raw, {String fallback = 'Not set'}) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty || text.toUpperCase() == 'N/A') return fallback;
    return text;
  }

  static bool isUnset(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty || text.toUpperCase() == 'N/A';
  }
}

/// Quiet sentence-case section heading.
class ProfileSectionLabel extends StatelessWidget {
  const ProfileSectionLabel({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ProfilePalette.inkMuted,
                letterSpacing: -0.1,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Primary focal surface (Tier 1): clean layered elevation with zero decorative
/// top stripes — focus comes from depth, spacing, and typographic contrast.
class ProfileFocalCard extends StatelessWidget {
  const ProfileFocalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ProfilePalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ProfilePalette.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.065),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Secondary content surface (Tier 2): clean elevated white card with subtle lift.
class ProfileGroupedCard extends StatelessWidget {
  const ProfileGroupedCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.quiet = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: quiet ? ProfilePalette.surfaceQuiet : ProfilePalette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ProfilePalette.border),
        boxShadow: quiet
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Clean typographic key-value row — zero decorative icon boxes.
class ProfileKeyValueRow extends StatelessWidget {
  const ProfileKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.isMutedValue = false,
    this.accentValue = false,
    this.tabular = false,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool isMutedValue;
  final bool accentValue;
  final bool tabular;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13.5),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 280;
              final valueStyle = TextStyle(
                fontSize: 14.5,
                fontWeight: isMutedValue
                    ? FontWeight.w400
                    : accentValue
                    ? FontWeight.w700
                    : FontWeight.w600,
                color: isMutedValue
                    ? ProfilePalette.inkMuted
                    : accentValue
                    ? ProfilePalette.emerald
                    : ProfilePalette.inkPrimary,
                fontFeatures: tabular
                    ? const [FontFeature.tabularFigures()]
                    : null,
              );

              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ProfilePalette.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(value, style: valueStyle),
                  ],
                );
              }

              return Row(
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: ProfilePalette.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: valueStyle,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: ProfilePalette.divider,
          ),
      ],
    );
  }
}

/// Restrained interactive action row with subtle monochrome icon (no heavy box).
class ProfileActionTile extends StatelessWidget {
  const ProfileActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.isDestructive = false,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final fg = isDestructive
        ? ProfilePalette.danger
        : ProfilePalette.inkPrimary;
    final iconColor = isDestructive
        ? ProfilePalette.danger
        : ProfilePalette.inkSecondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              if (!AppMotion.reduce(context)) {
                HapticFeedback.selectionClick();
              }
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(icon, size: 19, color: iconColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                  if (!isDestructive)
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: Color(0xFF9CA3AF),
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
            indent: 47,
            endIndent: 16,
            color: ProfilePalette.divider,
          ),
      ],
    );
  }
}

/// Shared clinical input decoration for Patient & Doctor profile edit sheets.
InputDecoration profileInputDecoration({
  required String label,
  IconData? icon,
  Widget? suffixIcon,
  String? helperText,
}) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(
      color: ProfilePalette.inkSecondary,
      fontSize: 14,
    ),
    prefixIcon: icon == null
        ? null
        : Icon(icon, size: 19, color: ProfilePalette.inkMuted),
    suffixIcon: suffixIcon,
    helperText: helperText,
    helperStyle: const TextStyle(fontSize: 12, color: ProfilePalette.inkMuted),
    filled: true,
    fillColor: ProfilePalette.surfaceMuted,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: ProfilePalette.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: ProfilePalette.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: ProfilePalette.emerald, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: ProfilePalette.danger),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: ProfilePalette.danger, width: 1.5),
    ),
  );
}
