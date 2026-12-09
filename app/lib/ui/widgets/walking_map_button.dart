import 'package:material_ui/material_ui.dart';

import '../../core/walking_map.dart';
import '../../domain/models/journey.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Nút lớn "Mở bản đồ đi bộ" (cao tối thiểu 56dp) hoặc thông báo nhẹ khi thiếu dữ liệu điểm đến.
class WalkingMapButton extends StatelessWidget {
  const WalkingMapButton({
    super.key,
    required this.destination,
    this.origin,
    this.launcher,
  });

  final StopPoint destination;
  final StopPoint? origin;
  final MapUrlLauncher? launcher;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (!hasValidDestination(destination)) {
      return Text(
        missingWalkingDestinationMessage,
        style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
      );
    }

    final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.35;
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(Touch.primary),
      backgroundColor: AppColors.primarySoft,
      foregroundColor: AppColors.primary,
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35), width: 1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
    const label = Text('Mở bản đồ đi bộ', textAlign: TextAlign.center);

    if (bigText) {
      return OutlinedButton(
        style: style,
        onPressed: () => openWalkingMap(context, destination, origin: origin, launcher: launcher),
        child: label,
      );
    }
    return OutlinedButton.icon(
      style: style,
      onPressed: () => openWalkingMap(context, destination, origin: origin, launcher: launcher),
      icon: Icon(Icons.map_outlined, size: iconSize(context, 24)),
      label: label,
    );
  }
}
