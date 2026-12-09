import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/line_style.dart';

String _shortDuration(int minutes) {
  if (minutes < 60) return '${minutes}p';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '${h}g' : '${h}g${m}p';
}

double _departureSortValue(Journey j, int originalIndex) {
  final dt = j.departure.actual ?? j.departure.planned;
  if (dt != null) return dt.millisecondsSinceEpoch.toDouble();
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(j.departure.actualText.trim());
  if (match != null) {
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    return (h * 60 + m).toDouble();
  }
  return originalIndex.toDouble();
}

int _compareByDeparture(Journey a, Journey b, Map<Journey, int> indexMap) {
  final ia = indexMap[a] ?? 0;
  final ib = indexMap[b] ?? 0;
  final da = _departureSortValue(a, ia);
  final db = _departureSortValue(b, ib);
  final byTime = da.compareTo(db);
  if (byTime != 0) return byTime;
  final byText = a.departure.actualText.compareTo(b.departure.actualText);
  if (byText != 0) return byText;
  return ia.compareTo(ib);
}

double _normalize(double value, double min, double max) =>
    max <= min ? 0.0 : ((value - min) / (max - min)).clamp(0.0, 1.0);

/// Chọn lọc tối đa [limit] chuyến tiêu biểu nhất theo 3 tiêu chí cân bằng:
/// gần giờ xuất phát nhất, tổng thời gian ngắn nhất, và ít lần đổi tàu nhất.
/// Danh sách trả về được sắp xếp theo giờ khởi hành tăng dần.
List<Journey> selectTopRecommendedJourneys(List<Journey> journeys, {int limit = 5}) {
  if (journeys.isEmpty) return const [];
  final indexMap = Map<Journey, int>.identity();
  for (var i = 0; i < journeys.length; i++) {
    indexMap[journeys[i]] = i;
  }

  if (journeys.length <= limit) {
    return List<Journey>.from(journeys)..sort((a, b) => _compareByDeparture(a, b, indexMap));
  }

  final active = journeys.where((j) => j.status != JourneyStatus.cancelled).toList();
  final pool = active.isNotEmpty ? active : journeys;

  final depValues = [for (final j in pool) _departureSortValue(j, indexMap[j]!)];
  final minDep = depValues.reduce(math.min);
  final maxDep = depValues.reduce(math.max);

  final durValues = [for (final j in pool) j.durationMin.toDouble()];
  final minDur = durValues.reduce(math.min);
  final maxDur = durValues.reduce(math.max);

  final trValues = [for (final j in pool) j.transfersCount.toDouble()];
  final minTr = trValues.reduce(math.min);
  final maxTr = trValues.reduce(math.max);

  double scoreOf(Journey j) {
    final idx = indexMap[j] ?? 0;
    final depNorm = _normalize(_departureSortValue(j, idx), minDep, maxDep);
    final durNorm = _normalize(j.durationMin.toDouble(), minDur, maxDur);
    final trNorm = _normalize(j.transfersCount.toDouble(), minTr, maxTr);
    var score = 0.40 * durNorm + 0.30 * trNorm + 0.30 * depNorm;
    if (j.tightTransfer || j.status == JourneyStatus.missedTransfer) score += 0.5;
    if (j.status == JourneyStatus.cancelled) score += 10.0;
    return score;
  }

  final ranked = List<Journey>.from(journeys)
    ..sort((a, b) {
      final byScore = scoreOf(a).compareTo(scoreOf(b));
      if (byScore != 0) return byScore;
      final byTime = _compareByDeparture(a, b, indexMap);
      if (byTime != 0) return byTime;
      final byDur = a.durationMin.compareTo(b.durationMin);
      if (byDur != 0) return byDur;
      return a.transfersCount.compareTo(b.transfersCount);
    });

  final selected = ranked.take(limit).toList()
    ..sort((a, b) => _compareByDeparture(a, b, indexMap));
  return selected;
}

