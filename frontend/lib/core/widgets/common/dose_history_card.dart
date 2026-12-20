import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/constants/layout.dart';
import 'package:frontend/core/di/theme.dart';
import 'package:frontend/core/motion/app_motion.dart';
import 'package:intl/intl.dart';

/// Read-only recording history, calculated using the server's clinical date.
/// Anchors weekday headers while smoothly swiping month grids with dynamic row
/// height, directional month transitions, and animated adherence ratios.
class DoseHistoryCard extends StatefulWidget {
  final Map<String, dynamic>? history;
  const DoseHistoryCard({super.key, required this.history});

  @override
  State<DoseHistoryCard> createState() => _DoseHistoryCardState();
}

class _DoseHistoryCardState extends State<DoseHistoryCard> {
  DateTime? _month;
  int _monthDirection = 0;
  final _pager = PageController(keepPage: false);

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  int? _window;
  String? _selected;

  static Map<String, String> get labels => {
    'taken': AppCopy.label('Taken'),
    'not_recorded': AppCopy.label('Not recorded'),
    'not_scheduled': AppCopy.label('Not scheduled'),
    'pending': AppCopy.label('Today pending'),
    'upcoming': AppCopy.label('Upcoming'),
    'unknown': AppCopy.label('Schedule unknown'),
  };

  Color _color(String state) => switch (state) {
    'taken' => AppColors.success,
    'not_recorded' => const Color(0xFF925000),
    'pending' => const Color(0xFF4F46A5),
    'upcoming' => const Color(0xFF526271),
    _ => const Color(0xFF646775),
  };

