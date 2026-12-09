import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Bề mặt Liquid Glass chuẩn Apple HIG iOS 26:
/// - Khúc xạ nền phía sau qua [BackdropFilter] bị giới hạn trong [ClipRRect].
/// - Viền phản chiếu sáng (specular rim) và ánh lướt mép trên qua [_LiquidGlassRimPainter].
/// - Tự động tăng độ mờ đục khi hệ thống bật High Contrast để giữ độ tương phản chữ.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = Radii.pill,
    this.padding,
    this.tintColor,
    this.blurSigma = 20.0,
    this.elevated = true,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final double blurSigma;
  final bool elevated;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final radius = BorderRadius.circular(borderRadius);

    final topColor = highContrast
        ? AppColors.glassFillHighContrast
        : (tintColor != null ? Color.alphaBlend(tintColor!.withValues(alpha: 0.08), AppColors.glassFillTop) : AppColors.glassFillTop);
    final bottomColor = highContrast
        ? AppColors.glassFillHighContrast
        : (tintColor != null ? Color.alphaBlend(tintColor!.withValues(alpha: 0.05), AppColors.glassFillBottom) : AppColors.glassFillBottom);

    final content = padding != null ? Padding(padding: padding!, child: child) : child;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: AppColors.glassShadow,
                  blurRadius: 22,
                  offset: Offset(0, 8),
                ),
                BoxShadow(
                  color: AppColors.glassShadowContact,
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: highContrast ? 8.0 : blurSigma,
            sigmaY: highContrast ? 8.0 : blurSigma,
            tileMode: TileMode.clamp,
          ),
          child: CustomPaint(
            foregroundPainter: _LiquidGlassRimPainter(
              borderRadius: borderRadius,
              highContrast: highContrast,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [topColor, bottomColor],
                ),
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Vẽ viền khúc xạ sáng dọc chu vi và dải phản chiếu mép trên của kính lỏng.
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({required this.borderRadius, required this.highContrast});

  final double borderRadius;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(rect.deflate(0.55), Radius.circular(borderRadius));

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highContrast ? 1.4 : 1.1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.glassHighlight,
          highContrast ? AppColors.outline.withValues(alpha: 0.45) : AppColors.glassBorder,
        ],
        stops: const [0.0, 0.72],
      ).createShader(rect);
    canvas.drawRRect(outer, rimPaint);

    // Ánh phản chiếu nhẹ bên trong cạnh trên tạo cảm giác độ dày thấu kính.
    final sheenRect = rect.deflate(1.6);
    final innerRadius = (borderRadius - 1.6).clamp(0.0, borderRadius);
    final sheenRRect = RRect.fromRectAndRadius(sheenRect, Radius.circular(innerRadius));
    final sheenPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: highContrast ? 0.55 : 0.7),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.35],
      ).createShader(sheenRect);
    canvas.drawRRect(sheenRRect, sheenPaint);
  }

  @override
  bool shouldRepaint(_LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius || oldDelegate.highContrast != highContrast;
}