/// Biểu đồ thanh ngang so sánh trực quan tổng thời gian và cấu trúc từng chuyến tàu.
/// Mặc định thu gọn tối đa 5 chuyến ưu tiên nhất (xếp theo giờ khởi hành), có nút mở rộng xem tất cả.
class JourneyComparisonChart extends StatefulWidget {
  const JourneyComparisonChart({
    super.key,
    required this.journeys,
    required this.onSelectJourney,
  });

  static const int maxCollapsedCount = 5;

  final List<Journey> journeys;
  final ValueChanged<Journey> onSelectJourney;

  @override
  State<JourneyComparisonChart> createState() => _JourneyComparisonChartState();
}

class _JourneyComparisonChartState extends State<JourneyComparisonChart> {
  bool _expanded = false;

  @override
  void didUpdateWidget(JourneyComparisonChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final prevFirstId = oldWidget.journeys.isEmpty ? null : oldWidget.journeys.first.id;
    final nextFirstId = widget.journeys.isEmpty ? null : widget.journeys.first.id;
    if (prevFirstId != nextFirstId || widget.journeys.length <= JourneyComparisonChart.maxCollapsedCount) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final journeys = widget.journeys;
    if (journeys.length < 2) return const SizedBox.shrink();

    final t = Theme.of(context).textTheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reducedMotion ? Duration.zero : const Duration(milliseconds: 220);

    final indexMap = Map<Journey, int>.identity();
    for (var i = 0; i < journeys.length; i++) {
      indexMap[journeys[i]] = i;
    }
    final allSorted = List<Journey>.from(journeys)..sort((a, b) => _compareByDeparture(a, b, indexMap));
    final hasOverflow = journeys.length > JourneyComparisonChart.maxCollapsedCount;
    final visibleJourneys = _expanded || !hasOverflow
        ? allSorted
        : selectTopRecommendedJourneys(journeys, limit: JourneyComparisonChart.maxCollapsedCount);

    final activeVisible = visibleJourneys
        .where((j) => j.status != JourneyStatus.cancelled && j.durationMin > 0)
        .toList();
    final minDuration = activeVisible.isEmpty ? 0 : activeVisible.map((j) => j.durationMin).reduce(math.min);
    final minTransfers = activeVisible.isEmpty ? 0 : activeVisible.map((j) => j.transfersCount).reduce(math.min);
    final maxTransfers = activeVisible.isEmpty ? 0 : activeVisible.map((j) => j.transfersCount).reduce(math.max);
    final maxDuration = math.max(1, journeys.map((j) => j.durationMin).reduce(math.max));
    final hiddenCount = journeys.length - JourneyComparisonChart.maxCollapsedCount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bar_chart_rounded, size: iconSize(context, 20), color: AppColors.primary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        hasOverflow && !_expanded ? 'SO SÁNH THỜI GIAN · TOP 5' : 'SO SÁNH THỜI GIAN',
                        style: t.labelSmall?.copyWith(color: AppColors.inkMuted, letterSpacing: 0.6),
                      ),
                    ),
                  ],
                ),
                if (minDuration > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.okSoft,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                    child: Text(
                      'Nhanh nhất: ${_shortDuration(minDuration)}',
                      style: t.bodySmall?.copyWith(color: AppColors.ok, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedSize(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < visibleJourneys.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final j = visibleJourneys[i];
                        final active = j.status != JourneyStatus.cancelled;
                        final isFastest = minDuration > 0 && active && j.durationMin == minDuration;
                        final isFewestTransfers = !isFastest &&
                            active &&
                            minTransfers < maxTransfers &&
                            j.transfersCount == minTransfers;
                        return _ComparisonBarRow(
                          journey: j,
                          maxDurationMin: maxDuration,
                          isFastest: isFastest,
                          isFewestTransfers: isFewestTransfers,
                          onTap: () => widget.onSelectJourney(j),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (hasOverflow) ...[
              const SizedBox(height: 12),
              Semantics(
                button: true,
                expanded: _expanded,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(Touch.min),
                    backgroundColor: AppColors.surfaceLow,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.divider, width: 0.8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _expanded ? 'Thu gọn' : 'Xem thêm $hiddenCount chuyến khác',
                          style: t.labelMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0.0,
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        child: Icon(Icons.expand_more, size: iconSize(context, 20), color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ComparisonBarRow extends StatelessWidget {
  const _ComparisonBarRow({
    required this.journey,
    required this.maxDurationMin,
    required this.isFastest,
    required this.isFewestTransfers,
    required this.onTap,
  });

  final Journey journey;
  final int maxDurationMin;
  final bool isFastest;
  final bool isFewestTransfers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = journey;
    final cancelled = j.status == JourneyStatus.cancelled;
    final delayed = !cancelled && j.departure.isDelayed;
    final ratio = (j.durationMin / maxDurationMin).clamp(0.16, 1.0);
    final transferShort = j.transfersCount == 0 ? 'Thẳng' : '${j.transfersCount} đổi';
    final scale = MediaQuery.textScalerOf(context).scale(1);

    final timeWidget = Text(
      j.departure.actualText,
      style: t.labelLarge?.copyWith(
        color: cancelled || delayed ? AppColors.danger : AppColors.ink,
        decoration: cancelled ? TextDecoration.lineThrough : null,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final Color metaColor = cancelled
        ? AppColors.danger
        : isFastest
        ? AppColors.ok
        : isFewestTransfers
        ? AppColors.primary
        : AppColors.inkMuted;

    final metaWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFastest)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(Icons.bolt, size: iconSize(context, 16), color: AppColors.ok),
          )
        else if (isFewestTransfers)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(Icons.star_rounded, size: iconSize(context, 16), color: AppColors.primary),
          ),
        Flexible(
          child: Text(
            cancelled ? 'Đã hủy' : '${_shortDuration(j.durationMin)} · $transferShort',
            style: t.bodySmall?.copyWith(
              color: metaColor,
              fontWeight: isFastest || isFewestTransfers || cancelled ? FontWeight.w700 : FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );

    final barWidget = LayoutBuilder(
      builder: (context, box) {
        final barWidth = math.max(16.0, box.maxWidth * ratio);
        return Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: barWidth,
            height: 12,
            child: CustomPaint(
              painter: _JourneySegmentsPainter(
                legs: j.legs,
                cancelled: cancelled,
              ),
            ),
          ),
        );
      },
    );

    final rowBg = isFastest
        ? AppColors.okSoft.withValues(alpha: 0.72)
        : isFewestTransfers
        ? AppColors.primarySoft.withValues(alpha: 0.72)
        : AppColors.surfaceLow;

    return Semantics(
      button: true,
      label:
          'Chuyến ${j.departure.actualText}, ${durationText(j.durationMin)}, '
          '${transfersText(j.transfersCount)}. Bấm để xem chi tiết.',
      excludeSemantics: true,
      child: Material(
        color: rowBg,
        borderRadius: BorderRadius.circular(Radii.chip),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.chip),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Khi chữ quá lớn hoặc màn hình hẹp, xếp thời gian & thông số lên dòng trên để thanh không bị bóp.
                  final stacked = scale > 1.25 || constraints.maxWidth < 330;
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [timeWidget, metaWidget],
                        ),
                        const SizedBox(height: 6),
                        barWidget,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      timeWidget,
                      const SizedBox(width: 10),
                      Expanded(child: barWidget),
                      const SizedBox(width: 10),
                      metaWidget,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JourneySegmentsPainter extends CustomPainter {
  _JourneySegmentsPainter({required this.legs, required this.cancelled});

  final List<Leg> legs;
  final bool cancelled;

  @override
  void paint(Canvas canvas, Size size) {
    final trackRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    if (cancelled) {
      canvas.drawRRect(trackRect, Paint()..color = AppColors.danger.withValues(alpha: 0.35));
      return;
    }

    final parts = legs.where((l) => l.durationMin > 0).toList();
    if (parts.isEmpty) {
      canvas.drawRRect(trackRect, Paint()..color = AppColors.primary);
      return;
    }

    final total = math.max(1, parts.fold<int>(0, (sum, l) => sum + l.durationMin));
    canvas.save();
    canvas.clipRRect(trackRect);

    var x = 0.0;
    const gap = 2.0;
    final usableWidth = math.max(1.0, size.width - gap * math.max(0, parts.length - 1));
    for (var i = 0; i < parts.length; i++) {
      final leg = parts[i];
      final w = i == parts.length - 1 ? size.width - x : usableWidth * leg.durationMin / total;
      final rect = Rect.fromLTWH(x, 0, math.max(2.0, w), size.height);
      if (leg.isWalk) {
        canvas.drawRect(rect, Paint()..color = AppColors.outline.withValues(alpha: 0.55));
      } else {
        final s = lineStyleFor(leg);
        canvas.drawRect(rect, Paint()..color = s.background);
        if (s.border != null) {
          canvas.drawRect(
            rect.deflate(0.4),
            Paint()
              ..color = s.border!
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8,
          );
        }
      }
      x += w + gap;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_JourneySegmentsPainter old) => old.legs != legs || old.cancelled != cancelled;
}

/// Biểu đồ phân bổ thời gian trong một chuyến: Trên tàu / Chờ đổi tàu / Đi bộ.
class JourneyBreakdownChart extends StatelessWidget {
  const JourneyBreakdownChart({super.key, required this.journey});

  final Journey journey;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final transitMin = journey.transitLegs.fold<int>(0, (sum, l) => sum + math.max(0, l.durationMin));
    final walkMin = journey.legs.where((l) => l.isWalk).fold<int>(0, (sum, l) => sum + math.max(0, l.durationMin));
    final total = math.max(journey.durationMin, transitMin + walkMin);
    final waitMin = math.max(0, total - transitMin - walkMin);

    if (total <= 0) return const SizedBox.shrink();

    final segments = <({String label, int minutes, Color color})>[
      if (transitMin > 0) (label: 'Trên tàu', minutes: transitMin, color: AppColors.primary),
      if (waitMin > 0) (label: 'Chờ đổi tàu', minutes: waitMin, color: AppColors.change),
      if (walkMin > 0) (label: 'Đi bộ', minutes: walkMin, color: AppColors.outline),
    ];

    if (segments.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'PHÂN BỔ THỜI GIAN',
          style: t.labelSmall?.copyWith(color: AppColors.inkMuted, letterSpacing: 0.6),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 12,
          child: CustomPaint(
            painter: _BreakdownPainter(segments: segments, total: total),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final seg in segments)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: seg.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${seg.label}: ${_shortDuration(seg.minutes)}',
                      style: t.bodySmall?.copyWith(color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _BreakdownPainter extends CustomPainter {
  _BreakdownPainter({required this.segments, required this.total});

  final List<({String label, int minutes, Color color})> segments;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final clip = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.save();
    canvas.clipRRect(clip);

    const gap = 2.5;
    final usableWidth = math.max(1.0, size.width - gap * math.max(0, segments.length - 1));
    var x = 0.0;
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final w = i == segments.length - 1 ? size.width - x : usableWidth * seg.minutes / total;
      canvas.drawRect(Rect.fromLTWH(x, 0, math.max(3.0, w), size.height), Paint()..color = seg.color);
      x += w + gap;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BreakdownPainter old) => old.total != total || old.segments.length != segments.length;
}

/// Thước đo trực quan độ an toàn của thời gian đổi tàu (dưới 5 phút, 5–9 phút, từ 10 phút).
class TransferSafetyBar extends StatelessWidget {
  const TransferSafetyBar({super.key, required this.transfer});

  final Transfer transfer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final mins = math.max(0, transfer.minutes);
    final fraction = (mins / 15).clamp(0.1, 1.0);
    final (Color color, String label) = transfer.missed || mins < 5
        ? (AppColors.danger, 'Rất gấp')
        : mins < 10
        ? (AppColors.warn, 'Vừa đủ')
        : (AppColors.ok, 'Thoải mái');

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              color: AppColors.divider,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: t.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
