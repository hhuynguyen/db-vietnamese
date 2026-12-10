import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/walking_map.dart';
import '../../domain/models/journey.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/line_style.dart';

/// Giai đoạn tiến trình thực tế của một chặng tàu.
enum LegProgressPhase { upcoming, inProgress, completed }

/// Thời gian hiệu lực của một mốc giờ (ưu tiên giờ thực tế/dự kiến, fallback về giờ kế hoạch).
DateTime? effectiveTimePoint(TimePoint tp) => (tp.actual ?? tp.planned)?.toUtc();

/// Kết quả tính tỷ lệ hoàn thành theo thời gian thực cho một chặng.
class LegProgress {
  const LegProgress(this.phase, this.fraction);

  final LegProgressPhase phase;
  final double fraction;

  static LegProgress compute(Leg leg, DateTime now) {
    if (leg.cancelled) return const LegProgress(LegProgressPhase.upcoming, 0.0);
    final dep = effectiveTimePoint(leg.from.time);
    final arr = effectiveTimePoint(leg.to.time);
    if (dep == null || arr == null || !arr.isAfter(dep)) {
      return const LegProgress(LegProgressPhase.upcoming, 0.0);
    }
    final t = now.toUtc();
    if (!t.isBefore(arr)) return const LegProgress(LegProgressPhase.completed, 1.0);
    if (t.isBefore(dep)) return const LegProgress(LegProgressPhase.upcoming, 0.0);
    final totalMs = arr.difference(dep).inMilliseconds;
    final elapsedMs = t.difference(dep).inMilliseconds;
    return LegProgress(LegProgressPhase.inProgress, (elapsedMs / totalMs).clamp(0.0, 1.0));
  }
}

/// Kiểu điểm trên đường nối: ga lên tàu (vòng tròn), ga xuống (chấm đặc), trạm giữa (chấm nhỏ).
enum RailNode { none, start, end, stop }

