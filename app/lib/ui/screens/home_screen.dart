import 'package:material_ui/material_ui.dart';

import '../../data/repositories/journey_repository.dart';
import '../../domain/models/station.dart';
import '../../state/journey_search_controller.dart';
import '../../state/settings_controller.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../widgets/info_boxes.dart';
import '../widgets/journey_card.dart';
import '../widgets/journey_charts.dart';
import '../widgets/liquid_tab_bar.dart';
import '../widgets/search_panel.dart';
import 'station_picker_screen.dart';

/// Tab "Tra Tàu": lời mở đầu, khung tìm kiếm, danh sách kết quả.
/// Thanh tiêu đề và thanh điều hướng dưới nằm ở [MainShell].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repo, required this.settings, required this.search});

  final JourneyRepository repo;
  final SettingsController settings;
  final JourneySearchController search;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _resultsKey = GlobalKey();

  /// Tạo mới mỗi lần để lộ trình thay thế dùng đúng loại tàu đang chọn.
  AppNavigator get _nav => AppNavigator(
    repo: widget.repo,
    settings: widget.settings,
    modes: _search.modes,
    excludeFlixBus: _search.excludeFlixBus,
    gleisService: _search.gleisService,
  );

  JourneySearchController get _search => widget.search;

  bool _picking = false;

  /// Chặn bấm đúp mở chồng hai màn hình chọn ga.
  Future<Station?> _pickStation(String title) async {
    if (_picking) return null;
    _picking = true;
    try {
      return await Navigator.of(context).push<Station>(
        MaterialPageRoute(
          builder: (_) => StationPickerScreen(title: title, repo: widget.repo, settings: widget.settings),
        ),
      );
    } finally {
      _picking = false;
    }
  }

  /// "Chọn Ngày Giờ": chọn ngày trước (lịch lớn), rồi chọn giờ (đồng hồ 24 giờ).
  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final current = _search.departureTime ?? now;
    final today = DateTime(now.year, now.month, now.day);
    final day = await showDatePicker(
      context: context,
      initialDate: current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: 'CHỌN NGÀY ĐI',
      cancelText: 'Hủy',
      confirmText: 'Tiếp tục',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (day == null || !mounted) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: 'CHỌN GIỜ ĐI',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      hourLabelText: 'Giờ',
      minuteLabelText: 'Phút',
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked == null) return;
    var t = DateTime(day.year, day.month, day.day, picked.hour, picked.minute);
    _search.setDepartureTime(t);
  }

  Future<void> _runSearch() async {
    await _search.search();
    if (!mounted) return;
    // Đợi khung hình kế tiếp (khi danh sách kết quả đã dựng xong) rồi mới cuộn tới.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _resultsKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.02);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: Listenable.merge([_search, widget.settings]),
      builder: (context, _) {
        final s = _search;
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: s.canSearch || (s.from != null && s.to != null) ? s.refresh : () async {},
          child: ListView(
            key: const Key('search-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 16, 16, FloatingChromeInsets.bottomOf(context)),
          children: [
            SearchPanel(
              search: s,
              settings: widget.settings,
              onPickFrom: () async {
                final st = await _pickStation('Chọn ga đi');
                if (st != null) s.setFrom(st);
              },
              onPickTo: () async {
                final st = await _pickStation('Chọn ga đến');
                if (st != null) s.setTo(st);
              },
              onPickLater: _pickDateTime,
              onSearch: _runSearch,
            ),
            const SizedBox(height: 20),
            SizedBox(key: _resultsKey, height: 0),
            if (s.loading && s.journeys.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    const CircularProgressIndicator(strokeWidth: 5),
                    const SizedBox(height: 14),
                    Text('Đang tìm chuyến tàu…', style: t.bodyLarge),
                  ],
                ),
              ),
            if (s.error != null) ...[
              MessageBox(message: s.error!, onRetry: s.from != null && s.to != null ? _runSearch : null),
              const SizedBox(height: 16),
            ],
            if (s.showingStale && s.lastResult != null) ...[
              Text(
                'Đang hiển thị kết quả lần trước '
                '(lúc ${TimeOfDay.fromDateTime(s.lastResult!.fetchedAt.toLocal()).format(context)}).',
                style: t.bodyLarge?.copyWith(color: AppColors.change, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
            ],
            if (s.journeys.isNotEmpty && s.from != null && s.to != null) ...[
              Semantics(header: true, child: Text('${s.journeys.length} chuyến phù hợp', style: t.titleLarge)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('load-earlier-button'),
                onPressed: s.loadingEarlier ? null : s.loadEarlier,
                icon: s.loadingEarlier
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
                    : const Icon(Icons.expand_less, size: 26),
                label: Text(s.loadingEarlier ? 'Đang tải…' : 'Xem các chuyến sớm hơn'),
              ),
              const SizedBox(height: 12),
              if (s.journeys.length >= 2) ...[
                JourneyComparisonChart(
                  journeys: s.journeys,
                  onSelectJourney: (j) => _nav.openDetails(
                    context,
                    j,
                    from: s.from!,
                    to: s.to!,
                    onJourneyUpdated: s.applyUpdatedJourney,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              for (final j in s.journeys) ...[
                JourneyCard(
                  journey: j,
                  onDetails: () =>
                      _nav.openDetails(context, j, from: s.from!, to: s.to!, onJourneyUpdated: s.applyUpdatedJourney),
                  onFindAlternative: (tr) => _nav.openAlternative(context, j, tr, from: s.from!, to: s.to!),
                ),
                const SizedBox(height: 16),
              ],
              if (s.lastResult?.laterCursor != null)
                OutlinedButton.icon(
                  onPressed: s.loadingMore ? null : s.loadLater,
                  icon: s.loadingMore
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
                      : const Icon(Icons.expand_more, size: 28),
                  label: Text(s.loadingMore ? 'Đang tải…' : 'Xem các chuyến muộn hơn'),
                ),
            ],
            const SizedBox(height: 8),
            SourceFooter(sourceText: s.lastResult?.sourceText, disclaimer: s.lastResult?.disclaimer),
          ],
          ),
        );
      },
    );
  }
}
