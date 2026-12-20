import 'package:frontend/core/di/theme.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:frontend/core/utils/inr_target_range.dart';
import 'package:frontend/core/widgets/common/file_preview_modal.dart';

class PremiumReportCard extends StatelessWidget {
  final dynamic report;
  final VoidCallback? onUpdatePressed;
  final VoidCallback? onViewFilePressed;
  final bool showActions;
  final bool showViewAction;
  final bool showUpdateAction;

  const PremiumReportCard({
    super.key,
    required this.report,
    this.onUpdatePressed,
    this.onViewFilePressed,
    this.showActions = false,
    this.showViewAction = false,
    this.showUpdateAction = false,
  });

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final DateTime dt = date is DateTime
          ? date
          : DateTime.parse(date.toString());
      return DateFormat('dd MMMM yyyy').format(dt);
    } catch (_) {
      return date.toString();
    }
  }

  Future<void> _launchURL(BuildContext context, String? urlString) async {
    if (urlString == null || urlString.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppCopy.text('text.no_file_url_available_c71ad1a2')),
          ),
        );
      }
      return;
    }

    try {
      final uri = Uri.parse(urlString);

      // Validate URL format (require authority/host so hostless schemes fail)
      if (!uri.hasScheme ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          !uri.hasAuthority ||
          uri.host.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppCopy.text(
                  'text.invalid_url_format_value1_916abf8e',
                  arguments: {'value1': (urlString).toString()},
                ),
              ),
            ),
          );
        }
        return;
      }

      if (kDebugMode) {
        final redacted = uri.replace(query: '', fragment: '');
        debugPrint('Opening file preview: $redacted');
      }

      // Show the file preview modal
      if (context.mounted) {
        await FilePreviewModal.show(context, fileUrl: urlString);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error opening file preview: $e');
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppCopy.text(
                'text.error_opening_file_value1_348be11b',
                arguments: {'value1': (e).toString()},
              ),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final double? inr = report['inr_value'] is num
        ? (report['inr_value'] as num).toDouble()
        : double.tryParse(report['inr_value']?.toString() ?? '');

    // Historical global critical flags do not determine this comparison.
    const bool isCritical = false;
    final notes = report['notes']?.toString();
    final reviewLabel = report['review_status'] == 'reviewed'
        ? AppCopy.label('Reviewed')
        : report['review_status'] == 'pending'
        ? AppCopy.label('Awaiting review')
        : AppCopy.label('Review status unknown');

    final reportMap = report is Map ? Map<dynamic, dynamic>.from(report) : null;
    final targets = InrTargetRange.resolve(reportMap);
    final targetMin = targets.min;
    final targetMax = targets.max;
    final statusLabel = InrTargetRange.statusLabel(
      inr,
      isCritical: isCritical,
      min: targetMin,
      max: targetMax,
    );
    final Color statusColor = switch (statusLabel) {
      'CRITICAL' => const Color(0xFFEF4444),
      'LOW' => const Color(0xFF3B82F6),
      'HIGH' => const Color(0xFFF59E0B),
      'NORMAL' => const Color(0xFF10B981),
      _ => const Color(0xFF6B7280),
    };
    final statusHeadline = switch (statusLabel) {
      'CRITICAL' => AppCopy.label('CRITICAL ATTENTION REQUIRED'),
      'LOW' => AppCopy.label('BELOW PATIENT TARGET'),
      'HIGH' => AppCopy.label('ABOVE PATIENT TARGET'),
      'NORMAL' => AppCopy.label('WITHIN PATIENT TARGET'),
      _ => AppCopy.label('STATUS UNAVAILABLE'),
    };
    final statusIcon = switch (statusLabel) {
      'CRITICAL' => Icons.report_problem_rounded,
      'LOW' => Icons.arrow_downward_rounded,
      'HIGH' => Icons.arrow_upward_rounded,
      'NORMAL' => Icons.verified_rounded,
      _ => Icons.help_outline_rounded,
    };

    final shouldShowViewAction = showActions || showViewAction;
    final shouldShowUpdateAction = showActions || showUpdateAction;
    final hasViewFileAction =
        shouldShowViewAction && report['file_url'] != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: statusColor.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatDate(report['test_date']),
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: const Color(0xFF1F2937),
                              ).withIndicFallback(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        flex: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            AppCopy.text(
                              'text.inr_value1_e8fc32c4',
                              arguments: {
                                'value1': (inr?.toStringAsFixed(1) ?? 'N/A')
                                    .toString(),
                              },
                            ),
                            style: GoogleFonts.outfit(
                              color: statusColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                            ).withIndicFallback(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(statusIcon, color: statusColor, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          statusHeadline,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                            letterSpacing: 0.5,
                          ).withIndicFallback(),
                        ),
                      ),
                    ],
                  ),
                  if (notes != null && notes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.note_alt_outlined,
                                size: 14,
                                color: Color(0xFF6B7280),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                AppCopy.text('text.clinical_notes_5498eb1d'),
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                  color: const Color(0xFF6B7280),
                                  letterSpacing: 0.8,
                                ).withIndicFallback(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            notes,
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: const Color(0xFF374151),
                              height: 1.5,
                            ).withIndicFallback(),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(reviewLabel, style: GoogleFonts.outfit(fontSize: 13).withIndicFallback()),
                  if (hasViewFileAction || shouldShowUpdateAction) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        if (hasViewFileAction) ...[
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.picture_as_pdf_outlined,
                              label: AppCopy.text('text.view_pdf_a0211886'),
                              color: const Color(0xFF1E1E5E),
                              onPressed:
                                  onViewFilePressed ??
                                  () => _launchURL(context, report['file_url']),
                              isPrimary: false,
                            ),
                          ),
                          if (shouldShowUpdateAction) const SizedBox(width: 12),
                        ],
                        if (shouldShowUpdateAction)
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.edit_note_rounded,
                              label: AppCopy.text(
                                'text.review_report_9457244d',
                              ),
                              color: const Color(0xFF6366F1),
                              onPressed: onUpdatePressed ?? () {},
                              isPrimary: true,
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
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            letterSpacing: 0.5,
          ).withIndicFallback(),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: isPrimary ? Colors.white : color,
          backgroundColor: isPrimary ? color : Colors.transparent,
          side: BorderSide(color: color, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
