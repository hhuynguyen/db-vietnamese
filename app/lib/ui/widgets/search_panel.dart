import 'package:material_ui/material_ui.dart';

import '../../data/location/location_service.dart';
import '../../state/journey_search_controller.dart';
import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'info_boxes.dart';
import 'search_options.dart';
import 'station_field.dart';

/// Khung tìm kiếm hợp nhất: Ga đi + Ga đến (kèm nút Đổi chiều), vị trí hiện tại,
/// giờ khởi hành, các nút tích loại tàu và nút lớn TÌM CHUYẾN TÀU trong một thẻ gọn.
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Material(
                    color: AppColors.surfaceLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: const BorderSide(color: AppColors.outline, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StationRow(
                          label: 'Ga đi',
                          labelDe: 'Abfahrt',
                          station: search.from,
                          icon: Icons.trip_origin,
                          iconColor: AppColors.primary,
                          onTap: onPickFrom,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                        const Divider(height: 1, thickness: 1, color: AppColors.divider),
                        StationRow(
                          label: 'Ga đến',
                          labelDe: 'Ankunft',
                          station: search.to,
                          icon: Icons.location_on,
                          iconColor: AppColors.danger,
                          onTap: onPickTo,
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(6)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Đổi chiều',
                  child: Semantics(
                    button: true,
                    label: 'Đổi chiều',
                    excludeSemantics: true,
                    child: Material(
                      color: AppColors.surfaceLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                        side: const BorderSide(color: AppColors.outline, width: 1),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: search.swap,
                        child: const SizedBox(
                          width: 48,
                          height: 64,
                          child: Icon(Icons.swap_vert, size: 26, color: AppColors.ink),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (search.canUseLocation) ...[
              const SizedBox(height: 12),
              _MyLocationButton(search: search),
            ],
            const SizedBox(height: 12),
            DepartureTimeRow(
              time: search.departureTime,
              onNow: () => search.setDepartureTime(null),
              onLater: onPickLater,
            ),
            const SizedBox(height: 12),
            TransitModeChips(
              selected: search.modes,
              onToggle: search.toggleMode,
              excludeFlixBus: search.excludeFlixBus,
              onToggleExcludeFlixBus: search.toggleExcludeFlixBus,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
              onPressed: search.loading ? null : onSearch,
              icon: search.loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                    )
                  : bigText
                  ? const SizedBox.shrink()
                  : const Icon(Icons.search, size: 26),
              label: Text(
                search.loading ? 'ĐANG TÌM…' : 'TÌM CHUYẾN TÀU',
                style: t.labelLarge?.copyWith(color: AppColors.onPrimary, letterSpacing: 0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nút "Dùng vị trí hiện tại" + thông báo lỗi (kèm nút mở cài đặt nếu cần).
class _MyLocationButton extends StatelessWidget {
  const _MyLocationButton({required this.search});
  final JourneySearchController search;

  @override
  Widget build(BuildContext context) {
    final active = search.from?.isMyLocation ?? false;
    final err = search.locationError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          key: const Key('use-my-location'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(Touch.min),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            foregroundColor: AppColors.ok,
            backgroundColor: AppColors.okSoft,
            side: BorderSide(color: AppColors.secondary, width: active ? 2 : 1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          onPressed: search.locating ? null : search.useCurrentLocation,
          icon: search.locating
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
              : Icon(Icons.my_location, size: iconSize(context, 20)),
          label: Text(
            search.locating
                ? 'Đang tìm vị trí của bạn…'
                : active
                ? 'Đang dùng vị trí hiện tại (bấm để cập nhật)'
                : 'Dùng vị trí hiện tại',
            textAlign: TextAlign.center,
          ),
        ),
        if (err != null) ...[
          const SizedBox(height: 10),
          MessageBox(
            message: err.message,
            icon: Icons.location_off,
            onRetry: err.fix == LocationFix.none ? null : search.openLocationFix,
            actionIcon: Icons.settings,
            actionLabel: err.fix == LocationFix.openLocationSettings ? 'Mở cài đặt Vị trí' : 'Mở cài đặt ứng dụng',
          ),
        ],
      ],
    );
  }
}
