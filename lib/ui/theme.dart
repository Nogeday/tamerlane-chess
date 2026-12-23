import 'package:material_ui/material_ui.dart';

/// Matte, calm, high-contrast color palette and typography for Timur Satrancı.
abstract final class AppColors {
  static const Color background = Color(0xFF141A24);
  static const Color surface = Color(0xFF1D2532);
  static const Color surfaceRaised = Color(0xFF242E3E);
  static const Color border = Color(0xFF334055);
  static const Color textPrimary = Color(0xFFF2EAD8);
  static const Color textSecondary = Color(0xFFA9B4C2);

  static const Color lightSquare = Color(0xFFE8DBBE);
  static const Color darkSquare = Color(0xFFC2A274);
  static const Color plainSquare = Color(0xFFD8C49B);
  static const Color citadel = Color(0xFF6E5A3C);

  static const Color accent = Color(0xFFC8A24B);
  static const Color checkAlert = Color(0xFF8F2E22);

  static const Color whitePieceFill = Color(0xFFFBF7EC);
  static const Color whitePieceStroke = Color(0xFF2B2118);
  static const Color blackPieceFill = Color(0xFF262C36);
  static const Color blackPieceStroke = Color(0xFFF0E4C8);
}

abstract final class AppTheme {
  static const String headingFont = 'ElMessiri';
  static const String bodyFont = 'IBMPlexSans';
  static const double radius = 8.0;
  static const double grid = 8.0;

  static TextStyle headingStyle({
    double size = 24,
    double weight = 600,
    Color color = AppColors.textPrimary,
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: headingFont,
      fontSize: size,
      fontWeight: _toFontWeight(weight),
      fontVariations: <FontVariation>[FontVariation('wght', weight)],
      color: color,
      height: height,
    );
  }

  static TextStyle bodyStyle({
    double size = 14,
    double weight = 400,
    Color color = AppColors.textPrimary,
    double height = 1.4,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: _toFontWeight(weight),
      fontVariations: <FontVariation>[FontVariation('wght', weight)],
      fontFeatures: tabular
          ? const <FontFeature>[FontFeature.tabularFigures()]
          : null,
      color: color,
      height: height,
    );
  }

  static FontWeight _toFontWeight(double w) {
    if (w >= 700) return FontWeight.w700;
    if (w >= 600) return FontWeight.w600;
    if (w >= 500) return FontWeight.w500;
    return FontWeight.w400;
  }

  static ThemeData build() {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.surface,
      dividerColor: AppColors.border,
      fontFamily: bodyFont,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        onPrimary: AppColors.background,
        secondary: AppColors.accent,
        onSecondary: AppColors.background,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.checkAlert,
        onError: AppColors.textPrimary,
        outline: AppColors.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: headingStyle(size: 20, weight: 600),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
          side: BorderSide(color: AppColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.background,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: bodyStyle(
            size: 15,
            weight: 600,
            color: AppColors.background,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: bodyStyle(size: 14, weight: 500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: bodyStyle(size: 14, weight: 600, color: AppColors.accent),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
    return base;
  }
}
