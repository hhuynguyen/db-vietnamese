import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'adaptive_button_row.dart';
import 'disclosure_section.dart';
import 'leg_summary.dart';
import 'status_chip.dart';
import 'timeline.dart';
import 'transfer_warning.dart';

/// Thẻ một chuyến chuẩn Apple HIG: phân cấp rõ Giờ đi/đến (Hero) → Trực quan tuyến (LineBar)
/// → Cảnh báo khẩn (nếu có) → Chi tiết các chặng ẩn gọn trong mục xổ ra → Hành động chính/phụ.
class JourneyCard extends StatelessWidget {
  const JourneyCard({
    super.key,
    required this.journey,
    required this.onDetails,
    required this.onOtherTrains,
    required this.onFindAlternative,
    this.now,
  });

  final Journey journey;
  final VoidCallback onDetails;
  final VoidCallback onOtherTrains;

  /// Nhận lần đổi tàu gặp vấn đề (null nếu cả chuyến bị hủy).
  final void Function(Transfer? transfer) onFindAlternative;
  final DateTime? now;

  String? _disclosureSubtitle(Journey j) {
    final legs = j.transitLegs.toList();
    if (legs.isEmpty) return null;
    final first = legs.first;
    final track = first.from.track;
    final lineSummary = legs.map((l) => l.displayLine).join(' → ');
    if (track != null && track.isNotEmpty) {
      final trackDesc = first.from.trackChanged && first.from.plannedTrack != null
          ? 'Cửa ${first.from.plannedTrack} ➔ $track'
          : 'Cửa $track';
      return '${first.displayLine}: $trackDesc';
    }
    return 'Tuyến $lineSummary';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = journey;
    final cancelled = j.status == JourneyStatus.cancelled;
    final first = j.firstTransit;
    final critical = j.criticalTransfer;
    final dateLabel = journeyDateLabel(j, now: now);
    final trackInline = j.transitLegs.any(
      (l) => l.from.trackChanged || l.to.trackChanged || l.from.plannedTrack != null || l.to.plannedTrack != null,
    );
    final showStatus =
        !(j.status == JourneyStatus.delayed && (j.departure.isDelayed || j.arrival.isDelayed));
    final showTopTrackChange = first != null && first.from.trackChanged && !trackInline;
    final transferShort = j.transfersCount == 0 ? 'Đi thẳng' : '${j.transfersCount} đổi tàu';
    final transitCount = j.transitLegs.length;

    return Card(
      shape: cancelled
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.card),
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.65), width: 1.2),
            )
          : null,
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
                    if (dateLabel != null) JourneyDateBadge(label: dateLabel),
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

            // Trực quan tỷ lệ các chặng bằng thanh màu tuyến
            LineBar(legs: j.legs),

            // Cảnh báo khẩn (luôn hiện ngay, không ẩn)
            if (cancelled) ...[
              const SizedBox(height: Spacing.md),
              AlertPanel(
                plain: true,
                severe: true,
                message: 'Chuyến này bị hủy (Zugausfall). Vui lòng chọn chuyến khác.',
                onFindAlternative: () => onFindAlternative(null),
              ),
            ] else if (critical != null) ...[
              const SizedBox(height: Spacing.md),
              TransferWarning(plain: true, transfer: critical, onFindAlternative: () => onFindAlternative(critical)),
            ],

            // Tầng 2 (Xổ ra): Chi tiết từng chặng & cửa lên/xuống tàu
            if (j.legs.isNotEmpty) ...[
              const SizedBox(height: Spacing.md),
              AppleDisclosure(
                title: transitCount <= 1 ? 'Xem chi tiết chặng & cửa tàu' : 'Xem $transitCount chặng & cửa đổi tàu',
                subtitle: _disclosureSubtitle(j),
                icon: Icons.directions_railway_outlined,
                compact: true,
                child: LegSummary(journey: j),
              ),
            ],

            const SizedBox(height: 14),
            AdaptiveButtonRow(
              children: [
                FilledButton.icon(
                  onPressed: onDetails,
                  icon: Icon(Icons.list_alt, size: iconSize(context, 22)),
                  label: const Text('Chi tiết'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surfaceLow,
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.divider, width: 1),
                  ),
                  onPressed: onOtherTrains,
                  icon: Icon(Icons.update, size: iconSize(context, 22)),
                  label: const Text('Tìm chuyến khác'),
                ),
              ],
            ),
          ],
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
