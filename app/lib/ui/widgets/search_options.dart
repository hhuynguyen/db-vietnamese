import 'package:material_ui/material_ui.dart';

import '../../domain/models/transit_group.dart';
import '../../domain/vi_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Hàng chọn giờ khởi hành gọn trong khung tìm kiếm: "Đi bây giờ (Jetzt)" / "Chọn ngày giờ"
/// hoặc hiển thị ngày giờ đã chọn kèm nút xóa về "Đi bây giờ".
class DepartureTimeRow extends StatelessWidget {
  const DepartureTimeRow({
    super.key,
    required this.time,
    required this.onNow,
    required this.onLater,
  });

  final DateTime? time;
  final VoidCallback onNow;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final isNow = time == null;
    final primaryText = isNow ? 'Đi bây giờ (Jetzt)' : dateTimeText(time!);

    return Semantics(
      button: true,
      label: isNow
          ? 'Thời gian đi: Đi bây giờ. Bấm để chọn ngày giờ khác.'
          : 'Thời gian đi: $primaryText. Bấm để đổi ngày giờ.',
      child: Material(
        color: AppColors.surfaceLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.divider, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onLater,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.schedule, size: big ? 22 : iconSize(context, 22), color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          primaryText,
                          style: t.bodyLarge?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w500),
                        ),
                        if (isNow)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'Chọn ngày giờ',
                                  style: t.labelMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(Icons.chevron_right, size: 20, color: AppColors.primary),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (!isNow)
                    Tooltip(
                      message: 'Đi bây giờ',
                      child: IconButton(
                        onPressed: onNow,
                        iconSize: 22,
                        color: AppColors.inkMuted,
                        constraints: const BoxConstraints(minWidth: Touch.min, minHeight: Touch.min),
                        icon: const Icon(Icons.close),
                      ),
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

/// Chọn loại phương tiện (Verkehrsmittel) và tùy chọn bỏ FlixBus.
/// Dùng Wrap (xuống dòng) thay vì cuộn ngang để không có thao tác ẩn.
class TransitModeChips extends StatelessWidget {
  const TransitModeChips({
    super.key,
    required this.selected,
    required this.onToggle,
    this.excludeFlixBus = false,
    this.onToggleExcludeFlixBus,
  });

  final Set<TransitGroup> selected;
  final ValueChanged<TransitGroup> onToggle;
  final bool excludeFlixBus;
  final VoidCallback? onToggleExcludeFlixBus;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final g in TransitGroup.values)
          _FilterChip(
            label: '${g.label} (${g.labelDe})',
            selected: selected.contains(g),
            semanticLabel: '${g.label} (${g.labelDe})${selected.contains(g) ? ', đang chọn' : ''}',
            unselectedIcon: Icons.add,
            onTap: () => onToggle(g),
          ),
        if (onToggleExcludeFlixBus != null)
          _FilterChip(
            label: 'Bỏ FlixBus',
            selected: excludeFlixBus,
            semanticLabel: 'Bỏ FlixBus${excludeFlixBus ? ', đang bật' : ''}',
            unselectedIcon: Icons.block,
            onTap: onToggleExcludeFlixBus!,
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.semanticLabel,
    required this.unselectedIcon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticLabel;
  final IconData unselectedIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.secondary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: BorderSide(
            color: selected ? AppColors.secondary : AppColors.outline,
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Touch.min),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? Icons.check : unselectedIcon,
                    size: iconSize(context, 20),
                    color: selected ? AppColors.onSecondary : AppColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      style: t.labelMedium?.copyWith(
                        color: selected ? AppColors.onSecondary : AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
