import 'package:material_ui/material_ui.dart';

/// Bảng màu BahnVN: nền sáng, xanh rêu đậm làm màu chính, đỏ sẫm cho nhãn mục/cảnh báo.
/// Mọi cặp chữ/nền quan trọng đạt >= 7:1 (WCAG AAA) – xem test/ui/contrast_test.dart.
abstract final class AppColors {
  // Nền và chữ
  static const background = Color(0xFFF5F7F6);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF10231F);
  static const inkMuted = Color(0xFF41504B);
  static const outline = Color(0xFF7E8B87); // viền ô nhập (>= 3:1)
  static const divider = Color(0xFFDCE3E0);

  // Hành động chính
  static const primary = Color(0xFF0F4C45); // xanh rêu đậm
  static const onPrimary = Color(0xFFFFFFFF);
  static const primarySoft = Color(0xFFE3EEEA);

  /// Nhãn mục nhỏ ("TRA CỨU HÀNH TRÌNH") và viền nút xóa.
  static const eyebrow = Color(0xFF8C1813);

  // Đúng giờ / còn hạn
  static const ok = Color(0xFF17521C);
  static const okSoft = Color(0xFFE6F3E7);

  // Trễ giờ / hủy chuyến
  static const danger = Color(0xFF8C1813);
  static const dangerSoft = Color(0xFFFCEBE9);

  // Đổi đường ray
  static const change = Color(0xFF783200);
  static const changeSoft = Color(0xFFFFEEDD);

  // Khung cảnh báo chuyển tàu gấp
  static const warn = Color(0xFF5A3300);
  static const warnSoft = Color(0xFFFFF1C7);
  static const warnBorder = Color(0xFFB45F06);
}
