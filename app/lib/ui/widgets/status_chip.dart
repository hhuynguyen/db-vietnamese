import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum ChipTone { ok, danger, change, neutral }

/// Nhãn trạng thái: luôn có biểu tượng + chữ (không chỉ dựa vào màu).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.text, required this.tone, this.icon, this.solid = false});

  final String text;
  final ChipTone tone;
  final IconData? icon;

  /// Nền đặc (dùng cho "Hủy chuyến") để nổi bật nhất.
  final bool solid;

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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: solid ? fg : bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? defaultIcon, color: textColor, size: iconSize(context, 22)),
          const SizedBox(width: 8),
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
