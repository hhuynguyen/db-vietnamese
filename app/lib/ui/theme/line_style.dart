import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';
import 'app_colors.dart';

/// Màu và biểu tượng của một tuyến (S1, RE1, ICE…) để vẽ nhãn tuyến và đường nối trên dòng thời gian.
class LineStyle {
  const LineStyle({required this.background, required this.foreground, required this.icon});
  final Color background;
  final Color foreground;
  final IconData icon;
}

double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

Color? _parse(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) return null;
  return Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

/// Làm tối dần đến khi màu nổi rõ trên nền trắng (≥ 3:1), để đường nối và nhãn tuyến luôn nhìn thấy.
Color _ensureVisible(Color c) {
  var hsl = HSLColor.fromColor(c);
  while (contrastRatio(hsl.toColor(), AppColors.surface) < 3 && hsl.lightness > 0.05) {
    hsl = hsl.withLightness((hsl.lightness - 0.04).clamp(0.0, 1.0));
  }
  return hsl.toColor();
}

/// Màu mặc định theo loại phương tiện khi hãng vận tải không cung cấp màu tuyến.
Color _modeColor(String mode) => switch (mode) {
  'HIGHSPEED_RAIL' || 'LONG_DISTANCE' || 'NIGHT_RAIL' => const Color(0xFF8C1813),
  'REGIONAL_RAIL' || 'REGIONAL_FAST_RAIL' || 'RAIL' => const Color(0xFF4B5563),
  'SUBURBAN' => const Color(0xFF2F6B2F),
  'SUBWAY' || 'METRO' => const Color(0xFF1F4E9E),
  'TRAM' => const Color(0xFF9B1C47),
  'BUS' || 'COACH' => const Color(0xFF6B2C91),
  'FERRY' => const Color(0xFF0E5A73),
  _ => AppColors.primary,
};

IconData modeIcon(String mode) => switch (mode) {
  'SUBWAY' || 'METRO' => Icons.directions_subway,
  'TRAM' => Icons.tram,
  'BUS' || 'COACH' => Icons.directions_bus,
  'FERRY' => Icons.directions_boat,
  'WALK' => Icons.directions_walk,
  _ => Icons.train,
};

LineStyle lineStyleFor(Leg leg) {
  final bg = _ensureVisible(_parse(leg.color) ?? _modeColor(leg.mode));
  // Chữ trên nhãn: dùng màu của hãng nếu đủ tương phản (≥ 4,5:1), không thì chọn trắng hoặc đen.
  final given = _parse(leg.textColor);
  final Color fg;
  if (given != null && contrastRatio(given, bg) >= 4.5) {
    fg = given;
  } else {
    fg = contrastRatio(Colors.white, bg) >= contrastRatio(AppColors.ink, bg) ? Colors.white : AppColors.ink;
  }
  return LineStyle(background: bg, foreground: fg, icon: modeIcon(leg.mode));
}
