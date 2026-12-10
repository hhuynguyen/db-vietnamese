import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/walking_map.dart';
import '../../data/api/proxy_api_client.dart';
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
  late DateTime _now = widget.now ?? DateTime.now();
  Timer? _progressTimer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refreshGleis();
    if (widget.now == null) {
      _progressTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshGleis() async {
    final svc = widget.gleisService;
    if (svc == null) return;
    final updated = await svc.enrichJourney(_journey, onlyMissing: false);
    if (!mounted || identical(updated, _journey)) return;
    setState(() => _journey = updated);
    widget.onJourneyUpdated?.call(updated);
  }

  Future<void> _reloadJourney() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _now = widget.now ?? DateTime.now();
    });
    try {
      final depTime = _journey.departure.planned ?? _journey.departure.actual;
      final res = await widget.nav.repo.findJourneys(
        from: widget.from,
        to: widget.to,
        time: depTime,
        modes: widget.nav.modes,
        excludeFlixBus: widget.nav.excludeFlixBus,
        forceRefresh: true,
      );
      Journey? matched;
      for (final candidate in res.journeys) {
        if (candidate.id == _journey.id) {
          matched = candidate;
          break;
        }
      }
      matched ??= res.journeys.cast<Journey?>().firstWhere(
        (c) =>
            c != null &&
            c.departure.plannedText == _journey.departure.plannedText &&
            c.firstTransit?.lineName == _journey.firstTransit?.lineName,
        orElse: () => null,
      );
      if (mounted && matched != null) {
        setState(() => _journey = matched!);
        widget.onJourneyUpdated?.call(matched);
      }
      await _refreshGleis();
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không làm mới được dữ liệu chuyến tàu. Vui lòng thử lại sau.')),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  List<Widget> _buildTimelineRows(Journey j) {
    final entries = <_DetailEntry>[];
    var transferIndex = 0;
    var transitSeen = 0;
    Leg? lastTransitLeg;
    for (var i = 0; i < j.legs.length; i++) {
      final leg = j.legs[i];
      if (leg.isWalk) {
        final isEdge = i == 0 || i == j.legs.length - 1;
        if (isEdge ? isRealWalkingLeg(leg) : leg.durationMin > 0) {
          final walkEnd = effectiveTimePoint(leg.to.time);
          final passed = lastTransitLeg != null
              ? LegProgress.compute(lastTransitLeg, _now).phase == LegProgressPhase.completed
              : (walkEnd != null && !_now.toUtc().isBefore(walkEnd));
          entries.add(_WalkEntry(leg, passed: passed));
        }
        continue;
      }
      if (transitSeen > 0 && transferIndex < j.transfers.length) {
        final tr = j.transfers[transferIndex++];
        final prevPassed = lastTransitLeg != null &&
            LegProgress.compute(lastTransitLeg, _now).phase == LegProgressPhase.completed;
        entries.add(_TransferEntry(tr, passed: prevPassed));
      }
      transitSeen++;
      entries.add(_TransitEntry(leg));
      lastTransitLeg = leg;
    }

    Color connectorColor(bool passed) =>
        passed ? AppColors.primary.withValues(alpha: 0.55) : AppColors.outline.withValues(alpha: 0.55);

    final rows = <Widget>[];
    var i = 0;
    while (i < entries.length) {
      final current = entries[i];
      if (current is _TransitEntry) {
        rows.add(
          LegTimeline(
            leg: current.leg,
            now: _now,
            hasPrevTransfer: i > 0 && entries[i - 1] is! _TransitEntry,
            hasNextTransfer: i + 1 < entries.length && entries[i + 1] is! _TransitEntry,
            prevConnectorPassed: i > 0 && entries[i - 1].passed,
            nextConnectorPassed: i + 1 < entries.length && entries[i + 1].passed,
          ),
        );
        i++;
        continue;
      }

      // Gom toàn bộ các phần tử nối (đi bộ / đổi tàu) liên tiếp vào một khối duy nhất
      // để chuỗi chấm tròn và nhãn thời gian căn giữa đồng nhất trên toàn bộ đoạn nối.
      final connectorGroup = <_DetailEntry>[];
      while (i < entries.length && entries[i] is! _TransitEntry) {
        connectorGroup.add(entries[i]);
        i++;
      }
      final anyPassed = connectorGroup.any((e) => e.passed);
      rows.add(
        _TransferConnectorBlock(
          entries: connectorGroup,
          connectorColor: connectorColor(anyPassed),
          onFindAlternative: (tr) => widget.nav.openAlternative(context, j, tr, from: widget.from, to: widget.to),
        ),
      );
    }
    return rows;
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
    final phase = journeyRunPhase(j, _now);
    final occupancy = cancelled ? null : estimateJourneyOccupancy(j);
    final rows = _buildTimelineRows(j);

    return Scaffold(
      appBar: SubAppBar(
        title: 'Chi tiết lộ trình',
        onRefresh: _reloadJourney,
        refreshing: _refreshing,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _reloadJourney,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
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
                          if (occupancy != null) OccupancyBadge(level: occupancy),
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
      ),
    );
  }
}

