import 'package:material_ui/material_ui.dart';

import '../../domain/models/ticket.dart';
import '../../domain/vi_text.dart';
import '../screens/tickets_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Thẻ một vé: tên vé, người dùng, hạn dùng, ảnh vé, nút "Mở Sáng Màn Hình" và "Xóa Vé".
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.ticket, required this.onBright, required this.onDelete, this.now});
  final Ticket ticket;
  final VoidCallback onBright;
  final VoidCallback onDelete;

  /// Chỉ dùng khi kiểm thử.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final valid = ticket.isValidOn(now ?? DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: AppColors.primary,
                    size: iconSize(context, 28),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ticket.title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      if (ticket.holder != null)
                        Text(ticket.holder!, style: t.headlineSmall?.copyWith(color: AppColors.primary)),
                    ],
                  ),
                ),
              ],
            ),
            if (ticket.validUntil != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: _ValidityChip(valid: valid, until: ticket.validUntil!),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider, width: 1.5),
              ),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: TicketImage(path: ticket.imagePath),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Đưa mã này cho nhân viên soát vé',
                    textAlign: TextAlign.center,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text('Zugbegleiter', style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onBright,
              icon: Icon(Icons.light_mode_outlined, size: iconSize(context, 26)),
              label: const Text('Mở Sáng Màn Hình'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger, width: 1.5),
              ),
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline, size: iconSize(context, 26)),
              label: const Text('Xóa Vé (Löschen)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ValidityChip extends StatelessWidget {
  const _ValidityChip({required this.valid, required this.until});
  final bool valid;
  final DateTime until;

  @override
  Widget build(BuildContext context) {
    final fg = valid ? AppColors.ok : AppColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: valid ? AppColors.okSoft : AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(valid ? Icons.check : Icons.error_outline, color: fg, size: iconSize(context, 22)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              valid ? 'Còn hạn đến ${dateText(until)}' : 'Đã hết hạn ngày ${dateText(until)}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
