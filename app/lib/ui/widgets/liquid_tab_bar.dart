import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// Cung cấp khoảng đệm đáy cho danh sách cuộn nằm dưới thanh điều hướng Liquid Glass nổi.
class FloatingChromeInsets extends InheritedWidget {
  const FloatingChromeInsets({
    super.key,
    required this.bottomPadding,
    required super.child,
  });

  final double bottomPadding;

  static double bottomOf(BuildContext context, {double fallback = 32.0}) {
    return context.dependOnInheritedWidgetOfExactType<FloatingChromeInsets>()?.bottomPadding ?? fallback;
  }

  @override
  bool updateShouldNotify(FloatingChromeInsets oldWidget) => bottomPadding != oldWidget.bottomPadding;
}

/// Dữ liệu cho một mục trong Floating Tab Bar.
class LiquidTabItem {
  const LiquidTabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Dữ liệu hiển thị cho thanh phụ kiện nổi `tabViewBottomAccessory` (mini-player / theo dõi chuyến & vé).
class LiquidBottomAccessoryData {
  const LiquidBottomAccessoryData({
    required this.icon,
    required this.accentColor,
    required this.title,
    this.subtitle,
    this.statusColor,
    required this.actionIcon,
    required this.actionTooltip,
    this.onTap,
    this.onAction,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String? subtitle;
  final Color? statusColor;
  final IconData actionIcon;
  final String actionTooltip;
  final VoidCallback? onTap;
  final VoidCallback? onAction;
}

/// Khung điều hướng dưới chuẩn Apple HIG iOS 26 Liquid Glass:
/// - Trạng thái mở rộng: `tabViewBottomAccessory` nổi ngay phía trên Floating Tab Bar dạng viên thuốc.
/// - Trạng thái thu gọn khi cuộn xuống: Tab Bar thu nhỏ thành viên thuốc gọn và ghép ngang hàng với phụ kiện.
class LiquidTabViewChrome extends StatelessWidget {
  const LiquidTabViewChrome({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.collapsed,
    this.accessory,
  });

  final List<LiquidTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final bool collapsed;
  final LiquidBottomAccessoryData? accessory;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion ? Duration.zero : const Duration(milliseconds: 260);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Spacing.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AnimatedSize(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                child: AnimatedSwitcher(
                  duration: duration,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                      alignment: Alignment.bottomCenter,
                      child: child,
                    ),
                  ),
                  child: collapsed
                      ? _CollapsedChrome(
                          key: const ValueKey('chrome-collapsed'),
                          tabs: tabs,
                          selectedIndex: selectedIndex,
                          onSelectTab: onSelectTab,
                          accessory: accessory,
                        )
                      : _ExpandedChrome(
                          key: const ValueKey('chrome-expanded'),
                          tabs: tabs,
                          selectedIndex: selectedIndex,
                          onSelectTab: onSelectTab,
                          accessory: accessory,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandedChrome extends StatelessWidget {
  const _ExpandedChrome({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelectTab,
    this.accessory,
  });

  final List<LiquidTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final LiquidBottomAccessoryData? accessory;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (accessory != null) ...[
          _LiquidAccessoryBar(
            key: const Key('liquid-bottom-accessory'),
            data: accessory!,
            inline: false,
          ),
          const SizedBox(height: Spacing.sm),
        ],
        _FloatingPillTabBar(
          key: const Key('liquid-floating-tab-bar'),
          tabs: tabs,
          selectedIndex: selectedIndex,
          onSelectTab: onSelectTab,
          collapsed: false,
        ),
      ],
    );
  }
}

class _CollapsedChrome extends StatelessWidget {
  const _CollapsedChrome({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelectTab,
    this.accessory,
  });

  final List<LiquidTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final LiquidBottomAccessoryData? accessory;

  @override
  Widget build(BuildContext context) {
    if (accessory == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _FloatingPillTabBar(
            key: const Key('liquid-floating-tab-bar'),
            tabs: tabs,
            selectedIndex: selectedIndex,
            onSelectTab: onSelectTab,
            collapsed: true,
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _FloatingPillTabBar(
          key: const Key('liquid-floating-tab-bar'),
          tabs: tabs,
          selectedIndex: selectedIndex,
          onSelectTab: onSelectTab,
          collapsed: true,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _LiquidAccessoryBar(
            key: const Key('liquid-bottom-accessory'),
            data: accessory!,
            inline: true,
          ),
        ),
      ],
    );
  }
}

/// Floating Tab Bar dạng viên thuốc (capsule) với nút chọn đồng tâm trượt mượt.
class _FloatingPillTabBar extends StatelessWidget {
  const _FloatingPillTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.collapsed,
  });

  final List<LiquidTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion ? Duration.zero : const Duration(milliseconds: 240);

