import 'package:material_ui/material_ui.dart';

import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Cụm nút A− / A+ / A++ kiểu CupertinoSegmentedControl. Nút đang chọn tô xanh đậm.
/// Chữ trên nút không phóng to theo cài đặt để cụm nút luôn vừa thanh/sheet.
class FontSizeBar extends StatelessWidget {
  const FontSizeBar({super.key, required this.settings});
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(Radii.control),
            border: Border.all(color: AppColors.divider, width: 0.8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < FontLevel.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                _LevelButton(
                  level: FontLevel.values[i],
                  selected: settings.fontLevel == FontLevel.values[i],
                  onTap: () => settings.setFontLevel(FontLevel.values[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton({required this.level, required this.selected, required this.onTap});
  final FontLevel level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fontSize = switch (level) {
      FontLevel.normal => 16.0,
      FontLevel.large => 19.0,
      FontLevel.extraLarge => 21.0,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: level.semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: level.semanticLabel,
        child: Material(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: onTap,
            child: SizedBox(
              width: 56,
              height: 44,
              child: Center(
                child: Text(
                  level.label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.onPrimary : AppColors.ink,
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
