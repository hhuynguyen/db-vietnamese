import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum ChipTone { ok, danger, change, neutral }

/// Nhãn trạng thái: luôn có biểu tượng + chữ (không chỉ dựa vào màu).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.text,
    required this.tone,
    this.icon,
    this.solid = false,
    this.plain = false,
  });

  final String text;
  final ChipTone tone;
  final IconData? icon;

  /// Nền đặc (dùng cho "Hủy chuyến") để nổi bật nhất.
  final bool solid;

  /// Dạng chữ gọn không đóng khung (dùng trên thẻ chuyến theo Design System).
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      ChipTone.ok => (AppColors.ok, AppColors.okSoft),
      ChipTone.danger => (AppColors.danger, AppColors.dangerSoft),
      ChipTone.change => (AppColors.change, AppColors.changeSoft),
      ChipTone.neutral => (AppColors.inkMuted, AppColors.background),
    };
    final textColor = solid ? Colors.white : fg;
    final defaultIcon = switch (tone) {
      ChipTone.ok => Icons.check_circle,
      ChipTone.danger => Icons.error,
      ChipTone.change => Icons.swap_horiz,
      ChipTone.neutral => Icons.schedule,
    };
    if (plain) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: solid ? fg : bg,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon ?? defaultIcon, color: textColor, size: iconSize(context, 18)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: textColor, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: solid ? fg : bg,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: solid ? null : Border.all(color: fg.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? defaultIcon, color: textColor, size: iconSize(context, 20)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: textColor, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nhãn ngày ("09.12.2026") hiện cạnh giờ đi/đến khi chuyến tàu rơi vào ngày khác hôm nay.
class JourneyDateBadge extends StatelessWidget {
  const JourneyDateBadge({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today, size: iconSize(context, 15), color: AppColors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
