import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'status_chip.dart';
import 'timeline.dart';
import 'transfer_warning.dart';

/// Thẻ một chuyến tối giản chuẩn Apple HIG:
/// phân cấp rõ Trạng thái/Thời lượng → Giờ đi/đến (Hero) → Chuỗi chặng phương tiện (LineBar kèm "!").
/// Chạm vào toàn bộ thẻ để mở trang chi tiết lộ trình.
class JourneyCard extends StatelessWidget {
  const JourneyCard({
    super.key,
    required this.journey,
    required this.onDetails,
    this.onFindAlternative,
    this.now,
  });

  final Journey journey;
  final VoidCallback onDetails;

  /// Dùng cho thẻ chuyến bị hủy để mở nhanh lộ trình thay thế.
  final void Function(Transfer? transfer)? onFindAlternative;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = journey;
    final cancelled = j.status == JourneyStatus.cancelled;
    final first = j.firstTransit;
    final dateLabel = journeyDateLabel(j, now: now);
    final trackInline = j.transitLegs.any(
      (l) => l.from.trackChanged || l.to.trackChanged || l.from.plannedTrack != null || l.to.plannedTrack != null,
    );
    final showStatus =
        !(j.status == JourneyStatus.delayed && (j.departure.isDelayed || j.arrival.isDelayed));
    final showTopTrackChange = first != null && first.from.trackChanged && !trackInline;
    final transferShort = j.transfersCount == 0 ? 'Đi thẳng' : '${j.transfersCount} đổi tàu';
    final phase = journeyRunPhase(j, now ?? DateTime.now());
    final occupancy = cancelled ? null : estimateJourneyOccupancy(j);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: cancelled
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.card),
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.65), width: 1.2),
            )
          : null,
      child: Semantics(
        button: true,
        hint: 'Mở chi tiết lộ trình',
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          mouseCursor: SystemMouseCursors.click,
          onTap: onDetails,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tầng 3: Nhãn trạng thái & tóm tắt thời gian/đổi tàu
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (showStatus) _statusChip(j),
                        if (!cancelled && phase == JourneyRunPhase.inProgress)
                          const StatusChip(
                            plain: true,
                            tone: ChipTone.ok,
                            icon: Icons.directions_transit_rounded,
                            text: 'Đang chạy',
                          )
                        else if (!cancelled && phase == JourneyRunPhase.completed)
                          const StatusChip(
                            plain: true,
                            tone: ChipTone.neutral,
                            icon: Icons.check_circle_outline,
                            text: 'Đã đến nơi',
                          ),
                        if (dateLabel != null) JourneyDateBadge(label: dateLabel),
                        if (occupancy != null) OccupancyBadge(level: occupancy, compact: true),
                        if (showTopTrackChange)
                          StatusChip(
                            plain: true,
                            tone: ChipTone.change,
                            text: 'Đổi cửa: ${first.from.track} thay vì ${first.from.plannedTrack}',
                          ),
                      ],
                    ),
                    Text(
                      '${durationText(j.durationMin)} · $transferShort',
                      style: t.bodyMedium?.copyWith(
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),

                // Tầng 1 (Hero): Giờ đi -> Giờ đến lớn, số thẳng hàng
                Semantics(
                  label:
                      'Đi lúc ${j.departure.actualText}, đến lúc ${j.arrival.actualText}'
                      '${dateLabel == null ? '' : ', ngày $dateLabel'}',
                  excludeSemantics: true,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      _Time(point: j.departure, cancelled: cancelled),
                      Icon(Icons.arrow_forward, size: iconSize(context, 26), color: AppColors.inkMuted),
                      _Time(point: j.arrival, cancelled: cancelled),
                    ],
                  ),
                ),
                if (!cancelled && j.departure.isDelayed) _delayLine(context, 'Giờ đi', j.departure),
                if (!cancelled && j.arrival.isDelayed) _delayLine(context, 'Giờ đến', j.arrival),
                const SizedBox(height: Spacing.md),

                // Chuỗi badge các chặng phương tiện (kèm icon đi bộ & "!" khi chuyển tàu gấp)
                LineBar(legs: j.legs, transfers: j.transfers),

                if (cancelled && onFindAlternative != null) ...[
                  const SizedBox(height: Spacing.md),
                  AlertPanel(
                    plain: true,
                    severe: true,
                    message: 'Chuyến này bị hủy (Zugausfall). Vui lòng chọn chuyến khác.',
                    onFindAlternative: () => onFindAlternative!(null),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusChip(Journey j) => switch (j.status) {
    JourneyStatus.cancelled => StatusChip(
      plain: true,
      tone: ChipTone.danger,
      icon: Icons.cancel,
      text: statusText(j),
    ),
    JourneyStatus.missedTransfer => StatusChip(plain: true, tone: ChipTone.danger, text: statusText(j)),
    JourneyStatus.delayed => StatusChip(plain: true, tone: ChipTone.danger, icon: Icons.schedule, text: statusText(j)),
    JourneyStatus.onTime => StatusChip(
      plain: true,
      tone: j.hasRealtime ? ChipTone.ok : ChipTone.neutral,
      icon: j.hasRealtime ? Icons.check_circle : Icons.event_note,
      text: statusText(j),
    ),
  };

  Widget _delayLine(BuildContext context, String label, TimePoint p) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      '$label: ${delayDetailText(p)}',
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
    ),
  );
}

class _Time extends StatelessWidget {
  const _Time({required this.point, required this.cancelled});
  final TimePoint point;
  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    final color = cancelled || point.isDelayed ? AppColors.danger : AppColors.ink;
    return Text(
      point.actualText,
      style: Theme.of(context).textTheme.displaySmall?.copyWith(
        color: color,
        decoration: cancelled ? TextDecoration.lineThrough : null,
        decorationThickness: 2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