/// Một hàng của dòng thời gian: cột giờ | đường nối | nội dung.
/// Cột giờ rộng theo cỡ chữ để "21:44" không bị ngắt dòng khi chữ rất lớn.
class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    this.time,
    this.timeAlignment = Alignment.topRight,
    required this.content,
    this.topColor,
    this.bottomColor,
    this.nodeColor,
    this.node = RailNode.none,
    this.dashed = false,
    this.topDotted = false,
    this.bottomDotted = false,
    this.progress,
    this.progressColor,
    this.showLiveDot = false,
    this.bottomGap = 14,
  });

  final Widget? time;
  final AlignmentGeometry timeAlignment;
  final Widget content;
  final Color? topColor;
  final Color? bottomColor;
  final Color? nodeColor;
  final RailNode node;
  final bool dashed;
  final bool topDotted;
  final bool bottomDotted;
  final double? progress;
  final Color? progressColor;
  final bool showLiveDot;
  final double bottomGap;

  static double timeWidth(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(18) * 3.1 + 12;
    return scaled.clamp(76.0, 128.0);
  }

  @override
  Widget build(BuildContext context) {
    // Điểm tròn nằm ngang dòng chữ đầu tiên.
    final nodeY = MediaQuery.textScalerOf(context).scale(20) * 1.3 / 2;
    final startY = node == RailNode.none ? 0.0 : nodeY;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: timeWidth(context),
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomGap),
              child: Align(alignment: timeAlignment, child: time ?? const SizedBox.shrink()),
            ),
          ),
          SizedBox(
            width: 36,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                CustomPaint(
                  painter: _RailPainter(
                    topColor: topColor,
                    bottomColor: bottomColor,
                    nodeColor: nodeColor,
                    node: node,
                    nodeY: nodeY,
                    topDotted: dashed || topDotted,
                    bottomDotted: dashed || bottomDotted,
                    progress: progress,
                    progressColor: progressColor,
                  ),
                ),
                if (showLiveDot && progress != null)
                  Positioned.fill(
                    child: _LivePulseDot(
                      key: const Key('timeline-live-dot'),
                      color: progressColor ?? AppColors.primary,
                      startY: startY,
                      progress: progress!,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomGap),
              child: content,
            ),
          ),
        ],
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({
    this.topColor,
    this.bottomColor,
    this.nodeColor,
    required this.node,
    required this.nodeY,
    required this.topDotted,
    required this.bottomDotted,
    this.progress,
    this.progressColor,
  });

  final Color? topColor;
  final Color? bottomColor;
  final Color? nodeColor;
  final RailNode node;
  final double nodeY;
  final bool topDotted;
  final bool bottomDotted;
  final double? progress;
  final Color? progressColor;

  static const _dotRadius = 1.8;
  static const _dotPitch = 8.0;
  static const _edgeInset = 4.0;

  void _paintDotted(Canvas canvas, double x, Color color, double start, double end, {required bool anchorFromEnd}) {
    if (end < start) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    if (anchorFromEnd) {
      for (var dy = end; dy >= start; dy -= _dotPitch) {
        canvas.drawCircle(Offset(x, dy), _dotRadius, paint);
      }
    } else {
      for (var dy = start; dy <= end; dy += _dotPitch) {
        canvas.drawCircle(Offset(x, dy), _dotRadius, paint);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final y = node == RailNode.none ? 0.0 : nodeY;
    final nodeClearance = switch (node) {
      RailNode.start || RailNode.end => 13.0,
      RailNode.stop => 9.0,
      RailNode.none => 0.0,
    };

    // Đoạn phía trên node
    if (topColor != null && y > 0) {
      if (topDotted) {
        _paintDotted(canvas, x, topColor!, _edgeInset, y - nodeClearance, anchorFromEnd: false);
      } else {
        final p = Paint()
          ..color = topColor!
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(x, 0), Offset(x, y), p);
      }
    }

    // Đoạn phía dưới node (hoặc toàn hàng khi node == RailNode.none)
    if (bottomColor != null && size.height > y) {
      if (bottomDotted) {
        final start = y + (node == RailNode.none ? _edgeInset : nodeClearance);
        _paintDotted(canvas, x, bottomColor!, start, size.height - _edgeInset, anchorFromEnd: true);
      } else {
        final basePaint = Paint()
          ..color = bottomColor!
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(x, y), Offset(x, size.height), basePaint);

        if (progress != null && progressColor != null) {
          final splitY = y + (size.height - y) * progress!.clamp(0.0, 1.0);
          if (splitY > y) {
            final activePaint = Paint()
              ..color = progressColor!
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(Offset(x, y), Offset(x, splitY), activePaint);
          }
        }
      }
    }

    final c = nodeColor ?? bottomColor ?? topColor ?? AppColors.ink;
    switch (node) {
      case RailNode.start:
        canvas.drawCircle(Offset(x, y), 9, Paint()..color = AppColors.surface);
        canvas.drawCircle(
          Offset(x, y),
          8,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      case RailNode.end:
        canvas.drawCircle(Offset(x, y), 10, Paint()..color = c);
        canvas.drawCircle(Offset(x, y), 4, Paint()..color = AppColors.surface);
      case RailNode.stop:
        canvas.drawCircle(Offset(x, y), 6, Paint()..color = AppColors.surface);
        canvas.drawCircle(Offset(x, y), 4, Paint()..color = c);
      case RailNode.none:
        break;
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.topColor != topColor ||
      old.bottomColor != bottomColor ||
      old.nodeColor != nodeColor ||
      old.node != node ||
      old.nodeY != nodeY ||
      old.topDotted != topDotted ||
      old.bottomDotted != bottomDotted ||
      old.progress != progress ||
      old.progressColor != progressColor;
}

class _LivePulseDot extends StatefulWidget {
  const _LivePulseDot({
    super.key,
    required this.color,
    required this.startY,
    required this.progress,
  });

  final Color color;
  final double startY;
  final double progress;

  @override
  State<_LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<_LivePulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _reducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable == _reducedMotion && (_controller.isAnimating || disable)) return;
    _reducedMotion = disable;
    if (_reducedMotion) {
      _controller.stop();
      _controller.value = 0.0;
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
    return CustomPaint(
      painter: _PulseDotPainter(
        animation: _controller,
        color: widget.color,
        startY: widget.startY,
        progress: widget.progress,
        animate: !_reducedMotion,
      ),
    );
  }
}

class _PulseDotPainter extends CustomPainter {
  _PulseDotPainter({
    required this.animation,
    required this.color,
    required this.startY,
    required this.progress,
    required this.animate,
  }) : super(repaint: animate ? animation : null);

  final Animation<double> animation;
  final Color color;
  final double startY;
  final double progress;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final y = startY + (size.height - startY) * progress.clamp(0.0, 1.0);
    if (animate) {
      final v = animation.value;
      canvas.drawCircle(
        Offset(x, y),
        7.0 + 6.0 * v,
        Paint()..color = color.withValues(alpha: 0.28 * (1.0 - v)),
      );
    }
    canvas.drawCircle(Offset(x, y), 6.5, Paint()..color = AppColors.surface);
    canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PulseDotPainter old) =>
      old.color != color || old.startY != startY || old.progress != progress || old.animate != animate;
}

