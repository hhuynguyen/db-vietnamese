import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'font_size_bar.dart';

/// Thanh tiêu đề chung: biểu tượng + tên app, và nút Menu (56x56 dp) chứa Cỡ chữ hiển thị & Thông tin ứng dụng.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.settings, required this.onInfo});
  final SettingsController settings;
  final VoidCallback onInfo;

  void _openMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) {
        final t = Theme.of(ctx).textTheme;
        return SafeArea(
          child: ListenableBuilder(
            listenable: settings,
            builder: (ctx, _) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Menu', style: t.titleLarge?.copyWith(color: AppColors.ink)),
                  const SizedBox(height: 12),
                  _MenuItem(
                    icon: Icons.text_fields,
                    title: 'Cỡ chữ hiển thị',
                    subtitle: 'Hiện tại: ${settings.fontLevel.label}',
                    onTap: () {
                      Navigator.pop(ctx);
                      _openFontSizeSheet(context);
                    },
                  ),
                  const SizedBox(height: 8),
                  _MenuItem(
                    icon: Icons.info_outline,
                    title: 'Thông tin ứng dụng',
                    subtitle: 'Nguồn dữ liệu, bản quyền & miễn trừ trách nhiệm',
                    onTap: () {
                      Navigator.pop(ctx);
                      onInfo();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openFontSizeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) {
        final t = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cỡ chữ hiển thị', style: t.titleLarge?.copyWith(color: AppColors.ink)),
                const SizedBox(height: 6),
                Text(
                  'Chọn kích thước chữ dễ đọc nhất: Bình thường (A−), Lớn (A+) hoặc Rất lớn (A++).',
                  style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
                ),
                const SizedBox(height: 16),
                FontSizeBar(settings: settings),
              ],
            ),
          ),
        );
      },
    );
  }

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
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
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
            const SizedBox(width: 8),
            Tooltip(
              message: 'Menu',
              child: Material(
                color: AppColors.surfaceLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(3),
                  side: const BorderSide(color: AppColors.outline, width: 1),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(3),
                  onTap: () => _openMenu(context),
                  child: const SizedBox(
                    width: Touch.primary,
                    height: Touch.primary,
                    child: Icon(Icons.menu, size: 26, color: AppColors.ink),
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

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: const BorderSide(color: AppColors.divider, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(3),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Touch.primary),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 24, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.titleMedium?.copyWith(color: AppColors.ink)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, size: 24, color: AppColors.inkMuted),
              ],
            ),
          ),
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
