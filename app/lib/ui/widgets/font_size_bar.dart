import 'package:material_ui/material_ui.dart';

import '../../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Cụm nút A− / A+ / A++ liền khối ở thanh tiêu đề. Nút đang chọn tô xanh đậm.
/// Chữ trên nút không phóng to theo cài đặt để cụm nút luôn vừa thanh tiêu đề.
class FontSizeBar extends StatelessWidget {
  const FontSizeBar({super.key, required this.settings});
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final level in FontLevel.values) ...[
                if (level != FontLevel.values.first)
                  Container(width: 1.5, height: Touch.primary, color: AppColors.outline),
                _LevelButton(
                  level: level,
                  selected: settings.fontLevel == level,
                  onTap: () => settings.setFontLevel(level),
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
          color: selected ? AppColors.primary : AppColors.surface,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 50,
              height: Touch.primary,
              child: Center(
                child: Text(
                  level.label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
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
