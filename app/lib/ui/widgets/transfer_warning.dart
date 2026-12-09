import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Khung cảnh báo nổi bật kèm nút "Tìm lộ trình thay thế" ngay bên dưới nội dung.
/// [severe] = đỏ (hủy chuyến / lỡ chuyến nối), ngược lại = vàng cam (chuyển tàu gấp).
class AlertPanel extends StatelessWidget {
  const AlertPanel({
    super.key,
    required this.message,
    required this.severe,
    required this.onFindAlternative,
    this.plain = false,
  });

  final String message;
  final bool severe;
  final VoidCallback onFindAlternative;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final fg = severe ? AppColors.danger : AppColors.warn;
    final content = Column(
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
                style: (plain ? t.bodyLarge : t.bodyMedium)?.copyWith(
                  color: fg,
                  fontWeight: plain ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: plain ? 10 : 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: fg,
            foregroundColor: Colors.white,
            minimumSize: const Size(Touch.min, Touch.min),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
          ),
          onPressed: onFindAlternative,
          icon: Icon(Icons.alt_route, size: iconSize(context, 20)),
          label: const Text('Tìm lộ trình thay thế'),
        ),
      ],
    );
    return Semantics(
      container: true,
      child: plain
          ? Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: severe ? AppColors.dangerSoft : AppColors.warnSoft,
                borderRadius: BorderRadius.circular(Radii.control),
              ),
              child: content,
            )
          : Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: severe ? AppColors.dangerSoft : AppColors.warnSoft,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: (severe ? AppColors.danger : AppColors.warnBorder).withValues(alpha: 0.35), width: 1),
              ),
              child: content,
            ),
    );
  }
}

/// Cảnh báo cho một lần đổi tàu cần chú ý (< 5 phút hoặc đã lỡ).
class TransferWarning extends StatelessWidget {
  const TransferWarning({super.key, required this.transfer, required this.onFindAlternative, this.plain = false});
  final Transfer transfer;
  final VoidCallback onFindAlternative;
  final bool plain;

  @override
  Widget build(BuildContext context) => AlertPanel(
    message: transferWarningText(transfer),
    severe: transfer.missed,
    onFindAlternative: onFindAlternative,
    plain: plain,
  );
}
