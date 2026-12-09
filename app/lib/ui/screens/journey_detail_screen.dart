import 'package:material_ui/material_ui.dart';

import '../../core/walking_map.dart';
import '../../domain/models/journey.dart';
import '../../domain/models/station.dart';
import '../../domain/vi_text.dart';
import '../../services/db_gleis_service.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/journey_charts.dart';
import '../widgets/leg_timeline.dart';
import '../widgets/status_chip.dart';
import '../widgets/sub_app_bar.dart';
import '../widgets/timeline.dart';
import '../widgets/transfer_warning.dart';
import '../widgets/walking_map_button.dart';

/// Chi tiết một lộ trình dạng dòng thời gian (Reiseplan):
/// giờ bên trái, đường nối màu tuyến ở giữa, ga + đường ray bên phải.
class JourneyDetailScreen extends StatefulWidget {
  const JourneyDetailScreen({
    super.key,
    required this.journey,
    required this.from,
    required this.to,
    required this.nav,
    this.now,
    this.gleisService,
    this.onJourneyUpdated,
  });

  final Journey journey;
  final Station from;
  final Station to;
  final AppNavigator nav;
  final DateTime? now;
  final DbGleisService? gleisService;
  final void Function(Journey updated)? onJourneyUpdated;

  @override
  State<JourneyDetailScreen> createState() => _JourneyDetailScreenState();
}

class _JourneyDetailScreenState extends State<JourneyDetailScreen> {
  late Journey _journey = widget.journey;

  @override
  void initState() {
    super.initState();
    _refreshGleis();
  }

  Future<void> _refreshGleis() async {
    final svc = widget.gleisService;
    if (svc == null) return;
    final updated = await svc.enrichJourney(_journey, onlyMissing: false);
    if (!mounted || identical(updated, _journey)) return;
    setState(() => _journey = updated);
    widget.onJourneyUpdated?.call(updated);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = _journey;
    final from = widget.from;
    final to = widget.to;
    final nav = widget.nav;
    final cancelled = j.status == JourneyStatus.cancelled;
    final dateLabel = journeyDateLabel(j, now: widget.now);

    final rows = <Widget>[];
    var transferIndex = 0;
    var transitSeen = 0;
    for (var i = 0; i < j.legs.length; i++) {
      final leg = j.legs[i];
      if (leg.isWalk) {
        final isEdge = i == 0 || i == j.legs.length - 1;
        if (isEdge ? isRealWalkingLeg(leg) : leg.durationMin > 0) {
          rows.add(WalkRow(leg: leg));
        }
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
      appBar: const SubAppBar(title: 'Chi tiết lộ trình'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        Text(
                          '${j.departure.actualText} → ${j.arrival.actualText}',
                          style: t.headlineMedium?.copyWith(
                            color: j.departure.isDelayed ? AppColors.danger : AppColors.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (dateLabel != null) JourneyDateBadge(label: dateLabel),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${durationText(j.durationMin)} · ${transfersText(j.transfersCount)}',
                      style: t.bodyLarge?.copyWith(color: AppColors.inkMuted),
                    ),
                    const SizedBox(height: 12),
                    LineBar(legs: j.legs, transfers: j.transfers),
                    const SizedBox(height: 14),
                    JourneyBreakdownChart(journey: j),
                    const SizedBox(height: 14),
                    const Divider(height: 1, thickness: 0.8, color: AppColors.divider),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Từ: ', style: TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: j.legs.first.from.name),
                        ],
                      ),
                      style: t.bodyLarge,
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Đến: ', style: TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: j.legs.last.to.name),
                        ],
                      ),
                      style: t.bodyLarge,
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
            const SizedBox(height: 24),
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
                style: t.headlineSmall,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surfaceLow,
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.divider, width: 1),
              ),
              onPressed: () => nav.openOtherTrains(context, j, from: from, to: to),
              icon: Icon(Icons.update, size: iconSize(context, 22)),
              label: const Text('Tìm chuyến khác'),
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
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.transfer_within_a_station, size: iconSize(context, 24), color: AppColors.primary),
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
                const SizedBox(height: 6),
                TransferSafetyBar(transfer: tr),
              ],
            ),
    );
  }
}

/// Chặng đi bộ: đường nét đứt màu xám; chỉ hiện nút bản đồ khi cần đi bộ giữa hai địa điểm khác nhau.
class WalkRow extends StatelessWidget {
  const WalkRow({super.key, required this.leg, this.mapLauncher});
  final Leg leg;
  final MapUrlLauncher? mapLauncher;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dist = leg.distanceM != null && leg.distanceM! > 0 ? ' (${leg.distanceM} m)' : '';
    final sameStation = isSameStationWalk(leg);
    final prefix = sameStation
        ? 'Đi bộ ${durationText(leg.durationMin)}$dist '
        : 'Đi bộ ${durationText(leg.durationMin)}$dist đến ';
    final target = sameStation ? 'sang cửa khác' : leg.to.name.trim();
    return TimelineRow(
      dashed: true,
      topColor: AppColors.outline,
      bottomColor: AppColors.outline,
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.directions_walk, size: iconSize(context, 26), color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: prefix),
                      TextSpan(
                        text: target,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  style: t.bodyLarge?.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
          if (!sameStation) ...[
            const SizedBox(height: 10),
            WalkingMapButton(
              origin: isWalkFromCurrentLocation(leg) ? null : leg.from,
              destination: leg.to,
              launcher: mapLauncher,
            ),
          ],
        ],
      ),
    );
  }
}
