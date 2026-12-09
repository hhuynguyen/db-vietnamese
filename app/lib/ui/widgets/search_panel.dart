import 'package:material_ui/material_ui.dart';

import '../../data/location/location_service.dart';
import '../../domain/vi_text.dart';
import '../../state/journey_search_controller.dart';
import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'disclosure_section.dart';
import 'info_boxes.dart';
import 'search_options.dart';
import 'station_field.dart';

/// Khung tìm kiếm hợp nhất chuẩn Apple HIG: Ga đi + Ga đến (kèm nút Đổi chiều), vị trí hiện tại,
/// tùy chọn giờ đi & loại tàu ẩn gọn trong mục xổ ra, và nút chính TÌM CHUYẾN TÀU.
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
    final timeLabel = search.departureTime == null ? 'Đi bây giờ' : dateTimeText(search.departureTime!);
    final modeLabel = search.slowOnly ? 'Tàu chậm (D-Ticket)' : 'Tàu nhanh';

    final innerRadius = Radii.concentric(Radii.card, 12);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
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
                      borderRadius: BorderRadius.circular(innerRadius),
                      side: const BorderSide(color: AppColors.divider, width: 0.8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StationRow(
                          label: 'Ga đi',
                          station: search.from,
                          icon: Icons.trip_origin,
                          iconColor: AppColors.primary,
                          onTap: onPickFrom,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(innerRadius)),
                        ),
                        const Divider(height: 1, thickness: 0.8, color: AppColors.divider),
                        StationRow(
                          label: 'Ga đến',
                          station: search.to,
                          icon: Icons.location_on,
                          iconColor: AppColors.ink,
                          onTap: onPickTo,
                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(innerRadius)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Đổi chiều',
                  child: Semantics(
                    button: true,
                    label: 'Đổi chiều',
                    excludeSemantics: true,
                    child: Material(
                      color: AppColors.surfaceLow,
                      shape: const CircleBorder(
                        side: BorderSide(color: AppColors.divider, width: 0.8),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: search.swap,
                        child: const SizedBox(
                          width: Touch.min,
                          height: Touch.min,
                          child: Icon(Icons.swap_vert, size: 24, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (search.canUseLocation) ...[
              const SizedBox(height: 10),
              _MyLocationButton(search: search),
            ],
            const SizedBox(height: 10),
            AppleDisclosure(
              title: '$timeLabel · $modeLabel',
              subtitle: 'Tùy chọn giờ đi & loại tàu',
              icon: Icons.tune,
              compact: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DepartureTimeRow(
                    time: search.departureTime,
                    onNow: () => search.setDepartureTime(null),
                    onLater: onPickLater,
                  ),
                  const SizedBox(height: 10),
                  TransitModeChips(
                    slowOnly: search.slowOnly,
                    onSelectSlowOnly: search.setSlowOnly,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(Touch.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(innerRadius)),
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
                  : const Icon(Icons.search, size: 24),
              label: Text(
                search.loading ? 'ĐANG TÌM…' : 'TÌM CHUYẾN TÀU',
                style: t.labelLarge?.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w700),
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
            side: BorderSide(
              color: active ? AppColors.ok : AppColors.ok.withValues(alpha: 0.25),
              width: active ? 1.5 : 0.8,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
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
