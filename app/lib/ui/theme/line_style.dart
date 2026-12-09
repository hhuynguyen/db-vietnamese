import 'package:material_ui/material_ui.dart';

import '../../domain/models/journey.dart';

/// Màu và biểu tượng đồng bộ theo loại phương tiện (ICE/IC, RE/RB/HLB, S-Bahn, U-Bahn, Bus, SEV)
/// để vẽ nhãn tuyến và đường nối trên dòng thời gian.
class LineStyle {
  const LineStyle({
    required this.background,
    required this.foreground,
    required this.icon,
    this.border,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final Color? border;

  /// Màu đường nối dọc trên timeline (dùng màu viền nếu nền bạc sáng để nổi rõ trên nền trắng).
  Color get railColor => border ?? background;
}

final _sevLinePattern = RegExp(r'^(SEV\b|Bus\s+(?:RE|RB)(?:\b|\d)|Schienenersatzverkehr\b)', caseSensitive: false);
final _sBahnLinePattern = RegExp(r'^S\s*\d+\b', caseSensitive: false);
final _uBahnLinePattern = RegExp(r'^U(?:\s*\d+)?$', caseSensitive: false);

IconData modeIcon(String mode) => switch (mode) {
  'SUBWAY' || 'METRO' => Icons.directions_subway,
  'TRAM' => Icons.tram,
  'BUS' || 'COACH' => Icons.directions_bus,
  'FERRY' => Icons.directions_boat,
  'WALK' => Icons.directions_walk,
  _ => Icons.train,
};

/// Quy định bảng màu cố định theo từng loại phương tiện, bỏ qua màu ngẫu nhiên từ hãng.
LineStyle lineStyleFor(Leg leg) {
  final line = leg.displayLine.trim();

  // 1. Bus thay thế tàu (SEV)
  if (leg.isSev || _sevLinePattern.hasMatch(line)) {
    return const LineStyle(
      background: Color(0xFF9C1458),
      foreground: Colors.white,
      icon: Icons.directions_bus,
    );
  }

  // 2. Tàu đường dài / tốc độ cao (ICE, IC, EC, ECE, TGV...)
  if (leg.isFastTrain) {
    return const LineStyle(
      background: Color(0xFF2C353D),
      foreground: Colors.white,
      icon: Icons.train,
    );
  }

  // 3. Tàu S-Bahn (S1, S2...)
  if (leg.mode == 'SUBURBAN' || _sBahnLinePattern.hasMatch(line)) {
    return const LineStyle(
      background: Color(0xFF3B7A33),
      foreground: Colors.white,
      icon: Icons.train,
    );
  }

  // 4. Tàu điện ngầm / U-Bahn (U, U1...)
  if (leg.mode == 'SUBWAY' || leg.mode == 'METRO' || _uBahnLinePattern.hasMatch(line)) {
    return const LineStyle(
      background: Color(0xFF124BB8),
      foreground: Colors.white,
      icon: Icons.directions_subway,
    );
  }

  // 5. Bus thường (không phải SEV)
  if (leg.mode == 'BUS' || leg.mode == 'COACH') {
    return const LineStyle(
      background: Color(0xFF7E4396),
      foreground: Colors.white,
      icon: Icons.directions_bus,
    );
  }

  // 6. Tram
  if (leg.mode == 'TRAM') {
    return const LineStyle(
      background: Color(0xFF9B1C47),
      foreground: Colors.white,
      icon: Icons.tram,
    );
  }

  // 7. Phà (Ferry)
  if (leg.mode == 'FERRY') {
    return const LineStyle(
      background: Color(0xFF0E5A73),
      foreground: Colors.white,
      icon: Icons.directions_boat,
    );
  }

  // 8. Tàu khu vực (RE, RB, HLB, IRE, MEX, FEX...)
  return const LineStyle(
    background: Color(0xFFB4B9C0),
    foreground: Color(0xFF111827),
    border: Color(0xFF9CA3AF),
    icon: Icons.train,
  );
}
