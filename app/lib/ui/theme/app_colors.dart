import 'package:material_ui/material_ui.dart';

/// Bảng màu BahnVN chuẩn Apple HIG: nền xám nhóm iOS sáng, xanh rêu đậm làm màu chính,
/// đỏ sẫm cho nhãn mục/cảnh báo.
/// Mọi cặp chữ/nền quan trọng đạt >= 7:1 (WCAG AAA) – xem test/ui/contrast_test.dart.
abstract final class AppColors {
  // Nền và chữ (Apple systemGroupedBackground & hairline separators)
  static const background = Color(0xFFF2F2F7);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceLow = Color(0xFFF7F7FA);
  static const ink = Color(0xFF111827);
  static const inkMuted = Color(0xFF374151);
  static const outline = Color(0xFF6B7280); // viền ô nhập (>= 3:1)
  static const divider = Color(0xFFE5E5EA);
  static const cardShadow = Color(0x0D000000);

  // Hành động chính
  static const primary = Color(0xFF0F4C43); // xanh rêu đậm
  static const primaryContainer = Color(0xFF115E52);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primarySoft = Color(0xFFEBF5F3);

  // Hành động phụ / chip chọn phương tiện
  static const secondary = Color(0xFF1E293B);
  static const onSecondary = Color(0xFFFFFFFF);

  /// Nhãn mục nhỏ ("TRA CỨU HÀNH TRÌNH") và viền nút xóa.
  static const eyebrow = Color(0xFF991B1B);

  // Đúng giờ / còn hạn
  static const ok = Color(0xFF064E3B);
  static const okSoft = Color(0xFFECFDF5);

  // Trễ giờ / hủy chuyến
  static const danger = Color(0xFF991B1B);
  static const dangerSoft = Color(0xFFFEF2F2);

  // Đổi đường ray
  static const change = Color(0xFF78350F);
  static const changeSoft = Color(0xFFFEF3C7);

  // Khung cảnh báo chuyển tàu gấp
  static const warn = Color(0xFF78350F);
  static const warnSoft = Color(0xFFFEF3C7);
  static const warnBorder = Color(0xFF78350F);

  // Bề mặt Liquid Glass chuẩn Apple HIG iOS 26
  static const glassFillTop = Color(0xD9FFFFFF);
  static const glassFillBottom = Color(0xBDF7F9FC);
  static const glassFillHighContrast = Color(0xF5FFFFFF);
  static const glassHighlight = Color(0xF2FFFFFF);
  static const glassBorder = Color(0x220F172A);
  static const glassActivePill = Color(0xE8EBF5F3);
  static const glassActiveBorder = Color(0x2E0F4C43);
  static const glassShadow = Color(0x1C0F172A);
  static const glassShadowContact = Color(0x0D000000);
}
