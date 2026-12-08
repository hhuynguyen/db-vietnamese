import 'package:material_ui/material_ui.dart';

import '../../domain/models/station.dart';
import '../../state/journey_search_controller.dart';
import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'search_options.dart';
import 'station_field.dart';

/// Khung tìm kiếm theo mockup: thẻ Ga đi (+ chọn nhanh) → Đổi chiều → Ga đến,
/// rồi "Thời gian đi", "Loại tàu / Verkehrsmittel" và nút lớn TÌM CHUYẾN TÀU.
class SearchPanel extends StatelessWidget {
  const SearchPanel({
    super.key,
    required this.search,
    required this.settings,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onPickLater,
    required this.onSearch,
  });

  final JourneySearchController search;
  final SettingsController settings;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final VoidCallback onPickLater;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StationField(label: 'Ga đi', labelDe: 'Abfahrt', station: search.from, onTap: onPickFrom),
                const SizedBox(height: 10),
                Text('Chọn nhanh ga quen thuộc:', style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final s in settings.quickStations.take(4))
                      _QuickStation(
                        station: s,
                        selected: search.from?.sameAs(s) ?? false,
                        onTap: () => search.setFrom(s),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Center(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      side: const BorderSide(color: AppColors.outline, width: 1.5),
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: search.swap,
                    icon: Icon(Icons.swap_horiz, size: iconSize(context, 26)),
                    label: const Text('Đổi chiều'),
                  ),
                ),
                const SizedBox(height: 6),
                StationField(label: 'Ga đến', labelDe: 'Ankunft', station: search.to, onTap: onPickTo),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(header: true, child: Text('Thời gian đi', style: t.titleLarge)),
        const SizedBox(height: 10),
        DepartureTimeTiles(
          time: search.departureTime,
          onNow: () => search.setDepartureTime(null),
          onLater: onPickLater,
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'Loại tàu'),
                TextSpan(
                  text: ' / Verkehrsmittel',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            style: t.titleLarge,
          ),
        ),
        const SizedBox(height: 4),
        Text('Có thể chọn nhiều loại tàu.', style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
        const SizedBox(height: 10),
        TransitModeChips(selected: search.modes, onToggle: search.toggleMode),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
          onPressed: search.loading ? null : onSearch,
          icon: search.loading
              ? const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                )
              : bigText
              ? const SizedBox.shrink() // chữ rất lớn: bỏ biểu tượng để "TÌM CHUYẾN TÀU" nằm gọn một dòng
              : const Icon(Icons.search, size: 30),
          label: Text(
            search.loading ? 'ĐANG TÌM…' : 'TÌM CHUYẾN TÀU',
            style: t.titleLarge?.copyWith(color: Colors.white, letterSpacing: 0.3),
          ),
        ),
      ],
    );
  }
}

class _QuickStation extends StatelessWidget {
  const _QuickStation({required this.station, required this.selected, required this.onTap});
  final Station station;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Chọn ${station.name} làm ga đi',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primary : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Touch.min),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                station.name,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: selected ? AppColors.onPrimary : AppColors.primary, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
