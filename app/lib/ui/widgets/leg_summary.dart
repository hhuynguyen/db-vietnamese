import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/line_style.dart';
import 'timeline.dart';

/// Tóm tắt trên thẻ chuyến: mỗi chặng tàu một khối "Lên tàu … Ray 7 / Xuống … Ray 5",
/// cùng đoạn đi bộ ở đầu/cuối (ví dụ từ vị trí hiện tại tới ga). Đổi tàu thấy ngay, không cần mở Chi tiết.
class LegSummary extends StatelessWidget {
  const LegSummary({super.key, required this.journey});
  final Journey journey;

  @override
  Widget build(BuildContext context) {
    final legs = journey.legs;
    final rows = <Widget>[];
    for (var i = 0; i < legs.length; i++) {
      final leg = legs[i];
      if (leg.isWalk) {
        // Đi bộ khi đổi tàu đã có trong cảnh báo/Chi tiết; chỉ hiện đoạn đầu và cuối.
        final edge = i == 0 || i == legs.length - 1;
        if (edge && leg.from.name != leg.to.name && leg.durationMin > 0) rows.add(_WalkRow(leg: leg));
      } else {
        rows.add(_TransitBlock(leg: leg));
      }
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[if (i > 0) const SizedBox(height: 10), rows[i]],
      ],
    );
  }
}

class _TransitBlock extends StatelessWidget {
  const _TransitBlock({required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final style = lineStyleFor(leg);
    final name = leg.line ?? leg.modeLabel;
    String trackSay(StopPoint p) => p.track == null || p.track!.isEmpty
        ? ''
        : p.trackChanged
        ? ', đường ray ${p.track}, đã đổi từ ${p.plannedTrack}'
        : ', đường ray ${p.track}';
    return Semantics(
      label:
          '$name${leg.headsign == null ? '' : ' hướng ${leg.headsign}'}. '
          'Lên tàu lúc ${leg.from.time.actualText} tại ${leg.from.name}${trackSay(leg.from)}. '
          'Xuống lúc ${leg.to.time.actualText} tại ${leg.to.name}${trackSay(leg.to)}.'
          '${leg.cancelled ? ' Chặng này bị hủy.' : ''}',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Vạch màu tuyến bên trái, giống đường tàu trong màn Chi tiết.
            Container(
              width: 5,
              decoration: BoxDecoration(color: style.background, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      LineBadge(leg: leg),
                      if (leg.headsign != null)
                        Text('hướng ${leg.headsign}', style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _StopLine(label: 'Lên tàu', point: leg.from, cancelled: leg.cancelled),
                  const SizedBox(height: 4),
                  _StopLine(label: 'Xuống', point: leg.to, cancelled: leg.cancelled),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Lên tàu  14:12  Frankfurt (Main) Hbf  [Ray 7]" – tên ga dài tự xuống dòng, ô Ray nằm bên phải.
class _StopLine extends StatelessWidget {
  const _StopLine({required this.label, required this.point, required this.cancelled});
  final String label;
  final StopPoint point;
  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final late = point.time.isDelayed;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label  ',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.inkMuted),
                ),
                TextSpan(
                  text: point.time.actualText,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: cancelled || late ? AppColors.danger : AppColors.ink,
                    decoration: cancelled ? TextDecoration.lineThrough : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const TextSpan(text: '  '),
                TextSpan(
                  text: point.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            style: t.bodyLarge?.copyWith(color: AppColors.ink),
          ),
        ),
        // Ô "Ray 7" luôn ở bên phải, thẳng hàng như màn Chi tiết.
        if (point.track?.isNotEmpty ?? false) ...[const SizedBox(width: 8), TrackBadge(point: point)],
      ],
    );
  }
}

class _WalkRow extends StatelessWidget {
  const _WalkRow({required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    final dist = (leg.distanceM ?? 0) > 0 ? ' (${leg.distanceM} m)' : '';
    final text = 'Đi bộ ${durationText(leg.durationMin)}$dist đến ${leg.to.name}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.directions_walk, size: iconSize(context, 24), color: AppColors.inkMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.inkMuted)),
        ),
      ],
    );
  }
}
