import 'package:material_ui/material_ui.dart';

import '../../domain/models/transit_group.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Hai ô lớn "Đi Bây Giờ (Jetzt)" / "Chọn Ngày Giờ (Später)".
class DepartureTimeTiles extends StatelessWidget {
  const DepartureTimeTiles({super.key, required this.time, required this.onNow, required this.onLater});
  final DateTime? time;
  final VoidCallback onNow;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final now = _Tile(
      icon: Icons.schedule,
      title: 'Đi Bây Giờ',
      subtitle: 'Jetzt',
      selected: time == null,
      onTap: onNow,
    );
    final later = _Tile(
      icon: Icons.calendar_month_outlined,
      title: time == null ? 'Chọn Ngày Giờ' : dateTimeText(time!),
      subtitle: time == null ? 'Später' : 'Bấm để đổi (Später)',
      selected: time != null,
      onTap: onLater,
    );
    // Chữ lớn hoặc màn hẹp: xếp dọc để chữ không bị chật.
    final stack = MediaQuery.textScalerOf(context).scale(1) > 1.2;
    if (stack) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [now, const SizedBox(height: 12), later]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: now),
          const SizedBox(width: 12),
          Expanded(child: later),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final fg = selected ? AppColors.onPrimary : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.outline, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: fg, size: iconSize(context, 28)),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: t.titleMedium?.copyWith(color: fg, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chọn loại phương tiện (Verkehrsmittel), chọn được nhiều loại.
/// Dùng Wrap (xuống dòng) thay vì cuộn ngang để không có thao tác ẩn.
class TransitModeChips extends StatelessWidget {
  const TransitModeChips({super.key, required this.selected, required this.onToggle});
  final Set<TransitGroup> selected;
  final ValueChanged<TransitGroup> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final g in TransitGroup.values)
          Semantics(
            button: true,
            selected: selected.contains(g),
            label: '${g.label} (${g.labelDe})${selected.contains(g) ? ', đang chọn' : ''}',
            excludeSemantics: true,
            child: Material(
              color: selected.contains(g) ? AppColors.primary : AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: selected.contains(g) ? AppColors.primary : AppColors.outline, width: 1.5),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onToggle(g),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Touch.primary),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected.contains(g) ? Icons.check : Icons.add,
                          size: iconSize(context, 22),
                          color: selected.contains(g) ? AppColors.onPrimary : AppColors.ink,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${g.label} (${g.labelDe})',
                            style: t.labelMedium?.copyWith(
                              color: selected.contains(g) ? AppColors.onPrimary : AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