/// Vẽ chuỗi chấm tròn bước đều tuyệt đối cho toàn bộ khối đổi tàu / đi bộ,
/// tách biệt khỏi nội dung text bên phải để không bao giờ bị hở hay lệch nhịp.
class UniformDottedRailPainter extends CustomPainter {
  const UniformDottedRailPainter({required this.color});

  final Color color;

  static const dotRadius = 1.8;
  static const dotPitch = 8.0;
  static const edgeInset = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final x = size.width / 2;
    const start = edgeInset;
    final end = size.height - edgeInset;
    if (end < start) return;
    final span = end - start;
    final count = (span / dotPitch).floor() + 1;
    final total = (count - 1) * dotPitch;
    final firstY = start + (span - total) / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(Offset(x, firstY + i * dotPitch), dotRadius, paint);
    }
  }

  @override
  bool shouldRepaint(UniformDottedRailPainter old) => old.color != color;
}

/// Nhãn hiển thị độ đông dự kiến (Auslastung) bằng tiếng Việt gọn nhẹ, tương phản cao.
class OccupancyBadge extends StatelessWidget {
  const OccupancyBadge({super.key, required this.level, this.compact = false});

  final OccupancyLevel level;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (String label, IconData icon, Color fg, Color bg) = switch (level) {
      OccupancyLevel.low => ('Ít khách', Icons.person_outline_rounded, AppColors.ok, AppColors.okSoft),
      OccupancyLevel.medium => ('Vừa phải', Icons.group_outlined, AppColors.primary, AppColors.primarySoft),
      OccupancyLevel.high => ('Đông khách', Icons.groups_outlined, AppColors.change, AppColors.changeSoft),
      OccupancyLevel.veryHigh => ('Rất đông', Icons.groups_rounded, AppColors.danger, AppColors.dangerSoft),
    };
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: 'Độ đông dự kiến: $label',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: compact ? 3 : 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: fg.withValues(alpha: 0.22), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 15 : 17, color: fg),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: (compact ? t.labelSmall : t.labelMedium)?.copyWith(
                  color: fg,
                  letterSpacing: 0.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Giờ trên dòng thời gian: giờ thực tế đậm (đỏ nếu trễ), giờ theo lịch gạch ngang bên dưới.
class TimelineTime extends StatelessWidget {
  const TimelineTime({super.key, required this.point, this.cancelled = false});
  final TimePoint point;
  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final late = point.isDelayed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          point.actualText,
          style: t.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: cancelled || late ? AppColors.danger : AppColors.ink,
            decoration: cancelled ? TextDecoration.lineThrough : null,
          ),
        ),
        if (late && !cancelled)
          Text(
            point.plannedText,
            style: t.bodyMedium?.copyWith(color: AppColors.inkMuted, decoration: TextDecoration.lineThrough),
          ),
      ],
    );
  }
}

