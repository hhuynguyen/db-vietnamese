import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Khung cảnh báo nổi bật kèm nút "Tìm lộ trình thay thế" ngay bên dưới nội dung.
/// [severe] = đỏ (hủy chuyến / lỡ chuyến nối), ngược lại = vàng cam (chuyển tàu gấp).
class AlertPanel extends StatelessWidget {
  const AlertPanel({super.key, required this.message, required this.severe, required this.onFindAlternative});

  final String message;
  final bool severe;
  final VoidCallback onFindAlternative;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final fg = severe ? AppColors.danger : AppColors.warn;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: severe ? AppColors.dangerSoft : AppColors.warnSoft,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: severe ? AppColors.danger : AppColors.warnBorder, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_rounded, color: fg, size: iconSize(context, 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: t.bodyMedium?.copyWith(color: fg, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: fg,
                foregroundColor: Colors.white,
                minimumSize: const Size(Touch.min, Touch.min),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              onPressed: onFindAlternative,
              icon: Icon(Icons.alt_route, size: iconSize(context, 20)),
              label: const Text('Tìm lộ trình thay thế'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cảnh báo cho một lần đổi tàu cần chú ý (< 5 phút hoặc đã lỡ).
class TransferWarning extends StatelessWidget {
  const TransferWarning({super.key, required this.transfer, required this.onFindAlternative});
  final Transfer transfer;
  final VoidCallback onFindAlternative;

  @override
  Widget build(BuildContext context) =>
      AlertPanel(message: transferWarningText(transfer), severe: transfer.missed, onFindAlternative: onFindAlternative);
}
