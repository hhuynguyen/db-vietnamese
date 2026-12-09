import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Kích thước chạm tối thiểu: 56dp cho nút chính, 48dp cho nút phụ.
abstract final class Touch {
  static const primary = 56.0;
  static const min = 48.0;
  static const gap = 12.0;
}

/// Khoảng cách lưới chuẩn Apple HIG (4 / 8 / 12 / 16 / 20 / 24 dp).
abstract final class Spacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

/// Bo góc đồng tâm chuẩn Apple HIG: thẻ 24dp, nút/ô nhập 12dp, viên thuốc 999dp, bottom sheet 28dp.
abstract final class Radii {
  static const card = 24.0;
  static const control = 12.0;
  static const chip = 10.0;
  static const pill = 999.0;
  static const sheet = 28.0;
  static const glassBar = 30.0;
  static const glassAccessory = 26.0;

  /// Tính bán kính góc trong đồng tâm với vỏ ngoài dựa trên khoảng đệm.
  static double concentric(double outer, double inset) => (outer - inset).clamp(8.0, outer);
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

  // Phân cấp chữ 4 tầng theo Apple Dynamic Type, giữ cỡ chữ gốc lớn dễ đọc cho người lớn tuổi.
  const baseText = TextTheme(
    displaySmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.1,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 26,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      height: 1.2,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      height: 1.25,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      height: 1.3,
    ),
    titleMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.3,
    ),
    bodyLarge: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 17,
      fontWeight: FontWeight.w400,
      height: 1.45,
    ),
    bodyMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.4,
    ),
    bodySmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.35,
    ),
    labelLarge: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 17,
      fontWeight: FontWeight.w600,
      height: 1.2,
    ),
    labelMedium: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      fontFamily: 'Be Vietnam Pro',
      fontFamilyFallback: ['Roboto', 'sans-serif'],
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
    ),
  );
  // Gộp với bộ chữ chuẩn để kiểu chữ dùng riêng (nút bấm…) cũng có đủ họ font.
  final text = Typography.material2021(platform: TargetPlatform.iOS).black.merge(baseText);

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control));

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
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    // Thanh điều hướng dưới: luôn hiện chữ, ô chọn bo tròn nền xanh nhạt kiểu Apple Tab Bar.
    navigationBarTheme: NavigationBarThemeData(
      height: 80,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySoft,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
      ),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: AppColors.ink, size: 26)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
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
        backgroundColor: AppColors.surfaceLow,
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.divider, width: 1.2),
        textStyle: text.labelLarge,
        shape: shape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(Touch.min, Touch.min),
        foregroundColor: AppColors.primary,
        textStyle: text.labelLarge,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0.5,
      shadowColor: AppColors.cardShadow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: const BorderSide(color: AppColors.divider, width: 0.8),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.control)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: const BorderSide(color: AppColors.divider, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
      ),
      labelStyle: text.bodyLarge?.copyWith(color: AppColors.inkMuted),
      hintStyle: text.bodyLarge?.copyWith(color: AppColors.inkMuted),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 0.8),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
      contentTextStyle: text.bodyLarge?.copyWith(color: Colors.white),
    ),
  );
}

/// Kích thước biểu tượng tăng theo cỡ chữ (tối đa x1.6) để biểu tượng không bị "lọt thỏm" cạnh chữ lớn.
double iconSize(BuildContext context, double base) {
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
  return base * scale;
}
