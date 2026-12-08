import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/models/station.dart';
import '../../domain/vi_text.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/leg_timeline.dart';
import '../widgets/timeline.dart';
import '../widgets/transfer_warning.dart';

/// Chi tiết một lộ trình dạng dòng thời gian (Reiseplan):
/// giờ bên trái, đường nối màu tuyến ở giữa, ga + đường ray bên phải.
class JourneyDetailScreen extends StatelessWidget {
  const JourneyDetailScreen({
    super.key,
    required this.journey,
    required this.from,
    required this.to,
    required this.nav,
  });

  final Journey journey;
  final Station from;
  final Station to;
  final AppNavigator nav;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = journey;
    final cancelled = j.status == JourneyStatus.cancelled;

    final rows = <Widget>[];
    var transferIndex = 0;
    var transitSeen = 0;
    for (final leg in j.legs) {
      if (leg.isWalk) {
        if (leg.durationMin > 0) rows.add(WalkRow(leg: leg));
        continue;
      }
      if (transitSeen > 0 && transferIndex < j.transfers.length) {
        final tr = j.transfers[transferIndex++];
        rows.add(
          TransferRow(
            transfer: tr,
            onFindAlternative: () => nav.openAlternative(context, j, tr, from: from, to: to),
          ),
        );
      }
      transitSeen++;
      rows.add(LegTimeline(leg: leg));
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        backgroundColor: AppColors.background,
        leading: IconButton(
          iconSize: 30,
          tooltip: 'Quay lại',
          constraints: const BoxConstraints(minWidth: Touch.primary, minHeight: Touch.primary),
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Chi tiết lộ trình', style: t.headlineSmall),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${j.departure.actualText} – ${j.arrival.actualText}',
                      style: t.headlineMedium?.copyWith(color: j.departure.isDelayed ? AppColors.danger : null),
                    ),
                    const SizedBox(height: 2),
                    Text('${durationText(j.durationMin)} · ${transfersText(j.transfersCount)}', style: t.bodyLarge),
                    const SizedBox(height: 12),
                    LineBar(legs: j.legs),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      children: [
                        Text(j.legs.first.from.name, style: t.bodyMedium),
                        Text(j.legs.last.to.name, style: t.bodyMedium),
                      ],
                    ),
                    if (j.departure.isDelayed && !cancelled) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Giờ đi: ${delayDetailText(j.departure)}',
                        style: t.bodyLarge?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (cancelled) ...[
              const SizedBox(height: 12),
              AlertPanel(
                severe: true,
                message: 'Chuyến này bị hủy (Zugausfall). Vui lòng chọn chuyến khác.',
                onFindAlternative: () => nav.openAlternative(context, j, null, from: from, to: to),
              ),
            ],
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text.rich(
                const TextSpan(
                  children: [
                    TextSpan(text: 'Lộ trình'),
                    TextSpan(
                      text: ' (Reiseplan)',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                style: t.titleLarge,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 14, 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
              ),
            ),
            const SizedBox(height: 8),
            const SourceFooter(),
          ],
        ),
      ),
    );
  }
}

/// Đổi tàu giữa hai chặng: báo gấp (khung vàng/đỏ) hoặc một dòng "Đổi tàu – có N phút".
class TransferRow extends StatelessWidget {
  const TransferRow({super.key, required this.transfer, required this.onFindAlternative});
  final Transfer transfer;
  final VoidCallback onFindAlternative;

  @override
  Widget build(BuildContext context) {
    final tr = transfer;
    return TimelineRow(
      dashed: true,
      topColor: AppColors.outline,
      bottomColor: AppColors.outline,
      content: tr.needsAttention
          ? TransferWarning(transfer: tr, onFindAlternative: onFindAlternative)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.transfer_within_a_station, size: iconSize(context, 26), color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Đổi tàu (Umstieg) – có ${tr.minutes} phút',
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Chặng đi bộ: đường nét đứt màu xám.
class WalkRow extends StatelessWidget {
  const WalkRow({super.key, required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    final dist = leg.distanceM != null && leg.distanceM! > 0 ? ' (${leg.distanceM} m)' : '';
    return TimelineRow(
      dashed: true,
      topColor: AppColors.outline,
      bottomColor: AppColors.outline,
      time: Text(
        durationText(leg.durationMin),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
      ),
      content: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.directions_walk, size: iconSize(context, 26), color: AppColors.inkMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              leg.from.name == leg.to.name ? 'Đi bộ$dist sang đường ray khác' : 'Đi bộ$dist đến ${leg.to.name}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}