sealed class _DetailEntry {
  const _DetailEntry({this.passed = false});
  final bool passed;
}

class _WalkEntry extends _DetailEntry {
  const _WalkEntry(this.leg, {super.passed});
  final Leg leg;
}

class _TransferEntry extends _DetailEntry {
  const _TransferEntry(this.transfer, {super.passed});
  final Transfer transfer;
}

class _TransitEntry extends _DetailEntry {
  const _TransitEntry(this.leg);
  final Leg leg;
}

/// Khối chuyển tiếp thống nhất giữa 2 chặng tàu (gom đi bộ và/hoặc đổi tàu):
/// - Cột trái: căn giữa hoàn toàn theo chiều dọc (`Alignment.centerRight`) so với chiều cao khối.
/// - Cột giữa: vẽ một chuỗi chấm tròn đều tuyệt đối bằng [UniformDottedRailPainter], không bị lệch nhịp bởi text.
/// - Cột phải: nội dung đi bộ / thông tin đổi tàu (đã bỏ thanh ngang độ thoải mái).
class _TransferConnectorBlock extends StatelessWidget {
  const _TransferConnectorBlock({
    required this.entries,
    required this.connectorColor,
    required this.onFindAlternative,
  });

  final List<_DetailEntry> entries;
  final Color connectorColor;
  final void Function(Transfer transfer) onFindAlternative;

  int? _displayMinutes() {
    for (final e in entries) {
      if (e is _WalkEntry && e.leg.durationMin > 0) return e.leg.durationMin;
    }
    for (final e in entries) {
      if (e is _TransferEntry && e.transfer.minutes >= 0) return e.transfer.minutes;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final minutes = _displayMinutes();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: TimelineRow.timeWidth(context),
            child: Align(
              alignment: Alignment.centerRight,
              child: minutes != null
                  ? Semantics(
                      label: durationText(minutes),
                      excludeSemantics: true,
                      child: Text(
                        compactDurationText(minutes),
                        textAlign: TextAlign.right,
                        maxLines: 2,
                        softWrap: true,
                        style: t.bodyMedium?.copyWith(
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          SizedBox(
            width: 36,
            child: CustomPaint(
              painter: UniformDottedRailPainter(color: connectorColor),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    switch (entries[i]) {
                      _WalkEntry(:final leg) => _WalkContent(leg: leg),
                      _TransferEntry(:final transfer) => _TransferContent(
                        transfer: transfer,
                        onFindAlternative: () => onFindAlternative(transfer),
                      ),
                      _TransitEntry() => const SizedBox.shrink(),
                    },
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferContent extends StatelessWidget {
  const _TransferContent({required this.transfer, required this.onFindAlternative});
  final Transfer transfer;
  final VoidCallback onFindAlternative;

  @override
  Widget build(BuildContext context) {
    if (transfer.needsAttention) {
      return TransferWarning(transfer: transfer, onFindAlternative: onFindAlternative);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.transfer_within_a_station, size: iconSize(context, 24), color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Đổi tàu (Umstieg) – có ${transfer.minutes} phút',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _WalkContent extends StatelessWidget {
  const _WalkContent({required this.leg, this.mapLauncher});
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
    return Column(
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
    );
  }
}

/// Đổi tàu giữa hai chặng (giữ lại cho các bài kiểm thử/tái sử dụng độc lập).
class TransferRow extends StatelessWidget {
  const TransferRow({super.key, required this.transfer, required this.onFindAlternative, this.connectorColor});
  final Transfer transfer;
  final VoidCallback onFindAlternative;
  final Color? connectorColor;

  @override
  Widget build(BuildContext context) {
    final lineColor = connectorColor ?? AppColors.outline.withValues(alpha: 0.55);
    return TimelineRow(
      dashed: true,
      topColor: lineColor,
      bottomColor: lineColor,
      timeAlignment: Alignment.centerRight,
      time: transfer.minutes >= 0
          ? Text(
              compactDurationText(transfer.minutes),
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.inkMuted,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          : null,
      content: _TransferContent(transfer: transfer, onFindAlternative: onFindAlternative),
    );
  }
}

/// Chặng đi bộ (giữ lại cho các bài kiểm thử/tái sử dụng độc lập, chẳng hạn walking_map_test.dart).
class WalkRow extends StatelessWidget {
  const WalkRow({super.key, required this.leg, this.mapLauncher, this.connectorColor});
  final Leg leg;
  final MapUrlLauncher? mapLauncher;
  final Color? connectorColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final lineColor = connectorColor ?? AppColors.outline.withValues(alpha: 0.55);
    return TimelineRow(
      dashed: true,
      topColor: lineColor,
      bottomColor: lineColor,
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
      content: _WalkContent(leg: leg, mapLauncher: mapLauncher),
    );
  }
}