    if (collapsed) {
      const double itemSize = 44;
      const double innerPadding = 4;
      const double outerRadius = 26;
      final innerRadius = Radii.concentric(outerRadius, innerPadding);
      return LiquidGlassSurface(
        borderRadius: outerRadius,
        padding: const EdgeInsets.all(innerPadding),
        child: SizedBox(
          height: itemSize,
          width: itemSize * tabs.length,
          child: Stack(
            children: [
              AnimatedAlign(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: tabs.length <= 1
                    ? Alignment.center
                    : Alignment(-1.0 + (2.0 * selectedIndex) / (tabs.length - 1), 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / tabs.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.glassActivePill,
                      borderRadius: BorderRadius.circular(innerRadius),
                      border: Border.all(color: AppColors.glassActiveBorder, width: 0.9),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: _CompactTabButton(
                        item: tabs[i],
                        selected: i == selectedIndex,
                        innerRadius: innerRadius,
                        onTap: () => onSelectTab(i),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    const double innerPadding = 4;
    const double barHeight = 60;
    final innerRadius = Radii.concentric(Radii.glassBar, innerPadding);

    return LiquidGlassSurface(
      borderRadius: Radii.glassBar,
      padding: const EdgeInsets.all(innerPadding),
      child: SizedBox(
        height: barHeight - innerPadding * 2,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: tabs.length <= 1
                  ? Alignment.center
                  : Alignment(-1.0 + (2.0 * selectedIndex) / (tabs.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / tabs.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.glassActivePill,
                    borderRadius: BorderRadius.circular(innerRadius),
                    border: Border.all(color: AppColors.glassActiveBorder, width: 0.9),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: _ExpandedTabButton(
                      item: tabs[i],
                      selected: i == selectedIndex,
                      innerRadius: innerRadius,
                      onTap: () => onSelectTab(i),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedTabButton extends StatelessWidget {
  const _ExpandedTabButton({
    required this.item,
    required this.selected,
    required this.innerRadius,
    required this.onTap,
  });

  final LiquidTabItem item;
  final bool selected;
  final double innerRadius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primary : AppColors.inkMuted;
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(innerRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(innerRadius),
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(selected ? item.selectedIcon : item.icon, size: 22, color: fg),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelSmall?.copyWith(
                        color: fg,
                        letterSpacing: 0.1,
                        height: 1.15,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactTabButton extends StatelessWidget {
  const _CompactTabButton({
    required this.item,
    required this.selected,
    required this.innerRadius,
    required this.onTap,
  });

  final LiquidTabItem item;
  final bool selected;
  final double innerRadius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primary : AppColors.inkMuted;
    return Tooltip(
      message: item.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: item.label,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(innerRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(innerRadius),
            onTap: onTap,
            child: Center(
              child: Icon(selected ? item.selectedIcon : item.icon, size: 22, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thanh phụ kiện nổi `tabViewBottomAccessory` kiểu mini-player:
/// hiển thị chuyến đi / vé đang theo dõi ngay phía trên Tab Bar hoặc ghép cạnh khi thu gọn.
class _LiquidAccessoryBar extends StatelessWidget {
  const _LiquidAccessoryBar({
    super.key,
    required this.data,
    required this.inline,
  });

  final LiquidBottomAccessoryData data;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const double outerRadius = Radii.glassAccessory;
    const double inset = 6.0;
    final double badgeRadius = Radii.concentric(outerRadius, inset);
    const double barHeight = 52.0;

    return LiquidGlassSurface(
      borderRadius: outerRadius,
      tintColor: data.accentColor,
      child: SizedBox(
        height: barHeight,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(outerRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(outerRadius),
            onTap: data.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: inset, vertical: inset),
              child: Row(
                children: [
                  Container(
                    width: inline ? 36 : 38,
                    height: inline ? 36 : 38,
                    decoration: BoxDecoration(
                      color: data.accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(badgeRadius),
                    ),
                    child: Icon(data.icon, size: 20, color: data.accentColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: inline
                        ? Text(
                            data.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.labelMedium?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                data.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.labelMedium?.copyWith(
                                  color: AppColors.ink,
                                  fontSize: 13.5,
                                  height: 1.12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (data.subtitle != null && data.subtitle!.isNotEmpty)
                                Text(
                                  data.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall?.copyWith(
                                    color: data.statusColor ?? AppColors.inkMuted,
                                    fontSize: 12,
                                    height: 1.12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Tooltip(
                    message: data.actionTooltip,
                    child: Semantics(
                      button: true,
                      label: data.actionTooltip,
                      excludeSemantics: true,
                      child: Material(
                        color: data.accentColor.withValues(alpha: 0.12),
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: data.onAction ?? data.onTap,
                          child: SizedBox(
                            width: inline ? 36 : 40,
                            height: inline ? 36 : 40,
                            child: Icon(data.actionIcon, size: 20, color: data.accentColor),
                          ),
                        ),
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
