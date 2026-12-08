import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/models/station.dart';
import '../../domain/vi_text.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/status_chip.dart';
import '../widgets/transfer_warning.dart';

/// Chi tiết một lộ trình: từng chặng tàu, đường ray, các lần đổi tàu và danh sách trạm dừng.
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
    final children = <Widget>[
      Text('${j.departure.actualText} → ${j.arrival.actualText}', style: t.headlineMedium),
      const SizedBox(height: 4),
      Text('${durationText(j.durationMin)} · ${transfersText(j.transfersCount)}', style: t.bodyLarge),
      const SizedBox(height: 16),
    ];

    if (j.status == JourneyStatus.cancelled) {
      children.addAll([
        AlertPanel(
          severe: true,
          message: 'Chuyến này bị hủy (Zugausfall). Vui lòng chọn chuyến khác.',
          onFindAlternative: () => nav.openAlternative(context, j, null, from: from, to: to),
        ),
        const SizedBox(height: 16),
      ]);
    }

    var transferIndex = 0;
    final transitLegs = j.legs.where((l) => !l.isWalk).toList();
    for (var i = 0; i < j.legs.length; i++) {
      final leg = j.legs[i];
      if (leg.isWalk) {
        children.add(_WalkRow(leg: leg));
        continue;
      }
      final idx = transitLegs.indexOf(leg);
      if (idx > 0 && transferIndex < j.transfers.length) {
        final tr = j.transfers[transferIndex++];
        children.add(
          _TransferBlock(
            transfer: tr,
            onFindAlternative: () => nav.openAlternative(context, j, tr, from: from, to: to),
          ),
        );
      }
      children.add(_LegCard(leg: leg));
      children.add(const SizedBox(height: 12));
    }
    children.add(const SourceFooter());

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
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: children),
      ),
    );
  }
}

class _LegCard extends StatefulWidget {
  const _LegCard({required this.leg});
  final Leg leg;

  @override
  State<_LegCard> createState() => _LegCardState();
}

class _LegCardState extends State<_LegCard> {
  bool _showStops = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final leg = widget.leg;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.train, size: 30, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(leg.line ?? leg.modeLabel, style: t.titleLarge),
                      Text(leg.modeLabel, style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                      if (leg.headsign != null) Text('Hướng đi: ${leg.headsign}', style: t.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
            if (leg.cancelled) ...[
              const SizedBox(height: 10),
              const StatusChip(tone: ChipTone.danger, solid: true, icon: Icons.cancel, text: 'Hủy chuyến (Zugausfall)'),
            ],
            const SizedBox(height: 12),
            _StopLine(label: 'Lên tàu', point: leg.from),
            const Divider(height: 24),
            _StopLine(label: 'Xuống tàu', point: leg.to),
            for (final a in leg.alerts) ...[
              const SizedBox(height: 10),
              Text('Thông báo: $a', style: t.bodyMedium?.copyWith(color: AppColors.change)),
            ],
            if (leg.stops.isNotEmpty) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => setState(() => _showStops = !_showStops),
                icon: Icon(_showStops ? Icons.expand_less : Icons.expand_more, size: 28),
                label: Text(_showStops ? 'Ẩn các trạm dừng' : 'Xem ${leg.stops.length} trạm dừng ở giữa'),
              ),
              if (_showStops)
                for (final s in leg.stops)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          // Cột giờ rộng theo cỡ chữ để "14:44" không bị ngắt dòng khi chữ rất lớn.
                          width: MediaQuery.textScalerOf(context).scale(17) * 3.6 + 8,
                          child: Text(
                            s.time.actualText,
                            style: t.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: s.time.isDelayed ? AppColors.danger : AppColors.ink,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            s.cancelled ? '${s.name} – không dừng (Halt entfällt)' : s.name,
                            style: t.bodyLarge?.copyWith(color: s.cancelled ? AppColors.danger : null),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StopLine extends StatelessWidget {
  const _StopLine({required this.label, required this.point});
  final String label;
  final StopPoint point;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = point.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label lúc ${p.actualText}',
          style: t.titleMedium?.copyWith(color: p.isDelayed ? AppColors.danger : AppColors.ink),
        ),
        if (p.isDelayed)
          Text(
            delayDetailText(p),
            style: t.bodyLarge?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
          ),
        Text(point.name, style: t.bodyLarge),
        const SizedBox(height: 6),
        if (point.trackChanged)
          StatusChip(
            tone: ChipTone.change,
            text: 'Đổi đường ray: ${point.track} thay vì ${point.plannedTrack} (Gleiswechsel)',
          )
        else if (point.track != null)
          StatusChip(tone: ChipTone.neutral, icon: Icons.signpost, text: trackText(point.track)),
      ],
    );
  }
}

class _TransferBlock extends StatelessWidget {
  const _TransferBlock({required this.transfer, required this.onFindAlternative});
  final Transfer transfer;
  final VoidCallback onFindAlternative;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tr = transfer;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: tr.needsAttention
          ? TransferWarning(transfer: tr, onFindAlternative: onFindAlternative)
          : Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.transfer_within_a_station, size: 28, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Đổi tàu tại ${tr.station} (Umstieg) – có ${tr.minutes} phút',
                      style: t.bodyLarge?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _WalkRow extends StatelessWidget {
  const _WalkRow({required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    if (leg.durationMin <= 0) return const SizedBox.shrink();
    final dist = leg.distanceM != null && leg.distanceM! > 0 ? ' (${leg.distanceM} m)' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Row(
        children: [
          const Icon(Icons.directions_walk, size: 28, color: AppColors.inkMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Đi bộ ${durationText(leg.durationMin)}$dist đến ${leg.to.name}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}
