import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Thanh tiêu đề chung cho các màn hình phụ: nút "Quay lại" có viền và tiêu đề trang.
class SubAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SubAppBar({super.key, required this.title, this.onRefresh, this.refreshing = false});

  final String title;
  final VoidCallback? onRefresh;
  final bool refreshing;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: Container(
            height: 64,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.divider, width: 0.8)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Tooltip(
                  message: 'Quay lại',
                  child: Semantics(
                    button: true,
                    label: 'Quay lại',
                    excludeSemantics: true,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(Radii.control),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.control),
                        onTap: () => Navigator.of(context).pop(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: Touch.min),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.chevron_left, size: 28, color: AppColors.primary),
                                Text(
                                  'Quay lại',
                                  style: t.labelLarge?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleLarge?.copyWith(color: AppColors.ink),
                    ),
                  ),
                ),
                if (onRefresh != null) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Làm mới chuyến tàu',
                    child: Semantics(
                      button: true,
                      label: 'Làm mới chuyến tàu',
                      excludeSemantics: true,
                      child: Material(
                        color: AppColors.surfaceLow,
                        shape: const CircleBorder(
                          side: BorderSide(color: AppColors.divider, width: 0.8),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: const Key('detail-reload-button'),
                          onTap: refreshing ? null : onRefresh,
                          child: SizedBox(
                            width: Touch.min,
                            height: Touch.min,
                            child: Center(
                              child: refreshing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
                                    )
                                  : const Icon(Icons.refresh_rounded, size: 24, color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
