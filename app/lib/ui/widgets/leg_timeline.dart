import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'status_chip.dart';
import 'timeline.dart';

/// Một chặng tàu trên dòng thời gian: ga lên → (tuyến, hướng, thông báo, trạm giữa) → ga xuống.
/// Hỗ trợ hiển thị tiến trình thực tế (đã qua / đang chạy + chấm live / sắp tới)
/// và nối mượt với đoạn chấm tròn đổi tàu trước/sau.
class LegTimeline extends StatefulWidget {
  const LegTimeline({
    super.key,
    required this.leg,
    this.now,
    this.hasPrevTransfer = false,
    this.hasNextTransfer = false,
    this.prevConnectorPassed = false,
    this.nextConnectorPassed = false,
  });

  final Leg leg;
  final DateTime? now;
  final bool hasPrevTransfer;
  final bool hasNextTransfer;
  final bool prevConnectorPassed;
  final bool nextConnectorPassed;

  @override
  State<LegTimeline> createState() => _LegTimelineState();
}

class _LegTimelineState extends State<LegTimeline> {
  static const _passedColor = AppColors.primary;
  static const _upcomingRailColor = Color(0xFFCBD5E1);
  static const _upcomingNodeColor = AppColors.outline;

  bool _showStops = false;

  Color _connectorColor(bool passed) =>
      passed ? _passedColor.withValues(alpha: 0.55) : AppColors.outline.withValues(alpha: 0.55);

