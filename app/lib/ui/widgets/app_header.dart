import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'font_size_bar.dart';

/// Thanh tiêu đề chung: biểu tượng + tên app, cụm A−/A+/A++ và nút "Thông tin ứng dụng".
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.settings, required this.onInfo});
  final SettingsController settings;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.divider, width: 2)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
              child: const Image(
                image: AssetImage('assets/brand/logo_mark.png'),
                color: AppColors.onPrimary,
                semanticLabel: 'Biểu tượng BahnVN',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    AppInfo.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            FontSizeBar(settings: settings),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Thông tin ứng dụng',
              child: Material(
                color: AppColors.surfaceLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: const BorderSide(color: AppColors.outline, width: 1),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: onInfo,
                  child: const SizedBox(
                    width: Touch.primary,
                    height: Touch.primary,
                    child: Icon(Icons.info_outline, size: 26, color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nhãn mục nhỏ màu đỏ sẫm + tiêu đề lớn + mô tả – phần mở đầu mỗi tab.
class SectionIntro extends StatelessWidget {
  const SectionIntro({super.key, required this.eyebrow, required this.title, this.subtitle});
  final String eyebrow;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: t.labelMedium?.copyWith(color: AppColors.eyebrow, fontWeight: FontWeight.w700, letterSpacing: 0.5),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(title, style: t.headlineMedium?.copyWith(color: AppColors.ink)),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: t.bodyLarge?.copyWith(color: AppColors.inkMuted)),
        ],
      ],
    );
  }
}
