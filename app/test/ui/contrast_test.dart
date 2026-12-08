import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/ui/theme/app_colors.dart';

/// Tỉ lệ tương phản WCAG 2.x giữa hai màu.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  // Cặp chữ/nền quan trọng: yêu cầu >= 7:1 (AAA).
  final critical = <String, (Color, Color)>{
    'chữ chính / nền kem': (AppColors.ink, AppColors.background),
    'chữ phụ / nền trắng': (AppColors.inkMuted, AppColors.surface),
    'chữ phụ / nền kem': (AppColors.inkMuted, AppColors.background),
    'nút chính': (AppColors.onPrimary, AppColors.primary),
    'đúng giờ': (AppColors.ok, AppColors.okSoft),
    'trễ/hủy': (AppColors.danger, AppColors.dangerSoft),
    'hủy (nền đặc)': (const Color(0xFFFFFFFF), AppColors.danger),
    'đổi đường ray': (AppColors.change, AppColors.changeSoft),
    'cảnh báo chuyển tàu gấp': (AppColors.warn, AppColors.warnSoft),
    'nút cảnh báo': (const Color(0xFFFFFFFF), AppColors.warn),
    'chọn nhanh ga': (AppColors.primary, AppColors.primarySoft),
    'giờ trễ trên thẻ trắng': (AppColors.danger, AppColors.surface),
  };

  for (final e in critical.entries) {
    test('tương phản >= 7:1: ${e.key}', () {
      final (fg, bg) = e.value;
      expect(contrast(fg, bg), greaterThanOrEqualTo(7.0), reason: '${e.key}: ${contrast(fg, bg).toStringAsFixed(2)}');
    });
  }

  test('viền ô nhập >= 3:1 (thành phần giao diện)', () {
    expect(contrast(AppColors.outline, AppColors.surface), greaterThanOrEqualTo(3.0));
  });
}