/// Nhãn tuyến màu (ví dụ ô xanh lá "S1"), kèm biểu tượng loại phương tiện.
class LineBadge extends StatelessWidget {
  const LineBadge({super.key, required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    final s = lineStyleFor(leg);
    return Semantics(
      label: 'Tuyến ${leg.displayLine}, ${leg.displayModeLabel}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: s.background,
          borderRadius: BorderRadius.circular(8),
          border: s.border != null ? Border.all(color: s.border!, width: 1) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(s.icon, color: s.foreground, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                leg.displayLine,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: s.foreground, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nhãn cửa/đường ray dạng chữ gọn ("Cửa 7"), chữ hổ phách "Cửa 4 ➔ Cửa 7" khi đổi cửa,
/// hoặc "Chưa rõ cửa" khi [showFallback] bật và chưa có số. Không đóng khung.
class TrackBadge extends StatelessWidget {
  const TrackBadge({super.key, required this.point, this.showFallback = false, this.fallbackText});
  final StopPoint point;
  final bool showFallback;
  final String? fallbackText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final track = point.track;
    if (track == null || track.isEmpty) {
      if (!showFallback) return const SizedBox.shrink();
      final text = fallbackText ?? 'Chưa rõ cửa';
      return Semantics(
        label: '$text. Chưa có thông tin đường ray hoặc bến đỗ cụ thể.',
        excludeSemantics: true,
        child: Text(
          text,
          style: t.bodyLarge?.copyWith(
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
    final changed = point.trackChanged;
    if (changed) {
      final planned = point.plannedTrack;
      return Semantics(
        label: planned != null && planned.isNotEmpty
            ? 'Đổi đường ray: trước là Cửa $planned, chuyển sang Cửa $track (Gleiswechsel)'
            : 'Chuyển sang Cửa $track (Gleiswechsel)',
        excludeSemantics: true,
        child: Text.rich(
          TextSpan(
            children: [
              if (planned != null && planned.isNotEmpty) ...[
                TextSpan(
                  text: 'Cửa $planned',
                  style: const TextStyle(
                    decoration: TextDecoration.lineThrough,
                    decorationThickness: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const TextSpan(text: '  '),
              ],
              TextSpan(
                text: '➔ Cửa $track',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          style: t.bodyLarge?.copyWith(color: AppColors.change, height: 1.35),
        ),
      );
    }
    return Semantics(
      label: 'Cửa $track (Gleis $track)',
      excludeSemantics: true,
      child: Text(
        'Cửa $track',
        style: t.bodyLarge?.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

final _lineTypePrefixPattern = RegExp(r'^([A-Za-z]+)');

/// Rút gọn tên tuyến sang loại tàu (ví dụ "RE54" -> "RE", "S8" -> "S", "SEV RE54" -> "SEV").
String shortLineType(Leg leg) {
  if (leg.isSev) return 'SEV';
  final name = leg.displayLine.trim();
  final match = _lineTypePrefixPattern.firstMatch(name);
  if (match != null) return match.group(1)!;
  return switch (leg.mode) {
    'BUS' || 'COACH' => 'Bus',
    'TRAM' => 'Tram',
    'SUBWAY' || 'METRO' => 'U',
    'SUBURBAN' => 'S',
    'FERRY' => 'F',
    _ => name,
  };
}

/// Phân bổ độ rộng các chặng sao cho mọi chặng đạt tối thiểu [minWidths],
/// tự động lấy bớt từ các chặng dài hơn để nhường chỗ cho chặng ngắn.
List<double> allocateSegmentWidths(
  List<double> naturalWidths,
  List<double> minWidths,
  double totalWidth,
) {
  final n = naturalWidths.length;
  if (n == 0) return const [];
  if (totalWidth <= 0) return List<double>.filled(n, 0);

  final minSum = minWidths.fold<double>(0, (sum, w) => sum + w);
  if (minSum >= totalWidth) {
    if (minSum <= 0) return List<double>.filled(n, totalWidth / n);
    final scale = totalWidth / minSum;
    return [for (final w in minWidths) w * scale];
  }

  final locked = List<bool>.filled(n, false);
  final widths = List<double>.filled(n, 0);
  var remaining = totalWidth;

  while (true) {
    var unlockedNaturalSum = 0.0;
    var unlockedCount = 0;
    for (var i = 0; i < n; i++) {
      if (!locked[i]) {
        unlockedNaturalSum += naturalWidths[i];
        unlockedCount++;
      }
    }
    if (unlockedCount == 0) break;

    var newlyLocked = false;
    for (var i = 0; i < n; i++) {
      if (locked[i]) continue;
      final candidate = unlockedNaturalSum > 0
          ? remaining * naturalWidths[i] / unlockedNaturalSum
          : remaining / unlockedCount;
      if (candidate < minWidths[i] - 0.01) {
        widths[i] = minWidths[i];
        locked[i] = true;
        remaining -= minWidths[i];
        newlyLocked = true;
      } else {
        widths[i] = candidate;
      }
    }
    if (!newlyLocked) break;
  }

  return widths;
}

class _BarItem {
  const _BarItem.transit(this.leg)
      : isWalk = false,
        transfer = null;
  const _BarItem.walk()
      : leg = null,
        isWalk = true,
        transfer = null;
  const _BarItem.tightTransfer(this.transfer)
      : leg = null,
        isWalk = false;

  final Leg? leg;
  final bool isWalk;
  final Transfer? transfer;

  bool get isTightTransfer => transfer != null;
}

/// Thanh hiển thị các chặng phương tiện trên thẻ chuyến:
/// - Bảng màu đồng bộ theo loại phương tiện (ICE/IC, RE/RB, S-Bahn, U-Bahn, Bus, SEV).
/// - Chèn icon người đi bộ nhỏ gọn căn giữa theo chiều dọc khi có chặng đi bộ hoặc đổi loại phương tiện.
/// - Chèn ký hiệu cảnh báo "!" gọn giữa hai chặng khi có chuyển tàu gấp hoặc nguy cơ lỡ chuyến.
/// - Tự mở rộng chặng ngắn trên 1 hàng khi đủ chỗ, và tự xuống dòng gọn bằng [Wrap] (nhóm kèm ký hiệu nối) để không tràn/cắt chữ hay rớt dòng lẻ.
class LineBar extends StatelessWidget {
  const LineBar({super.key, required this.legs, this.transfers = const []});
  final List<Leg> legs;
  final List<Transfer> transfers;

  static const _walkWidth = 18.0;
  static const _tightTransferWidth = 20.0;
  static const _gap = 5.0;
  static const _pillHeight = 28.0;

  double _measureLabel(String text, TextStyle style, TextScaler scaler) {
    if (text.isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    return painter.width.ceilToDouble();
  }

  List<_BarItem> _buildItems() {
    final items = <_BarItem>[];
    Leg? lastTransit;
    var sawRawWalkSinceLastTransit = false;
    var transitSeen = 0;
    var transferIndex = 0;
    for (final part in legs) {
      final modeUpper = part.mode.trim().toUpperCase();
      final isWalkLeg = part.isWalk || modeUpper == 'WALK' || modeUpper == 'WALKING' || modeUpper == 'FOOT';
      if (isWalkLeg) {
        sawRawWalkSinceLastTransit = true;
        if (isRealWalkingLeg(part) && (items.isEmpty || !items.last.isWalk)) {
          items.add(const _BarItem.walk());
        }
        continue;
      }
      Transfer? transfer;
      if (transitSeen > 0 && transferIndex < transfers.length) {
        transfer = transfers[transferIndex++];
      }
      transitSeen++;
      if (part.durationMin <= 0) continue;
      if (lastTransit != null &&
          !sawRawWalkSinceLastTransit &&
          items.isNotEmpty &&
          !items.last.isWalk &&
          needsModeTransferWalk(lastTransit, part)) {
        items.add(const _BarItem.walk());
      }
      if (transfer != null && transfer.needsAttention) {
        items.add(_BarItem.tightTransfer(transfer));
      }
      items.add(_BarItem.transit(part));
      lastTransit = part;
      sawRawWalkSinceLastTransit = false;
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _buildItems();
    if (items.isEmpty) return const SizedBox.shrink();
    final names = items.where((e) => e.leg != null).map((e) => e.leg!.displayLine).join(', rồi ');
    final hasTightTransfer = items.any((e) => e.isTightTransfer);
    final baseStyle = (Theme.of(context).textTheme.labelMedium ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w700,
    );

    return Semantics(
      label: hasTightTransfer ? 'Các tuyến: $names, có chuyển tàu gấp' : 'Các tuyến: $names',
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: LayoutBuilder(
          builder: (context, box) {
            final maxW = box.maxWidth;
            if (!maxW.isFinite || maxW <= 0) return const SizedBox.shrink();

            final scaler = MediaQuery.textScalerOf(context);
            final transitLegs = [for (final item in items) if (item.leg != null) item.leg!];
            if (transitLegs.isEmpty) {
              return Align(
                alignment: Alignment.centerLeft,
                child: _walkIcon(),
              );
            }

            final walkCount = items.where((e) => e.isWalk).length;
            final tightCount = items.where((e) => e.isTightTransfer).length;
            final connectorsWidth = walkCount * _walkWidth + tightCount * _tightTransferWidth;
            final fullWidths = [
              for (final l in transitLegs)
                l.displayLine.trim().isEmpty
                    ? 28.0
                    : _measureLabel(l.displayLine.trim(), baseStyle, scaler) + 24.0,
            ];
            final gapsWidth = math.max(0, items.length - 1) * _gap;
            final requiredSingleRow = fullWidths.fold<double>(0, (a, b) => a + b) + connectorsWidth + gapsWidth;

            // Khi đủ chỗ trên 1 hàng: phân bổ tỷ lệ để giữ thanh cân đối và đọc trọn tên tuyến.
            if (requiredSingleRow <= maxW - 0.5) {
              final transitAvailable = math.max(0.0, maxW - connectorsWidth - gapsWidth - 0.5);
              final durationSum = math.max(
                1,
                transitLegs.fold<int>(0, (sum, l) => sum + l.durationMin),
              );
              final naturalWidths = [
                for (final l in transitLegs) transitAvailable * l.durationMin.clamp(1, 100000) / durationSum,
              ];
              final allocated = allocateSegmentWidths(naturalWidths, fullWidths, transitAvailable);

              var transitPos = 0;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    if (items[i].isWalk)
                      SizedBox(width: _walkWidth, height: _pillHeight, child: _walkIcon())
                    else if (items[i].isTightTransfer)
                      SizedBox(
                        width: _tightTransferWidth,
                        height: _pillHeight,
                        child: _tightTransferBadge(items[i].transfer!),
                      )
                    else
                      SizedBox(
                        width: allocated[transitPos++],
                        child: _transitPill(items[i].leg!, baseStyle, maxW),
                      ),
                  ],
                ],
              );
            }

            // Khi có nhiều chặng hoặc màn hình hẹp: nhóm ký hiệu đi bộ / "!" đi liền với chặng kế tiếp để không rớt dòng lẻ.
            final groups = <List<_BarItem>>[];
            final pending = <_BarItem>[];
            for (final item in items) {
              if (item.leg == null) {
                pending.add(item);
              } else {
                groups.add([...pending, item]);
                pending.clear();
              }
            }
            if (pending.isNotEmpty) {
              if (groups.isNotEmpty) {
                groups.last.addAll(pending);
              } else {
                groups.add([...pending]);
              }
            }

            return Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final group in groups) _buildWrappedGroup(group, baseStyle, maxW),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildWrappedGroup(List<_BarItem> group, TextStyle baseStyle, double maxW) {
    var reservedWidth = 0.0;
    for (final item in group) {
      if (item.isWalk) reservedWidth += _walkWidth + _gap;
      if (item.isTightTransfer) reservedWidth += _tightTransferWidth + _gap;
    }
    final availableForPill = math.max(40.0, maxW - reservedWidth);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < group.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          if (group[i].isWalk)
            SizedBox(width: _walkWidth, height: _pillHeight, child: _walkIcon())
          else if (group[i].isTightTransfer)
            SizedBox(
              width: _tightTransferWidth,
              height: _pillHeight,
              child: _tightTransferBadge(group[i].transfer!),
            )
          else
            _transitPill(group[i].leg!, baseStyle, availableForPill),
        ],
      ],
    );
  }

  Widget _walkIcon() => const Center(
    child: Icon(Icons.directions_walk, size: 17, color: AppColors.inkMuted),
  );

  Widget _tightTransferBadge(Transfer transfer) {
    final msg = transfer.missed
        ? 'Có thể đã lỡ chuyến nối'
        : 'Chuyển tàu gấp (${transfer.minutes} phút)';
    final bg = transfer.missed ? AppColors.danger : const Color(0xFFD97706);
    return Center(
      child: Tooltip(
        message: msg,
        child: Semantics(
          label: msg,
          excludeSemantics: true,
          child: Container(
            key: const Key('tight-transfer-indicator'),
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
            ),
            child: const Text(
              '!',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _transitPill(Leg leg, TextStyle baseStyle, double maxContainerWidth) {
    final s = lineStyleFor(leg);
    final label = leg.displayLine.trim();
    final maxTextWidth = math.max(0.0, maxContainerWidth - 24.0);
    return Container(
      height: _pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: s.background,
        borderRadius: BorderRadius.circular(8),
        border: s.border != null ? Border.all(color: s.border!, width: 1) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTextWidth),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(color: s.foreground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