  IconData _icon(String state) => switch (state) {
    'taken' => Icons.check,
    'not_recorded' => Icons.remove,
    'pending' => Icons.schedule,
    'upcoming' => Icons.more_horiz,
    'unknown' => Icons.help_outline,
    _ => Icons.do_not_disturb_on_outlined,
  };

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final reduce = AppMotion.reduce(context);
    final data = widget.history;
    final today = DateTime.tryParse(data?['today']?.toString() ?? '');
    if (today == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            AppCopy.text(
              'text.dose_history_unavailable_refresh_the_patient_rec_b011c6fc',
            ),
          ),
        ),
      );
    }

    final days = (data?['days'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final minDay = days.isEmpty
        ? today
        : DateTime.tryParse(days.first['date'].toString()) ?? today;
    final maxMonth = DateTime(today.year, today.month);
    final minMonth = minDay.isAfter(today)
        ? maxMonth
        : DateTime(minDay.year, minDay.month);
    final candidate = _month ?? maxMonth;
    final month = candidate.isAfter(maxMonth)
        ? maxMonth
        : candidate.isBefore(minMonth)
        ? minMonth
        : candidate;

    int offset(DateTime date) =>
        (maxMonth.year - date.year) * 12 + maxMonth.month - date.month;
    DateTime pageDate(int index) =>
        DateTime(maxMonth.year, maxMonth.month - index);

    void move(int index) {
      final target = pageDate(index);
      setState(() {
        _monthDirection = target.isBefore(month) ? -1 : 1;
        _month = target;
        _selected = null;
      });
      if (!reduce) HapticFeedback.selectionClick();
      if (_pager.hasClients) {
        if (reduce) {
          _pager.jumpToPage(index);
        } else {
          _pager.animateToPage(
            index,
            duration: AppMotion.layout,
            curve: AppMotion.easeOutQuart,
          );
        }
      }
    }

    final start = _window == null
        ? month
        : today.subtract(Duration(days: _window! - 1));
    final end = _window == null
        ? DateTime(month.year, month.month + 1, 0)
        : today;
    final key = DateFormat('yyyy-MM-dd', 'en_US');
    final todayKey = key.format(today);
    final shown = days
        .where(
          (d) =>
              d['date'] != null &&
              d['date'].toString().compareTo(key.format(start)) >= 0 &&
              d['date'].toString().compareTo(key.format(end)) <= 0,
        )
        .toList();
    final taken = shown
        .where(
          (d) =>
              d['state'] == 'taken' &&
              d['date'].toString().compareTo(todayKey) <= 0,
        )
        .length;
    final gaps = shown.where((d) => d['state'] == 'not_recorded').length;
    final elapsed = taken + gaps;
    final takenRatio = elapsed > 0 ? taken / elapsed : 0.0;
    final rawTimezone = data?['timezone']?.toString().trim();
    final timezoneLabel = (rawTimezone != null && rawTimezone.isNotEmpty)
        ? rawTimezone
        : AppCopy.label('Clinic time');
    final firstShownDate = shown.isNotEmpty
        ? (DateTime.tryParse(shown.first['date']?.toString() ?? '') ?? start)
        : start;
    final leadingSpacers = firstShownDate.weekday - 1;
    final selectedEntry = _selected == null
        ? null
        : shown.cast<Map<String, dynamic>?>().firstWhere(
            (d) => d?['date']?.toString() == _selected,
            orElse: () => null,
          );

    final scale = MediaQuery.textScalerOf(context);
    final cellHeight = math.max(56.0, scale.scale(14) * 1.6 + 34);
    final activeRows = math
        .max(1, ((leadingSpacers + shown.length) / 7).ceil())
        .clamp(1, 6);
    final gridHeight = activeRows * cellHeight + (activeRows - 1) * 6 + 6;

    Widget weekdayHeader() => Row(
      children: [
        for (final day in DateFormat.E().dateSymbols.STANDALONENARROWWEEKDAYS.skip(1).followedBy(DateFormat.E().dateSymbols.STANDALONENARROWWEEKDAYS.take(1)))
          Expanded(
            child: Center(
              child: Text(
                day,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
          ),
      ],
    );

    Widget dateCellsGrid(
      List<Map<String, dynamic>> entries,
      int spacers,
    ) => LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 6 * 6) / 7;
        return SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < spacers; i++)
                SizedBox(width: width, height: cellHeight),
              for (final entry in entries)
                Builder(
                  builder: (context) {
                    final dateStr = entry['date']?.toString() ?? '';
                    final parsedDate = DateTime.tryParse(dateStr);
                    final stateKey = entry['state']?.toString() ?? 'unknown';
                    final stateLabel = labels[stateKey] ?? labels['unknown']!;
                    final dayText = parsedDate != null
                        ? '${parsedDate.day}'
                        : '—';
                    final isSelected = _selected == dateStr;
                    final isToday = dateStr == todayKey;
                    final tint = _color(stateKey);
                    return ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: width,
                        maxWidth: width,
                        minHeight: cellHeight,
                      ),
                      child: Semantics(
                        selected: isSelected,
                        button: true,
                        label: '$dateStr: $stateLabel',
                        child: Tooltip(
                          message: '$dateStr • $stateLabel',
                          child: AnimatedScale(
                            scale: isSelected ? 1.04 : 1.0,
                            duration: reduce
                                ? Duration.zero
                                : AppMotion.instant,
                            curve: AppMotion.easeOutExpo,
                            child: Material(
                              color: tint.withValues(
                                alpha: isSelected ? 0.18 : 0.09,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: isSelected
                                    ? BorderSide(
                                        color: AppColors.secondary,
                                        width: 2,
                                      )
                                    : isToday
                                    ? BorderSide(
                                        color: tint.withValues(alpha: 0.55),
                                        width: 1.25,
                                      )
                                    : BorderSide.none,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  if (!reduce) HapticFeedback.selectionClick();
                                  setState(
                                    () =>
                                        _selected = isSelected ? null : dateStr,
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                    horizontal: 2,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        dayText,
                                        style: TextStyle(
                                          color: tint,
                                          fontWeight: isSelected || isToday
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        _icon(stateKey),
                                        size: 16,
                                        color: tint,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );

    return Container(
      width: double.infinity,
      padding: PortalLayout.cardInsetsComfortable,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(PortalLayout.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month_outlined, color: AppColors.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppCopy.text('text.dose_history_3df58db8'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppCopy.text(
              'text.dose_recording_by_day_value1_2963fc16',
              arguments: {'value1': timezoneLabel},
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final period in <int?>[null, 7, 14])
                ChoiceChip(
                  label: Text(
                    period == null
                        ? AppCopy.text('text.month_a8761ba5')
                        : AppCopy.text(
                            'text.last_value1_days_d2fb672a',
                            arguments: {'value1': (period).toString()},
                          ),
                  ),
                  selected: _window == period,
                  onSelected: (_) => setState(() {
                    _window = period;
                    _month = null;
                    _monthDirection = 0;
                    _selected = null;
                  }),
                ),
            ],
          ),
          if (_window == null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: AppCopy.text('text.previous_month_d6437b6'),
                    onPressed: month.isAfter(minMonth)
                        ? () => move(offset(month) + 1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: ClipRect(
                      child: AnimatedSwitcher(
                        duration: reduce ? Duration.zero : AppMotion.state,
                        switchInCurve: AppMotion.easeOutExpo,
                        switchOutCurve: AppMotion.easeInSoft,
                        transitionBuilder: (child, animation) {
                          if (reduce) return child;
                          final isIncoming =
                              child.key ==
                              ValueKey('${month.year}-${month.month}');
                          final dir = _monthDirection == 0
                              ? 1.0
                              : _monthDirection.toDouble();
                          final dx = isIncoming ? dir * 0.25 : -dir * 0.25;
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: Offset(dx, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          DateFormat('MMMM yyyy').format(month),
                          key: ValueKey('${month.year}-${month.month}'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: AppCopy.text('text.next_month_711101f6'),
                    onPressed: month.isBefore(maxMonth)
                        ? () => move(offset(month) - 1)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _count(context, taken, AppCopy.label('Taken'), AppColors.success, reduce),
              _count(
                context,
                gaps,
                AppCopy.label('Not recorded'),
                const Color(0xFF925000),
                reduce,
              ),
              _count(
                context,
                elapsed,
                AppCopy.label('Scheduled days to date'),
                const Color(0xFF374151),
                reduce,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (elapsed > 0)
            Semantics(
              label: AppCopy.text(
                'text.value1_taken_and_value2_not_recorded_2a342581',
                arguments: {
                  'value1': (taken).toString(),
                  'value2': (gaps).toString(),
                },
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: takenRatio),
                    duration: reduce ? Duration.zero : AppMotion.layout,
                    curve: AppMotion.easeOutExpo,
                    builder: (_, ratio, _) => LayoutBuilder(
                      builder: (_, barConstraints) {
                        final takenWidth =
                            barConstraints.maxWidth * ratio.clamp(0.0, 1.0);
                        return ColoredBox(
                          color: const Color(0xFFE7AE55),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: takenWidth,
                              height: 8,
                              color: AppColors.success,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          // Stationary weekday labels stay aligned while date grids glide underneath.
          weekdayHeader(),
          const SizedBox(height: 8),
          if (_window != null)
            dateCellsGrid(shown, leadingSpacers)
          else
            AnimatedContainer(
              duration: reduce ? Duration.zero : AppMotion.layout,
              curve: AppMotion.easeOutQuart,
              height: gridHeight,
              child: PageView.builder(
                key: ValueKey(maxMonth),
                controller: _pager,
                reverse: true,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: offset(minMonth) + 1,
                onPageChanged: (index) {
                  final nextMonth = pageDate(index);
                  if (!reduce) HapticFeedback.selectionClick();
                  setState(() {
                    _monthDirection = nextMonth.isBefore(month) ? -1 : 1;
                    _month = nextMonth;
                    _selected = null;
                  });
                },
                itemBuilder: (context, index) {
                  final page = pageDate(index);
                  final prefix = DateFormat('yyyy-MM-', 'en_US').format(page);
                  final entries = days
                      .where((d) => d['date'].toString().startsWith(prefix))
                      .toList();
                  final first = entries.isEmpty
                      ? page
                      : DateTime.tryParse(entries.first['date'].toString()) ??
                            page;
                  return dateCellsGrid(entries, first.weekday - 1);
                },
              ),
            ),
          AnimatedSize(
            duration: reduce ? Duration.zero : AppMotion.state,
            curve: AppMotion.easeOutQuart,
            alignment: Alignment.topCenter,
            child: selectedEntry != null
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _buildSelectedDayBanner(context, selectedEntry),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final state in labels.keys)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_icon(state), size: 15, color: _color(state)),
                    const SizedBox(width: 4),
                    Text(
                      labels[state]!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedDayBanner(
    BuildContext context,
    Map<String, dynamic> entry,
  ) {
    final dateStr = entry['date']?.toString() ?? '';
    final parsed = DateTime.tryParse(dateStr);
    final formattedDate = parsed != null
        ? DateFormat('dd MMM yyyy').format(parsed)
        : dateStr;
    final stateKey = entry['state']?.toString() ?? 'unknown';
    final stateLabel = labels[stateKey] ?? labels['unknown']!;
    final rawAmount = entry['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '');
    final doseText = (amount != null && amount > 0)
        ? '${amount.truncateToDouble() == amount ? amount.toInt() : amount} mg'
        : null;
    final color = _color(stateKey);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(_icon(stateKey), size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formattedDate,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                Text(
                  stateLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (doseText != null)
                  Text(
                    doseText,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF374151),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _count(
    BuildContext context,
    int value,
    String label,
    Color color,
    bool reduce,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value.toDouble()),
        duration: reduce ? Duration.zero : AppMotion.state,
        curve: AppMotion.easeOutExpo,
        builder: (_, animated, _) => Text(
          '${animated.round()}',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