  List<DateTime> _resolveMilestones(Leg leg, DateTime dep, DateTime arr) {
    final totalMs = arr.difference(dep).inMilliseconds;
    final n = leg.stops.length;
    final milestones = <DateTime>[dep];
    for (var i = 0; i < n; i++) {
      final candidate = effectiveTimePoint(leg.stops[i].time);
      final fallback = dep.add(Duration(milliseconds: (totalMs * (i + 1) / (n + 1)).round()));
      var t = candidate ?? fallback;
      if (t.isBefore(milestones.last)) t = milestones.last;
      if (t.isAfter(arr)) t = arr;
      milestones.add(t);
    }
    milestones.add(arr);
    return milestones;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final leg = widget.leg;
    final now = (widget.now ?? DateTime.now()).toUtc();
    final legProgress = LegProgress.compute(leg, now);

    final isCompleted = legProgress.phase == LegProgressPhase.completed;
    final isInProgress = legProgress.phase == LegProgressPhase.inProgress;

    final startNodeColor = (isCompleted || isInProgress) ? _passedColor : _upcomingNodeColor;
    final endNodeColor = isCompleted ? _passedColor : _upcomingNodeColor;
    final defaultRailColor = isCompleted ? _passedColor : _upcomingRailColor;

    // Tính vị trí chặng con khi tàu đang chạy và danh sách trạm dừng đang mở.
    int? activeSeg;
    double segFraction = 0.0;
    if (isInProgress && _showStops && leg.stops.isNotEmpty) {
      final dep = effectiveTimePoint(leg.from.time);
      final arr = effectiveTimePoint(leg.to.time);
      if (dep != null && arr != null && arr.isAfter(dep)) {
        final milestones = _resolveMilestones(leg, dep, arr);
        var seg = 0;
        while (seg < leg.stops.length && !now.isBefore(milestones[seg + 1])) {
          seg++;
        }
        activeSeg = seg;
        final segStart = milestones[seg];
        final segEnd = milestones[seg + 1];
        final segMs = segEnd.difference(segStart).inMilliseconds;
        segFraction = segMs > 0 ? (now.difference(segStart).inMilliseconds / segMs).clamp(0.0, 1.0) : 0.0;
      }
    }

    final bodyShowLiveOnWholeLeg = isInProgress && (!_showStops || leg.stops.isEmpty || activeSeg == null);
    final bodyShowLiveInFirstSeg = isInProgress && _showStops && activeSeg == 0;
    final bodyHasLiveDot = bodyShowLiveOnWholeLeg || bodyShowLiveInFirstSeg;
    final bodyPassedAll = isCompleted || (isInProgress && _showStops && activeSeg != null && activeSeg > 0);

    final bodyTopColor = bodyPassedAll ? _passedColor : (bodyHasLiveDot ? _passedColor : _upcomingRailColor);
    final bodyBottomColor = bodyPassedAll ? _passedColor : _upcomingRailColor;
    final bodyProgress = bodyShowLiveOnWholeLeg
        ? legProgress.fraction
        : (bodyShowLiveInFirstSeg ? segFraction : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Ga lên tàu
        TimelineRow(
          node: RailNode.start,
          nodeColor: startNodeColor,
          topColor: widget.hasPrevTransfer ? _connectorColor(widget.prevConnectorPassed) : null,
          topDotted: widget.hasPrevTransfer,
          bottomColor: (isCompleted || isInProgress) ? _passedColor : _upcomingRailColor,
          bottomGap: 10,
          time: TimelineTime(point: leg.from.time, cancelled: leg.cancelled),
          content: _StationLine(point: leg.from, showFallback: true, fallbackText: leg.trackFallbackLabel),
        ),
        // Thân chặng: thời gian đi, tuyến, hướng, thông báo, nút trạm giữa
        TimelineRow(
          topColor: bodyTopColor,
          bottomColor: bodyBottomColor,
          progress: bodyProgress,
          progressColor: bodyHasLiveDot ? _passedColor : null,
          showLiveDot: bodyHasLiveDot,
          timeAlignment: Alignment.centerRight,
          time: Semantics(
            label: durationText(leg.durationMin),
            excludeSemantics: true,
            child: Text(
              compactDurationText(leg.durationMin),
              textAlign: TextAlign.right,
              maxLines: 2,
              softWrap: true,
              style: t.bodyMedium?.copyWith(
                color: AppColors.inkMuted,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
            content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LineBadge(leg: leg),
                  if (!leg.cancelled) OccupancyBadge(level: estimateLegOccupancy(leg), compact: true),
                ],
              ),
              const SizedBox(height: 6),
              if (leg.headsign != null) Text('Hướng ${leg.headsign}', style: t.bodyLarge),
              Text(leg.displayModeLabel, style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
              if (leg.cancelled) ...[
                const SizedBox(height: 8),
                const StatusChip(
                  tone: ChipTone.danger,
                  solid: true,
                  icon: Icons.cancel,
                  text: 'Hủy chuyến (Zugausfall)',
                ),
              ],
              for (final a in leg.alerts) ...[const SizedBox(height: 10), _AlertText(text: a)],
              if (leg.stops.isNotEmpty) ...[
                const SizedBox(height: 10),
                Semantics(
                  button: true,
                  expanded: _showStops,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(Touch.min),
                      backgroundColor: AppColors.surfaceLow,
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.divider, width: 0.8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    onPressed: () => setState(() => _showStops = !_showStops),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            _showStops ? 'Ẩn các trạm dừng' : 'Xem ${leg.stops.length} trạm dừng ở giữa',
                            style: t.labelMedium?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: _showStops ? 0.5 : 0.0,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          child: const Icon(Icons.expand_more, size: 22, color: AppColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_showStops)
          for (var i = 0; i < leg.stops.length; i++)
            _buildStopRow(
              context: context,
              stop: leg.stops[i],
              index: i,
              isCompleted: isCompleted,
              activeSeg: activeSeg,
              segFraction: segFraction,
              defaultRailColor: defaultRailColor,
            ),
        // Ga xuống tàu
        TimelineRow(
          node: RailNode.end,
          nodeColor: endNodeColor,
          topColor: isCompleted ? _passedColor : _upcomingRailColor,
          bottomColor: widget.hasNextTransfer ? _connectorColor(widget.nextConnectorPassed) : null,
          bottomDotted: widget.hasNextTransfer,
          bottomGap: widget.hasNextTransfer ? 4 : 14,
          time: TimelineTime(point: leg.to.time, cancelled: leg.cancelled),
          content: _StationLine(point: leg.to),
        ),
      ],
    );
  }

  Widget _buildStopRow({
    required BuildContext context,
    required StopPoint stop,
    required int index,
    required bool isCompleted,
    required int? activeSeg,
    required double segFraction,
    required Color defaultRailColor,
  }) {
    final t = Theme.of(context).textTheme;
    final passed = isCompleted || (activeSeg != null && index < activeSeg);
    final isNext = activeSeg != null && index == activeSeg;
    final hasLiveDotBelow = activeSeg != null && index + 1 == activeSeg;
    final passedBelow = isCompleted || (activeSeg != null && index + 1 < activeSeg);

    final topColor = passed ? _passedColor : defaultRailColor;
    final bottomColor = passedBelow ? _passedColor : _upcomingRailColor;
    final nodeColor = (passed || isNext) ? _passedColor : _upcomingNodeColor;

    return TimelineRow(
      node: RailNode.stop,
      nodeColor: nodeColor,
      topColor: topColor,
      bottomColor: bottomColor,
      progress: hasLiveDotBelow ? segFraction : null,
      progressColor: hasLiveDotBelow ? _passedColor : null,
      showLiveDot: hasLiveDotBelow,
      bottomGap: 10,
      time: TimelineTime(point: stop.time),
      content: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(
            stop.cancelled ? '${stop.name} – không dừng (Halt entfällt)' : stop.name,
            style: t.bodyLarge?.copyWith(
              color: stop.cancelled ? AppColors.danger : (passed ? AppColors.inkMuted : AppColors.ink),
              fontWeight: isNext ? FontWeight.w700 : null,
            ),
          ),
          if (isNext && !stop.cancelled)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: Text(
                'Trạm kế tiếp',
                style: t.labelSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tên ga (đậm) với ô đường ray ở bên phải; tên dài thì ô đường ray xuống dòng, không cắt chữ.
class _StationLine extends StatelessWidget {
  const _StationLine({required this.point, this.showFallback = false, this.fallbackText});
  final StopPoint point;
  final bool showFallback;
  final String? fallbackText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            Text(point.name, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            TrackBadge(point: point, showFallback: showFallback, fallbackText: fallbackText),
          ],
        ),
        if (point.time.isDelayed) ...[
          const SizedBox(height: 4),
          Text(
            'Trễ ${point.time.delayMin} phút (Verspätung)',
            style: t.bodyMedium?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}

/// Thông báo của hãng vận tải (thường bằng tiếng Đức): chữ đỏ sẫm kèm biểu tượng.
class _AlertText extends StatelessWidget {
  const _AlertText({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error, color: AppColors.danger, size: iconSize(context, 24)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Thông báo của hãng tàu (tiếng Đức):',
                  style: t.bodyMedium?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w800),
                ),
                Text(text, style: t.bodyMedium?.copyWith(color: AppColors.danger)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip báo đổi đường ray (Gleiswechsel).
Widget trackChangeChip(StopPoint p) =>
    StatusChip(tone: ChipTone.change, text: 'Đổi đường ray: ${p.track} thay vì ${p.plannedTrack} (Gleiswechsel)');
