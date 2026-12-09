import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Kích thước chạm tối thiểu: 56dp cho nút chính, 48dp cho nút phụ.
abstract final class Touch {
  static const primary = 56.0;
  static const min = 48.0;
  static const gap = 12.0;
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: AppColors.primary,
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    error: AppColors.danger,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkMuted,
    outline: AppColors.outline,
    outlineVariant: AppColors.divider,
  );

  // Cỡ chữ gốc lớn hơn mặc định Material (body 18sp thay vì 14-16sp), font Be Vietnam Pro.
  const baseText = TextTheme(
    displaySmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 34,
      fontWeight: FontWeight.w700,
      height: 1.15,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.2,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 22,
      fontWeight: FontWeight.w700,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    bodyLarge: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 18,
      height: 1.45,
    ),
    bodyMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 17,
      height: 1.45,
    ),
    bodySmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 16,
      height: 1.4,
    ),
    labelLarge: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 19,
      fontWeight: FontWeight.w700,
      height: 1.2,
    ),
    labelMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );
  // Gộp với bộ chữ chuẩn để kiểu chữ dùng riêng (nút bấm…) cũng có đủ họ font.
  final text = Typography.material2021(platform: TargetPlatform.android).black.merge(baseText);

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(3));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: text.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    // Tắt hiệu ứng chuyển trang trượt phức tạp: chỉ mờ dần nhẹ.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    // Thanh điều hướng dưới: luôn hiện chữ, ô chọn bo góc nền xanh nhạt (theo mockup).
    navigationBarTheme: NavigationBarThemeData(
      height: 84,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySoft,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
      ),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: AppColors.ink, size: 28)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(Touch.primary, Touch.primary),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: text.labelLarge,
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(Touch.primary, Touch.primary),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 2),
        textStyle: text.labelLarge,
        shape: shape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(Touch.min, Touch.min),
        foregroundColor: AppColors.primary,
        textStyle: text.labelLarge?.copyWith(decoration: TextDecoration.underline),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 1.5,
      shadowColor: const Color(0x1F131821),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: const BorderSide(color: AppColors.divider, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(3)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: const BorderSide(color: AppColors.outline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      labelStyle: text.bodyLarge?.copyWith(color: AppColors.inkMuted),
      hintStyle: text.bodyLarge?.copyWith(color: AppColors.inkMuted),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1.5),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: text.bodyLarge?.copyWith(color: Colors.white),
    ),
  );
}

/// Kích thước biểu tượng tăng theo cỡ chữ (tối đa x1.6) để biểu tượng không bị "lọt thỏm" cạnh chữ lớn.
double iconSize(BuildContext context, double base) {
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
  return base * scale;
}
