import 'package:material_ui/material_ui.dart';

import '../../domain/models/station.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Ô chọn ga: nhãn "GA ĐI (Abfahrt)" phía trên, ô lớn có biểu tượng ghim và mũi tên.
/// Bấm vào mở màn hình tìm ga toàn màn hình. Tên ga dài xuống dòng, không bị cắt.
class StationField extends StatelessWidget {
  const StationField({
    super.key,
    required this.label,
    required this.labelDe,
    required this.station,
    required this.onTap,
  });

  final String label;
  final String labelDe;
  final Station? station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = station;
    // Chữ rất lớn: bỏ mũi tên và giữ ghim nhỏ để tên ga dài ("Garmisch-Partenkirchen") không bị ngắt giữa từ.
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                TextSpan(
                  text: ' ($labelDe)',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            style: t.bodyLarge?.copyWith(color: AppColors.ink),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: '$label: ${s?.name ?? 'chưa chọn'}. Bấm để chọn ga.',
          excludeSemantics: true,
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.outline, width: 1.5),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        s?.isMyLocation ?? false ? Icons.my_location : Icons.place_outlined,
                        size: big ? 26 : iconSize(context, 26),
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: 12),
                      // Expanded + xuống dòng tự nhiên: "Frankfurt (Main) Flughafen Fernbahnhof" hiện đủ.
                      Expanded(
                        child: Text(
                          s?.name ?? 'Bấm để chọn ga',
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: s == null ? AppColors.inkMuted : AppColors.ink,
                          ),
                        ),
                      ),
                      if (!big) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.expand_more, size: iconSize(context, 26), color: AppColors.ink),
                      ],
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
