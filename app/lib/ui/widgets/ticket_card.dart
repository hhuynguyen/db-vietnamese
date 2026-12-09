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
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.confirmation_number,
                    color: valid ? AppColors.primary : AppColors.inkMuted,
                    size: iconSize(context, 28),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ticket.title, style: t.titleLarge?.copyWith(color: AppColors.ink)),
                      if (ticket.holder != null) ...[
                        const SizedBox(height: 2),
                        Text(ticket.holder!, style: t.bodyLarge?.copyWith(color: AppColors.inkMuted)),
                      ],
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
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.divider, width: 1),
              ),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: TicketVisual.fromTicket(ticket),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Đưa mã này cho nhân viên soát vé (Zugbegleiter)',
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(color: AppColors.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (valid)
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                onPressed: onBright,
                icon: Icon(Icons.wb_sunny_outlined, size: iconSize(context, 24)),
                label: const Text('Mở Sáng Màn Hình'),
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.outline, width: 1),
                ),
                onPressed: onBright,
                icon: Icon(Icons.wb_sunny_outlined, size: iconSize(context, 24)),
                label: const Text('Mở Sáng Màn Hình'),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger, width: 1),
              ),
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline, size: iconSize(context, 22)),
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
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: valid ? AppColors.secondary : AppColors.danger, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(valid ? Icons.check_circle : Icons.error, color: fg, size: iconSize(context, 18)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              valid ? 'Còn hạn đến ${dateText(until)}' : 'Đã hết hạn ngày ${dateText(until)}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
