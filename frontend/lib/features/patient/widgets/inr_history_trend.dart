import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/motion/app_motion.dart';
import 'package:intl/intl.dart';

/// Calendar-month windows; plots individual results without averaging them.
/// Supports continuous finger-tracking scrubbing with magnetic snap to recorded
/// test dates, therapeutic status telemetry, and reduced-motion fallbacks.
class InrHistoryTrend extends StatefulWidget {
  const InrHistoryTrend({
    super.key,
    required this.history,
    this.today,
    this.targetMin,
    this.targetMax,
  });

  final List<Map<String, dynamic>> history;
  final DateTime? today;
  final double? targetMin;
  final double? targetMax;

  @override
  State<InrHistoryTrend> createState() => _InrHistoryTrendState();
}

class _InrHistoryTrendState extends State<InrHistoryTrend> {
  static const double _leftAxisReserved = 34;
  static const double _bottomAxisReserved = 44;
  static const double _chartHeight = 236;

  int _months = 1;
  String? _selected;
  bool _isScrubbing = false;
  double? _scrubPlotFraction;

  DateTime? _date(dynamic value) {
    final text = value?.toString() ?? '';
    final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:T.*)?$').firstMatch(text);
    final display = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$').firstMatch(text);
    if (iso == null && display == null) return null;
    final year = int.parse(iso?[1] ?? display![3]!);
    final month = int.parse(iso?[2] ?? display![2]!);
    final day = int.parse(iso?[3] ?? display![1]!);
    final date = DateTime.utc(year, month, day);
    return date.year == year && date.month == month && date.day == day
        ? date
        : null;
  }

  ({String label, Color color, Color bg, IconData icon}) _statusMeta(
    double value,
    bool hasValidTarget,
    Color fallback,
  ) {
    if (!hasValidTarget) {
      return (
        label: AppCopy.label('Recorded'),
        color: fallback,
        bg: fallback.withValues(alpha: 0.1),
        icon: Icons.circle,
      );
    }
    if (value < widget.targetMin!) {
      return (
        label: AppCopy.label('Below target'),
        color: const Color(0xFFB45309),
        bg: const Color(0xFFFEF3C7),
        icon: Icons.south_east_rounded,
      );
    }
    if (value > widget.targetMax!) {
      return (
        label: AppCopy.label('Above target'),
        color: const Color(0xFFB91C1C),
        bg: const Color(0xFFFEE2E2),
        icon: Icons.north_east_rounded,
      );
    }
    return (
      label: AppCopy.label('In target'),
      color: const Color(0xFF047857),
      bg: const Color(0xFFD1FAE5),
      icon: Icons.check_circle_rounded,
    );
  }

  void _openDetailsSheet(
    BuildContext context,
    ({DateTime date, double value, String key, Map<String, dynamic> entry})
    point,
    ({String label, Color color, Color bg, IconData icon}) status,
    bool hasValidTarget,
  ) {
    final notes = point.entry['notes']?.toString().trim() ?? '';
    final uploaded = point.entry['uploadedAt']?.toString();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('d MMM yyyy').format(point.date),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: const Color(0xFF6B7280),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'INR ${point.value}',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: status.bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.icon, size: 15, color: status.color),
                        const SizedBox(width: 6),
                        Text(
                          status.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: status.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hasValidTarget) ...[
                const SizedBox(height: 8),
                Text(
                  AppCopy.label('Therapeutic target: {value1} – {value2}', {'value1': (widget.targetMin!.toStringAsFixed(1)).toString(), 'value2': (widget.targetMax!.toStringAsFixed(1)).toString()}),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF4B5563),
                  ),
                ),
              ],
              if (uploaded != null &&
                  uploaded.isNotEmpty &&
                  uploaded != 'N/A') ...[
                const SizedBox(height: 4),
                Text(
                  AppCopy.label('Uploaded {value1}', {'value1': (uploaded).toString()}),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppCopy.label('Clinical notes'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notes.isEmpty ? AppCopy.label('No doctor notes for this test.') : notes,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4B5563),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final reduce = AppMotion.reduce(context);
    final now = widget.today ?? DateTime.now();
    final end = DateTime.utc(now.year, now.month, now.day);
    final start = DateTime.utc(end.year, end.month - _months + 1);
    final points =
        <
          ({
            DateTime date,
            double value,
            String key,
            Map<String, dynamic> entry,
          })
        >[];
    for (final entry in widget.history) {
      final date = _date(entry['test_date'] ?? entry['date']);
      final value = double.tryParse('${entry['inr']}');
      if (date == null ||
          value == null ||
          !value.isFinite ||
          value < 0 ||
          date.isBefore(start) ||
          date.isAfter(end)) {
        continue;
      }
      points.add((
        entry: entry,
        date: date,
        value: value,
        key: entry['id']?.toString() ?? '$date/$value',
      ));
    }
    points.sort((a, b) => a.date.compareTo(b.date));
    final span = math.max(1, end.difference(start).inDays).toDouble();
    final spots = [
      for (final p in points)
        FlSpot(p.date.difference(start).inDays.toDouble(), p.value),
    ];
    final match = points.indexWhere((p) => p.key == _selected);
    final selected = match < 0 ? points.length - 1 : match;

    void select(int i) {
      if (i < 0 || i >= points.length) return;
      if (i == selected && _selected == points[i].key) return;
      setState(() => _selected = points[i].key);
      if (!reduce) HapticFeedback.selectionClick();
    }

    final color = Theme.of(context).colorScheme.primary;
    final hasValidTarget =
        widget.targetMin != null &&
        widget.targetMax != null &&
        widget.targetMin!.isFinite &&
        widget.targetMax!.isFinite &&
        widget.targetMin! > 0 &&
        widget.targetMin! < widget.targetMax!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppCopy.text('text.inr_history_trend_463154f3'),
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: _months,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: AppCopy.text('text.inr_trend_period'),
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: 1,
              child: Text(AppCopy.text('text.inr_trend_this_month')),
            ),
            DropdownMenuItem(
              value: 6,
              child: Text(AppCopy.text('text.inr_trend_six_months')),
            ),
            DropdownMenuItem(
              value: 12,
              child: Text(AppCopy.text('text.inr_trend_year')),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _months = value;
                _selected = null;
                _isScrubbing = false;
                _scrubPlotFraction = null;
              });
            }
          },
        ),
        const SizedBox(height: 12),
        Text(
          AppCopy.text(
            'text.inr_trend_range',
            arguments: {
              'start': DateFormat('d MMM yyyy').format(start),
              'end': DateFormat('d MMM yyyy').format(end),
              'count': '${points.length}',
            },
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        if (points.isEmpty)
          SizedBox(
            height: 180,
            child: Center(child: Text(AppCopy.text('text.inr_trend_empty'))),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final plotWidth = math.max(
                1.0,
                constraints.maxWidth - _leftAxisReserved,
              );
              final interval = math
                  .max(1, (span / (constraints.maxWidth < 500 ? 3 : 5)).ceil())
                  .toDouble();
              final maxPointY = points.map((p) => p.value).reduce(math.max);
              final maxTargetY = hasValidTarget ? widget.targetMax! : 0.0;
              final maxY = math
                  .max(5, (math.max(maxPointY, maxTargetY) + 1).ceil())
                  .toDouble();
              final yInterval = math.max(1, (maxY / 5).ceil()).toDouble();

              final activePoint = points[selected];
              final activeSpot = spots[selected];
              final status = _statusMeta(
                activePoint.value,
                hasValidTarget,
                color,
              );
              final activeXFraction = (activeSpot.x / span).clamp(0.0, 1.0);
              final activeYFraction = (activeSpot.y / maxY).clamp(0.0, 1.0);

              void updateScrub(double dx, {required bool dragging}) {
                final fraction = ((dx - _leftAxisReserved) / plotWidth).clamp(
                  0.0,
                  1.0,
                );
                final day = fraction * span;
                var nearest = 0;
                for (var i = 1; i < spots.length; i++) {
                  if ((spots[i].x - day).abs() <
                      (spots[nearest].x - day).abs()) {
                    nearest = i;
                  }
                }
                final changed = nearest != selected;
                setState(() {
                  _isScrubbing = dragging;
                  _scrubPlotFraction = dragging ? fraction : null;
                  _selected = points[nearest].key;
                });
                if (changed && !reduce) HapticFeedback.selectionClick();
              }

              void endScrub() {
                if (!_isScrubbing && _scrubPlotFraction == null) return;
                setState(() {
                  _isScrubbing = false;
                  _scrubPlotFraction = null;
                });
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedContainer(
                    duration: reduce ? Duration.zero : AppMotion.state,
                    curve: AppMotion.easeOutExpo,
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    decoration: BoxDecoration(
                      color: _isScrubbing
                          ? color.withValues(alpha: 0.06)
                          : const Color(0xFFF8F7FC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isScrubbing
                            ? color.withValues(alpha: 0.35)
                            : const Color(0xFFEAE7F5),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                label:
                                    "${DateFormat('d MMM yyyy').format(activePoint.date)}, INR ${activePoint.value}, ${status.label}",
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          'INR ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF6B7280),
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                        TweenAnimationBuilder<double>(
                                          tween: Tween<double>(
                                            end: activePoint.value,
                                          ),
                                          duration: reduce
                                              ? Duration.zero
                                              : AppMotion.instant,
                                          curve: AppMotion.easeOutQuart,
                                          builder: (_, val, _) => Text(
                                            val.toStringAsFixed(1),
                                            style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF111827),
                                              height: 1.0,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    AnimatedContainer(
                                      duration: reduce
                                          ? Duration.zero
                                          : AppMotion.state,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: status.bg,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            status.icon,
                                            size: 12,
                                            color: status.color,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            status.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: status.color,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    padding: EdgeInsets.zero,
                                    tooltip: AppCopy.label('Previous test'),
                                    onPressed: selected > 0
                                        ? () => select(selected - 1)
                                        : null,
                                    icon: const Icon(
                                      Icons.chevron_left,
                                      size: 20,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 18,
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    padding: EdgeInsets.zero,
                                    tooltip: AppCopy.label('Next test'),
                                    onPressed: selected < points.length - 1
                                        ? () => select(selected + 1)
                                        : null,
                                    icon: const Icon(
                                      Icons.chevron_right,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                DateFormat(
                                  'd MMM yyyy',
                                ).format(activePoint.date),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => _openDetailsSheet(
                                context,
                                activePoint,
                                status,
                                hasValidTarget,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: color.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.description_outlined,
                                      size: 14,
                                      color: color,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      AppCopy.label('Test details'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (e) =>
                        updateScrub(e.localPosition.dx, dragging: false),
                    onHorizontalDragStart: (e) =>
                        updateScrub(e.localPosition.dx, dragging: true),
                    onHorizontalDragUpdate: (e) =>
                        updateScrub(e.localPosition.dx, dragging: true),
                    onHorizontalDragEnd: (_) => endScrub(),
                    onHorizontalDragCancel: endScrub,
                    child: SizedBox(
                      height: _chartHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: LineChart(
                                LineChartData(
                                  minX: 0,
                                  maxX: span,
                                  minY: 0,
                                  maxY: maxY,
                                  gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (_) => FlLine(
                                      color: const Color(0xFFE5E7EB),
                                      strokeWidth: 1,
                                    ),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  rangeAnnotations: hasValidTarget
                                      ? RangeAnnotations(
                                          horizontalRangeAnnotations: [
                                            HorizontalRangeAnnotation(
                                              y1: widget.targetMin!,
                                              y2: widget.targetMax!,
                                              color: const Color(
                                                0xFF10B981,
                                              ).withValues(alpha: 0.13),
                                            ),
                                          ],
                                        )
                                      : const RangeAnnotations(),
                                  extraLinesData: ExtraLinesData(
                                    horizontalLines: hasValidTarget
                                        ? [
                                            HorizontalLine(
                                              y: widget.targetMin!,
                                              color: const Color(
                                                0xFF059669,
                                              ).withValues(alpha: 0.55),
                                              strokeWidth: 1,
                                              dashArray: [4, 4],
                                            ),
                                            HorizontalLine(
                                              y: widget.targetMax!,
                                              color: const Color(
                                                0xFF059669,
                                              ).withValues(alpha: 0.55),
                                              strokeWidth: 1,
                                              dashArray: [4, 4],
                                            ),
                                          ]
                                        : const [],
                                  ),
                                  titlesData: FlTitlesData(
                                    topTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: _leftAxisReserved,
                                        interval: yInterval,
                                        getTitlesWidget: (value, meta) => Text(
                                          value.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: Color(0xFF6B7280),
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        interval: interval,
                                        reservedSize: _bottomAxisReserved,
                                        getTitlesWidget: (value, meta) {
                                          if (value != meta.max &&
                                              (meta.max - value).abs() <
                                                  interval * 0.5) {
                                            return const SizedBox.shrink();
                                          }
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              DateFormat(
                                                _months == 1
                                                    ? 'd MMM'
                                                    : 'd MMM\nyy',
                                              ).format(
                                                start.add(
                                                  Duration(days: value.round()),
                                                ),
                                              ),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Color(0xFF6B7280),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  lineTouchData: const LineTouchData(
                                    enabled: false,
                                  ),
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots: spots,
                                      isCurved: false,
                                      color: color,
                                      barWidth: 2.75,
                                      dotData: FlDotData(
                                        show: true,
                                        getDotPainter:
                                            (spot, percent, bar, i) =>
                                                FlDotCirclePainter(
                                                  radius: i == selected
                                                      ? 4.5
                                                      : 3,
                                                  color: i == selected
                                                      ? status.color
                                                      : color,
                                                  strokeWidth: 1.5,
                                                  strokeColor: Colors.white,
                                                ),
                                      ),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            color.withValues(alpha: 0.16),
                                            color.withValues(alpha: 0.01),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                duration: Duration.zero,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: TweenAnimationBuilder<Offset>(
                                tween: Tween<Offset>(
                                  end: Offset(activeXFraction, activeYFraction),
                                ),
                                duration: reduce
                                    ? Duration.zero
                                    : const Duration(milliseconds: 160),
                                curve: AppMotion.easeOutExpo,
                                builder: (_, animatedSpot, _) => CustomPaint(
                                  painter: _InrScrubOverlayPainter(
                                    leftInset: _leftAxisReserved,
                                    bottomInset: _bottomAxisReserved,
                                    snappedFractionX: animatedSpot.dx,
                                    snappedFractionY: animatedSpot.dy,
                                    fingerFractionX: _scrubPlotFraction,
                                    isScrubbing: _isScrubbing,
                                    accentColor: status.color,
                                    calloutText:
                                        '${DateFormat('d MMM').format(activePoint.date)} · ${activePoint.value.toStringAsFixed(1)}',
                                    fontFamily: DefaultTextStyle.of(
                                      context,
                                    ).style.fontFamily,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _InrScrubOverlayPainter extends CustomPainter {
  const _InrScrubOverlayPainter({
    required this.leftInset,
    required this.bottomInset,
    required this.snappedFractionX,
    required this.snappedFractionY,
    required this.fingerFractionX,
    required this.isScrubbing,
    required this.accentColor,
    required this.calloutText,
    this.fontFamily,
  });

  final double leftInset;
  final double bottomInset;
  final double snappedFractionX;
  final double snappedFractionY;
  final double? fingerFractionX;
  final bool isScrubbing;
  final Color accentColor;
  final String calloutText;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final plotW = math.max(1.0, size.width - leftInset);
    final plotH = math.max(1.0, size.height - bottomInset);
    final snappedX = leftInset + plotW * snappedFractionX;
    final snappedY = plotH * (1.0 - snappedFractionY);

    // Continuous finger tracking hairline while actively dragging.
    if (isScrubbing && fingerFractionX != null) {
      final fingerX = leftInset + plotW * fingerFractionX!;
      final fingerPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withValues(alpha: 0.05),
            accentColor.withValues(alpha: 0.28),
            accentColor.withValues(alpha: 0.05),
          ],
        ).createShader(Rect.fromLTWH(fingerX, 0, 1.5, plotH))
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(fingerX, 4), Offset(fingerX, plotH), fingerPaint);
    }

    // Dashed vertical anchor line locked onto the selected recorded test point.
    final dashPaint = Paint()
      ..color = accentColor.withValues(alpha: isScrubbing ? 0.55 : 0.35)
      ..strokeWidth = 1.4;
    const dash = 4.0;
    const gap = 4.0;
    for (double y = snappedY + 10; y < plotH; y += dash + gap) {
      canvas.drawLine(
        Offset(snappedX, y),
        Offset(snappedX, math.min(y + dash, plotH)),
        dashPaint,
      );
    }

    // Magnetic glow halo + crisp ring reticle around the active point.
    canvas.drawCircle(
      Offset(snappedX, snappedY),
      isScrubbing ? 15 : 11,
      Paint()..color = accentColor.withValues(alpha: isScrubbing ? 0.22 : 0.14),
    );
    canvas.drawCircle(
      Offset(snappedX, snappedY),
      isScrubbing ? 7.5 : 6.0,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(snappedX, snappedY),
      isScrubbing ? 5.2 : 4.2,
      Paint()..color = accentColor,
    );

    // Compact floating callout bubble while scrubbing, clamped inside plot bounds.
    if (isScrubbing) {
      final tp = TextPainter(
        text: TextSpan(
          text: calloutText,
          style: TextStyle(
            color: Colors.white,
            fontFamily: fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();

      final bubbleW = tp.width + 18;
      final bubbleH = tp.height + 10;
      final cx = snappedX.clamp(
        leftInset + bubbleW / 2 + 2,
        size.width - bubbleW / 2 - 2,
      );
      final cy = math.max(bubbleH / 2 + 2, snappedY - 26);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: bubbleW,
          height: bubbleH,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        rect.shift(const Offset(0, 2)),
        Paint()..color = Colors.black.withValues(alpha: 0.16),
      );
      canvas.drawRRect(rect, Paint()..color = const Color(0xFF1F2937));
      tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _InrScrubOverlayPainter old) =>
      old.snappedFractionX != snappedFractionX ||
      old.snappedFractionY != snappedFractionY ||
      old.fingerFractionX != fingerFractionX ||
      old.isScrubbing != isScrubbing ||
      old.accentColor != accentColor ||
      old.calloutText != calloutText ||
      old.fontFamily != fontFamily;
}
