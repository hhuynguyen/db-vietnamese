import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/api/proxy_api_client.dart';
import '../../data/repositories/journey_repository.dart';
import '../../domain/models/station.dart';
import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/sub_app_bar.dart';

/// Màn hình tìm ga: gõ tên tiếng Việt/tiếng Đức (có hoặc không có dấu Umlaut),
/// hoặc chọn nhanh ga quen thuộc / ga gần đây.
class StationPickerScreen extends StatefulWidget {
  const StationPickerScreen({super.key, required this.title, required this.repo, required this.settings});

  final String title;
  final JourneyRepository repo;
  final SettingsController settings;

  @override
  State<StationPickerScreen> createState() => _StationPickerScreenState();
}

class _StationPickerScreenState extends State<StationPickerScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Station> _results = const [];
  bool _loading = false;
  String? _error;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(text));
  }

  Future<void> _search(String text) async {
    final q = text.trim();
    final id = ++_requestId;
    if (q.length < 2) {
      setState(() {
        _results = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final found = await widget.repo.searchStations(q);
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = found;
        _error = found.isEmpty
            ? 'Không tìm thấy ga "$q". Bạn thử gõ tên thành phố, ví dụ "München" hoặc "Munich".'
            : null;
      });
    } on AppException catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e.message);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _pick(Station s) {
    widget.settings.rememberRecent(s);
    Navigator.of(context).pop(s);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final query = _controller.text.trim();
    return Scaffold(
      appBar: SubAppBar(title: widget.title),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.settings,
          builder: (context, _) => ListView(
            key: const Key('station-picker-list'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _controller,
                        autofocus: true,
                        style: t.bodyLarge,
                        textInputAction: TextInputAction.search,
                        onChanged: _onChanged,
                        onSubmitted: _search,
                        decoration: InputDecoration(
                          labelText: 'Tên ga hoặc thành phố',
                          hintText: 'Ví dụ: München Hbf',
                          prefixIcon: const Icon(Icons.search, size: 24, color: AppColors.primary),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Xóa chữ',
                                  iconSize: 22,
                                  constraints: const BoxConstraints(minWidth: Touch.min, minHeight: Touch.min),
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _controller.clear();
                                    _search('');
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Có thể gõ không dấu: "Muenchen", "Koeln", "Nuremberg", hoặc "ga trung tâm" thay cho Hbf.',
                        style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 5)),
                ),
              if (_error != null) MessageBox(message: _error!, icon: Icons.search_off),
              if (query.length >= 2 && _results.isNotEmpty) ...[
                const _Heading('KẾT QUẢ TÌM KIẾM'),
                _StationListCard(
                  stations: _results,
                  icon: Icons.train,
                  iconColor: AppColors.primary,
                  settings: widget.settings,
                  onPick: _pick,
                ),
              ] else if (query.length < 2) ...[
                const _Heading('GA QUEN THUỘC'),
                _StationListCard(
                  stations: widget.settings.quickStations,
                  icon: Icons.train,
                  iconColor: AppColors.primary,
                  settings: widget.settings,
                  onPick: _pick,
                ),
                if (widget.settings.recent.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const _Heading('ĐÃ TÌM GẦN ĐÂY'),
                  _StationListCard(
                    stations: widget.settings.recent,
                    icon: Icons.history,
                    iconColor: AppColors.inkMuted,
                    settings: widget.settings,
                    onPick: _pick,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StationListCard extends StatelessWidget {
  const _StationListCard({
    required this.stations,
    required this.icon,
    required this.iconColor,
    required this.settings,
    required this.onPick,
  });

  final List<Station> stations;
  final IconData icon;
  final Color iconColor;
  final SettingsController settings;
  final ValueChanged<Station> onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < stations.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.divider),
            _buildRow(context, t, stations[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, TextTheme t, Station s) {
    final fav = settings.isFavorite(s);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => onPick(s),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 68),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(icon, size: 24, color: iconColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.name, style: t.titleMedium),
                          if (s.city != null && !s.name.contains(s.city!))
                            Text(s.city!, style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: fav ? 'Bỏ khỏi ga quen thuộc' : 'Lưu vào ga quen thuộc',
          iconSize: 26,
          constraints: const BoxConstraints(minWidth: Touch.min, minHeight: Touch.min),
          color: fav ? AppColors.change : AppColors.inkMuted,
          icon: Icon(fav ? Icons.star : Icons.star_border),
          onPressed: () => settings.toggleFavorite(s),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.inkMuted,
          letterSpacing: 0.6,
        ),
      ),
    ),
  );
}
