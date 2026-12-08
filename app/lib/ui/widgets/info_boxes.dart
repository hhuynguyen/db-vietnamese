import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Nguồn dữ liệu + lời miễn trừ trách nhiệm, hiển thị cuối mỗi danh sách kết quả.
class SourceFooter extends StatelessWidget {
  const SourceFooter({super.key, this.sourceText, this.disclaimer});
  final String? sourceText;
  final String? disclaimer;

  static const defaultSource =
      'Dữ liệu giao thông: Transitous (transitous.org) – tổng hợp từ dữ liệu mở '
      'của các hãng vận tải và DELFI. Địa danh: © OpenStreetMap contributors.';
  static const defaultDisclaimer =
      'Giờ tàu, đường ray và tình trạng trễ có thể thay đổi bất cứ lúc nào. '
      'Vui lòng luôn kiểm tra lại bảng điện tử và loa thông báo tại ga.';

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: AppColors.inkMuted, size: 24),
              const SizedBox(width: 10),
              Expanded(child: Text(disclaimer?.isNotEmpty == true ? disclaimer! : defaultDisclaimer, style: style)),
            ],
          ),
          const SizedBox(height: 10),
          Text(sourceText ?? defaultSource, style: style),
        ],
      ),
    );
  }
}

/// Hộp thông báo lỗi/ghi chú với nút thử lại tùy chọn.
class MessageBox extends StatelessWidget {
  const MessageBox({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.wifi_off,
    this.actionLabel = 'Thử lại',
    this.actionIcon = Icons.refresh,
  });
  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  /// Chữ và biểu tượng của nút dưới thông báo (mặc định "Thử lại").
  final String actionLabel;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.danger, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.danger, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger, width: 2),
                  backgroundColor: AppColors.surface,
                ),
                onPressed: onRetry,
                icon: Icon(actionIcon, size: iconSize(context, 26)),
                label: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
