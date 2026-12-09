import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'adaptive_button_row.dart';
import 'leg_summary.dart';
import 'status_chip.dart';
import 'transfer_warning.dart';

/// Thẻ một chuyến: Giờ đi – Giờ đến – Thời gian – Số lần đổi tàu – Trạng thái trễ/ray.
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

  @override
  Widget build(BuildContext context) {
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

    return Card(
      shape: cancelled
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: const BorderSide(color: AppColors.danger, width: 1),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showStatus || showTopTrackChange) ...[
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  if (showStatus) _statusChip(j),
                  if (showTopTrackChange)
                    StatusChip(
                      plain: true,
                      tone: ChipTone.change,
                      text: 'Đổi cửa: ${first.from.track} thay vì ${first.from.plannedTrack} (Gleiswechsel)',
                    ),
                ],
              ),
              const SizedBox(height: 14),
            ],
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
                  Icon(Icons.arrow_forward, size: iconSize(context, 30), color: AppColors.inkMuted),
                  _Time(point: j.arrival, cancelled: cancelled),
                  if (dateLabel != null) JourneyDateBadge(label: dateLabel),
                ],
              ),
            ),
            if (!cancelled && j.departure.isDelayed) _delayLine(context, 'Giờ đi', j.departure),
            if (!cancelled && j.arrival.isDelayed) _delayLine(context, 'Giờ đến', j.arrival),
            const SizedBox(height: 14),
            LegSummary(journey: j),
            const SizedBox(height: 12),
            _InfoLine(icon: Icons.schedule, text: 'Thời gian đi: ${durationText(j.durationMin)}'),
            _InfoLine(icon: Icons.transfer_within_a_station, text: transfersText(j.transfersCount)),
            if (cancelled) ...[
              const SizedBox(height: 12),
              AlertPanel(
                plain: true,
                severe: true,
                message: 'Chuyến này bị hủy (Zugausfall). Vui lòng chọn chuyến khác.',
                onFindAlternative: () => onFindAlternative(null),
              ),
            ] else if (critical != null) ...[
              const SizedBox(height: 12),
              TransferWarning(plain: true, transfer: critical, onFindAlternative: () => onFindAlternative(critical)),
            ],
            const SizedBox(height: 16),
            AdaptiveButtonRow(
              children: [
                FilledButton.icon(
                  onPressed: onDetails,
                  icon: Icon(Icons.list_alt, size: iconSize(context, 24)),
                  label: const Text('Chi tiết'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.outline, width: 1),
                  ),
                  onPressed: onOtherTrains,
                  icon: Icon(Icons.update, size: iconSize(context, 24)),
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
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      '$label: ${delayDetailText(p)}',
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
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

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: iconSize(context, 24), color: AppColors.inkMuted),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
      ],
    ),
  );
}
