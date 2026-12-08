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
          border: Border(bottom: BorderSide(color: AppColors.divider, width: 1.5)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
              child: const Image(image: AssetImage('assets/brand/logo_mark.png'), semanticLabel: 'Biểu tượng BahnVN'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                header: true,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    AppInfo.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
            FontSizeBar(settings: settings),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Thông tin ứng dụng',
              onPressed: onInfo,
              iconSize: 28,
              color: AppColors.primary,
              constraints: const BoxConstraints(minWidth: Touch.min, minHeight: Touch.primary),
              icon: const Icon(Icons.info_outline),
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
          style: t.labelMedium?.copyWith(color: AppColors.eyebrow, fontWeight: FontWeight.w800, letterSpacing: 0.4),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(title, style: t.headlineSmall?.copyWith(color: AppColors.primary)),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: t.bodyLarge?.copyWith(color: AppColors.inkMuted)),
        ],
      ],
    );
  }
}
