import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../theme/app_colors.dart';
import '../theme/line_style.dart';

/// Kiểu điểm trên đường nối: ga lên tàu (vòng tròn), ga xuống (chấm đặc), trạm giữa (chấm nhỏ).
enum RailNode { none, start, end, stop }

/// Một hàng của dòng thời gian: cột giờ | đường nối | nội dung.
/// Cột giờ rộng theo cỡ chữ để "21:44" không bị ngắt dòng khi chữ rất lớn.
class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    this.time,
    required this.content,
    this.topColor,
    this.bottomColor,
    this.node = RailNode.none,
    this.dashed = false,
    this.bottomGap = 14,
  });

  final Widget? time;
  final Widget content;
  final Color? topColor;
  final Color? bottomColor;
  final RailNode node;
  final bool dashed;
  final double bottomGap;

  static double timeWidth(BuildContext context) => MediaQuery.textScalerOf(context).scale(18) * 3.1 + 6;

  @override
  Widget build(BuildContext context) {
    // Điểm tròn nằm ngang dòng chữ đầu tiên.
    final nodeY = MediaQuery.textScalerOf(context).scale(20) * 1.3 / 2;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: timeWidth(context),
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomGap),
              child: Align(alignment: Alignment.topRight, child: time ?? const SizedBox.shrink()),
            ),
          ),
          SizedBox(
            width: 36,
            child: CustomPaint(
              painter: _RailPainter(
                topColor: topColor,
                bottomColor: bottomColor,
                node: node,
                nodeY: nodeY,
                dashed: dashed,
              ),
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
  _RailPainter({this.topColor, this.bottomColor, required this.node, required this.nodeY, required this.dashed});
  final Color? topColor;
  final Color? bottomColor;
  final RailNode node;
  final double nodeY;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final y = node == RailNode.none ? 0.0 : nodeY;
    void seg(Color? c, double y1, double y2) {
      if (c == null || y2 <= y1) return;
      final p = Paint()
        ..color = c
        ..strokeWidth = dashed ? 3 : 6
        ..strokeCap = StrokeCap.round;
      if (!dashed) {
        canvas.drawLine(Offset(x, y1), Offset(x, y2), p);
        return;
      }
      for (var d = y1; d < y2; d += 10) {
        canvas.drawLine(Offset(x, d), Offset(x, (d + 5).clamp(y1, y2)), p);
      }
    }

    seg(topColor, 0, y);
    seg(bottomColor, y, size.height);
    final c = bottomColor ?? topColor ?? AppColors.ink;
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
      old.node != node ||
      old.nodeY != nodeY ||
      old.dashed != dashed;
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: s.background, borderRadius: BorderRadius.circular(4)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(s.icon, color: s.foreground, size: 22),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                leg.displayLine,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: s.foreground, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ô số đường ray ở bên dưới/phải tên ga ("Đường ray: 8"); khối cảnh báo hổ phách khi đổi đường ray;
/// hoặc nhãn dịu "Đang cập nhật ray tại ga" nếu [showFallback] bật và chưa có số đường ray.
class TrackBadge extends StatelessWidget {
  const TrackBadge({super.key, required this.point, this.showFallback = false, this.fallbackText});
  final StopPoint point;
  final bool showFallback;
  final String? fallbackText;

  static const _amberBorder = Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final track = point.track;
    if (track == null || track.isEmpty) {
      if (!showFallback) return const SizedBox.shrink();
      final text = fallbackText ?? 'Đang cập nhật ray tại ga';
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
            ? 'Đổi đường ray: trước là Ray $planned, chuyển sang Ray $track (Gleiswechsel)'
            : 'Chuyển sang Ray $track (Gleiswechsel)',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.changeSoft,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _amberBorder, width: 1.5),
          ),
          child: Text.rich(
            TextSpan(
              children: [
                if (planned != null && planned.isNotEmpty) ...[
                  TextSpan(
                    text: 'Ray $planned',
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                      decorationThickness: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: '  '),
                ],
                TextSpan(
                  text: '➔ Chuyển sang Ray $track (Gleiswechsel!)',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            style: t.bodyLarge?.copyWith(color: AppColors.change, height: 1.3),
          ),
        ),
      );
    }
    return Semantics(
      label: 'Đường ray $track (Gleis $track)',
      excludeSemantics: true,
      child: Text(
        'Đường ray: $track',
        style: t.bodyLarge?.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Thanh tuyến ngang trên thẻ chuyến: mỗi chặng một đoạn màu, dài theo thời gian đi.
class LineBar extends StatelessWidget {
  const LineBar({super.key, required this.legs});
  final List<Leg> legs;

  @override
  Widget build(BuildContext context) {
    final parts = legs.where((l) => l.durationMin > 0).toList();
    if (parts.isEmpty) return const SizedBox.shrink();
    final names = parts.where((l) => !l.isWalk).map((l) => l.displayLine).join(', rồi ');
    return Semantics(
      label: 'Các tuyến: $names',
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: LayoutBuilder(
          builder: (context, box) {
            final total = parts.fold<int>(0, (a, l) => a + l.durationMin);
            return Row(
              children: [
                for (var i = 0; i < parts.length; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    flex: parts[i].durationMin.clamp(1, 100000),
                    child: _segment(context, parts[i], box.maxWidth * parts[i].durationMin / total),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, Leg leg, double width) {
    if (leg.isWalk) {
      return Container(
        height: 8,
        decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(4)),
      );
    }
    final s = lineStyleFor(leg);
    final label = leg.displayLine;
    return Container(
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: s.background, borderRadius: BorderRadius.circular(6)),
      child: width >= 56 && label.isNotEmpty
          ? Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              softWrap: false,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: s.foreground, fontWeight: FontWeight.w800),
            )
          : null,
    );
  }
}
