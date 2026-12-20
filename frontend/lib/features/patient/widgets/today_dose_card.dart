import 'package:flutter/material.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:intl/intl.dart';

String formatDoseMg(num amount) {
  final formatted = amount == amount.roundToDouble()
      ? amount.toInt().toString()
      : amount.toString();
  return '$formatted mg';
}

String _copyOrFallback(String key, String fallback) {
  final value = AppCopy.text(key);
  return value == key ? AppCopy.label(fallback) : value;
}

/// Server-calculated daily dosage state for the current clinical day.
class TodayDoseInfo {
  const TodayDoseInfo({
    required this.todayKey,
    required this.todayDate,
    required this.state,
    required this.amount,
  });

  final String? todayKey;
  final DateTime? todayDate;
  final String? state;
  final double? amount;

  bool get hasAmount => amount != null && amount!.isFinite && amount! > 0;
  bool get canRecord => todayDate != null && state == 'pending' && hasAmount;
  bool get isTaken => state == 'taken';

  String? get formattedDate => todayDate != null
      ? DateFormat('dd-MM-yyyy', 'en_US').format(todayDate!)
      : null;

  static TodayDoseInfo? fromTodayDoseMap(Map<String, dynamic>? raw) {
    if (raw == null || raw.isEmpty) return null;
    final dateKey = raw['date']?.toString();
    final today = DateTime.tryParse(dateKey ?? '');
    final rawAmount = raw['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '');
    return TodayDoseInfo(
      todayKey: dateKey,
      todayDate: today,
      state: raw['state']?.toString(),
      amount: amount,
    );
  }

  static TodayDoseInfo fromDoseHistoryMap(Map<dynamic, dynamic>? history) {
    final todayKey = history?['today']?.toString();
    final today = DateTime.tryParse(todayKey ?? '');
    final days = history?['days'] as List? ?? const [];
    Map? day;
    for (final entry in days) {
      if (entry is Map && entry['date'] == todayKey) {
        day = entry;
        break;
      }
    }
    final rawAmount = day?['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '');
    return TodayDoseInfo(
      todayKey: todayKey,
      todayDate: today,
      state: day?['state']?.toString(),
      amount: amount,
    );
  }
}

/// Shared primary daily dosage action card used on Patient Home and Dosage Management.
class TodayDoseCard extends StatelessWidget {
  const TodayDoseCard({
    super.key,
    required this.info,
    required this.recording,
    required this.onRecord,
    this.therapyDrug,
    this.onOpenDosageHistory,
    this.elevated = true,
  });

  final TodayDoseInfo info;
  final bool recording;
  final void Function(String date, double? dose) onRecord;
  final String? therapyDrug;
  final VoidCallback? onOpenDosageHistory;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final formattedDate = info.formattedDate;
    final isTaken = info.isTaken;
    final canRecord = info.canRecord;
    final drug = therapyDrug?.trim();
    final showDrug =
        drug != null && drug.isNotEmpty && drug.toUpperCase() != 'N/A';

    final message = switch (info.state) {
      'taken' => _copyOrFallback(
        'text.todays_dose_taken',
        "Today's dose is recorded as taken.",
      ),
      'not_scheduled' => _copyOrFallback(
        'text.todays_dose_not_scheduled',
        AppCopy.label('No dose is scheduled for today.'),
      ),
      'pending' when canRecord => _copyOrFallback(
        'text.todays_dose_pending',
        "Record today's scheduled dose after taking it.",
      ),
      _ => _copyOrFallback(
        'text.todays_dose_unavailable',
        "Today's schedule is unavailable. Refresh or contact your doctor.",
      ),
    };

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isTaken
                    ? const Color(0xFFD1FAE5)
                    : canRecord
                    ? const Color(0xFFEEF2FF)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isTaken
                    ? Icons.check_circle_rounded
                    : Icons.medication_rounded,
                size: 21,
                color: isTaken
                    ? const Color(0xFF059669)
                    : canRecord
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _copyOrFallback('text.todays_dose_title', "Today's dose"),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  if (formattedDate != null || showDrug)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (formattedDate != null)
                            Text(
                              formattedDate,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          if (showDrug)
                            Text(
                              '· $drug',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (info.hasAmount)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isTaken
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isTaken
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFC7D2FE),
                  ),
                ),
                child: Text(
                  formatDoseMg(info.amount!),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isTaken
                        ? const Color(0xFF065F46)
                        : const Color(0xFF4338CA),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (isTaken)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF6EE7B7)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 20,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppCopy.label('Recorded today'),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF065F46),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else ...[
          Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF475569),
              height: 1.4,
            ),
          ),
          if (canRecord && formattedDate != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const ValueKey('record-todays-dose'),
                  onPressed: recording
                      ? null
                      : () => onRecord(formattedDate, info.amount),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: recording
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 20),
                  label: Text(
                    recording
                        ? _copyOrFallback(
                            'text.recording_dose',
                            AppCopy.label('Recording dose...'),
                          )
                        : _copyOrFallback(
                            'text.mark_todays_dose_as_taken',
                            "Mark today's dose as taken",
                          ),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
        if (onOpenDosageHistory != null)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: TextButton.icon(
                onPressed: onOpenDosageHistory,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: const Color(0xFF4F46E5),
                ),
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: Text(
                  AppCopy.label('Dosage history'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
      ],
    );

    if (!elevated) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isTaken
                ? const Color(0xFFA7F3D0)
                : canRecord
                ? const Color(0xFFC7D2FE)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: body,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isTaken
              ? const Color(0xFF6EE7B7)
              : canRecord
              ? const Color(0xFFA5B4FC)
              : const Color(0xFFE2E8F0),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: body,
    );
  }
}

/// Shared confirmation dialog displaying exact date and prescribed dose before recording.
void showMarkDoseConfirmationDialog(
  BuildContext context, {
  required String date,
  double? dose,
  required VoidCallback onConfirm,
}) {
  final doseLabel = dose != null ? formatDoseMg(dose) : null;
  showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.all(24),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.medication_rounded,
              color: Colors.green.shade700,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppCopy.text('text.mark_dose_as_taken_e1d250c0'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            AppCopy.text(
              'text.are_you_sure_you_want_to_mark_this_dose_as_taken_567c56a5',
            ),
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF666666),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green.shade50, Colors.green.shade100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 20,
                  color: Colors.green.shade700,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    doseLabel != null ? '$date • $doseLabel' : date,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.green.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  AppCopy.text('text.cancel_35afca3b'),
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  AppCopy.text('text.confirm_a183c9ef'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
    ),
  );
}
