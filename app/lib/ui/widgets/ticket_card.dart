import 'package:material_ui/material_ui.dart';

import '../../domain/models/ticket.dart';
import '../../domain/vi_text.dart';
import '../screens/tickets_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'disclosure_section.dart';

/// Thẻ một vé chuẩn Apple Wallet: tên vé, người dùng, hạn dùng, mã vé,
/// nút chính "Mở Sáng Màn Hình", và tùy chọn "Xóa Vé" ẩn gọn trong mục xổ ra.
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
    final innerRadius = Radii.concentric(Radii.card, 12);
    final qrRadius = Radii.concentric(innerRadius, 4);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: valid ? AppColors.primarySoft : AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(innerRadius),
                  ),
                  child: Icon(
                    Icons.confirmation_number,
                    color: valid ? AppColors.primary : AppColors.inkMuted,
                    size: iconSize(context, 24),
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ticket.title, style: t.titleLarge?.copyWith(color: AppColors.ink)),
                      if (ticket.holder != null) ...[
                        const SizedBox(height: 2),
                        Text(ticket.holder!, style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (ticket.validUntil != null) ...[
              const SizedBox(height: Spacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: _ValidityChip(valid: valid, until: ticket.validUntil!),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(Spacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(innerRadius),
                border: Border.all(color: AppColors.divider, width: 0.8),
              ),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(qrRadius),
                      child: TicketVisual.fromTicket(ticket),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Đưa mã này cho nhân viên soát vé (Zugbegleiter)',
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(color: AppColors.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (valid)
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(Touch.primary)),
                onPressed: onBright,
                icon: Icon(Icons.wb_sunny_outlined, size: iconSize(context, 24)),
                label: const Text('Mở Sáng Màn Hình'),
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(Touch.primary),
                  backgroundColor: AppColors.surfaceLow,
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.divider, width: 1),
                ),
                onPressed: onBright,
                icon: Icon(Icons.wb_sunny_outlined, size: iconSize(context, 24)),
                label: const Text('Mở Sáng Màn Hình'),
              ),
            const SizedBox(height: 12),
            AppleDisclosure(
              title: 'Quản lý vé',
              icon: Icons.tune,
              compact: true,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: AppColors.dangerSoft,
                  foregroundColor: AppColors.danger,
                  side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35), width: 1),
                ),
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, size: iconSize(context, 22)),
                label: const Text('Xóa Vé (Löschen)'),
              ),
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
        borderRadius: BorderRadius.circular(Radii.pill),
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
