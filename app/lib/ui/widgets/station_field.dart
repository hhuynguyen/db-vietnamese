import 'package:material_ui/material_ui.dart';

import '../../domain/models/station.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Hàng chọn ga nằm trong khung hợp nhất: khi chưa chọn hiện nhãn "GA ĐI" / "GA ĐẾN";
/// khi đã chọn chỉ hiện tên ga gọn gàng như Design System (StationRow.jsx).
class StationRow extends StatelessWidget {
  const StationRow({
    super.key,
    required this.label,
    this.labelDe,
    required this.station,
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.borderRadius = BorderRadius.zero,
  });

  final String label;
  final String? labelDe;
  final Station? station;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = station;
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final effectiveIcon = (s?.isMyLocation ?? false) ? Icons.my_location : icon;
    return Semantics(
      button: true,
      label: '$label: ${s?.name ?? 'chưa chọn'}. Bấm để chọn ga.',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  effectiveIcon,
                  size: big ? 22 : iconSize(context, 22),
                  color: iconColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (s == null) ...[
                        Text(
                          label.toUpperCase(),
                          style: t.labelSmall?.copyWith(
                            color: AppColors.inkMuted,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        s?.name ?? 'Bấm để chọn ga',
                        style: t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: s == null ? AppColors.inkMuted : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!big) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 24, color: AppColors.inkMuted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
