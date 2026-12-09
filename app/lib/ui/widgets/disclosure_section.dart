import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Mục xổ ra chuẩn Apple (Progressive Disclosure): giữ màn hình gọn gàng,
/// chỉ hiện phần tóm tắt bên ngoài và mở rộng mượt mà khi người dùng bấm vào.
class AppleDisclosure extends StatefulWidget {
  const AppleDisclosure({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    this.trailingBadge,
    this.initiallyExpanded = false,
    this.compact = false,
    this.surfaceColor = AppColors.surfaceLow,
    this.borderColor = AppColors.divider,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailingBadge;
  final Widget child;
  final bool initiallyExpanded;
  final bool compact;
  final Color surfaceColor;
  final Color borderColor;

  @override
  State<AppleDisclosure> createState() => _AppleDisclosureState();
}

class _AppleDisclosureState extends State<AppleDisclosure> with SingleTickerProviderStateMixin {
  late bool _expanded = widget.initiallyExpanded;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reducedMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Container(
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: widget.borderColor, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            label: widget.subtitle != null ? '${widget.title}. ${widget.subtitle}' : widget.title,
            excludeSemantics: true,
            child: InkWell(
              onTap: _toggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Touch.min),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: widget.compact ? 10 : 12,
                  ),
                  child: Row(
                    children: [
                      if (widget.icon != null) ...[
                        Icon(
                          widget.icon,
                          size: iconSize(context, widget.compact ? 20 : 22),
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              style: (widget.compact ? t.labelMedium : t.titleMedium)?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                style: t.bodySmall?.copyWith(color: AppColors.inkMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (widget.trailingBadge != null) ...[
                        const SizedBox(width: 8),
                        widget.trailingBadge!,
                      ],
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0.0,
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.expand_more,
                          size: iconSize(context, 22),
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Divider(height: 1, thickness: 0.8, color: AppColors.divider),
                      Padding(
                        padding: EdgeInsets.all(widget.compact ? 12 : 14),
                        child: widget.child,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
