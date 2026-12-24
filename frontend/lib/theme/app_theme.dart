import 'package:flutter/material.dart';

/// MedScan App Theme — QIU Branding & DELTA Liquid Glass design system.
///
/// Official QIU Corporate Palette:
/// - Passion Red: #E92D30
/// - QIU Black:   #231F20
/// - QIU White:   #FFFFFF
/// Paired with DELTA pure-neutral Light/Dark surfaces and 3-tier Liquid Glass tokens.
class AppTheme {
  AppTheme._();

  // ─── QIU Corporate Brand & Interactive Tokens ──────────────────────────────
  static const Color primary = Color(0xFFE92D30);       // QIU Passion Red
  static const Color primaryLight = Color(0xFFF2484B);  // Specular top stop
  static const Color primaryDark = Color(0xFFC41E22);   // Hover / pressed / text-on-tint
  static const Color primarySoftLight = Color(0xFFFDEAEA);
  static const Color primarySoftDark = Color(0x38E92D30);
  static const Color primaryOnSoftLight = Color(0xFFC41E22);
  static const Color primaryOnSoftDark = Color(0xFFFFB7BC);

  static const Color qiuBlack = Color(0xFF231F20);
  static const Color qiuWhite = Color(0xFFFFFFFF);

  // Kept for backwards compatibility across existing screens; aligned to QIU Crimson
  static const Color accent = Color(0xFFE92D30);
  static const Color accentLight = Color(0xFFF2484B);

  // ─── Semantic Status Tokens ────────────────────────────────────────────────
  static const Color successLight = Color(0xFF137B64);
  static const Color successSoftLight = Color(0xFFE7F6F1);
  static const Color successDark = Color(0xFF8BDFB5);
  static const Color successSoftDark = Color(0xFF143127);

  static const Color warningLight = Color(0xFF8A5A12);
  static const Color warningSoftLight = Color(0xFFFBF1DE);
  static const Color warningDark = Color(0xFFF2CF8F);
  static const Color warningSoftDark = Color(0xFF352B1A);

  static const Color errorLight = Color(0xFFB3352F);
  static const Color errorSoftLight = Color(0xFFFDECEC);
  static const Color errorDark = Color(0xFFFFB0A9);
  static const Color errorSoftDark = Color(0xFF3A2222);

  static const Color infoLight = Color(0xFF0D6F83);
  static const Color infoSoftLight = Color(0xFFE4F6F9);
  static const Color infoDark = Color(0xFF99D9E8);
  static const Color infoSoftDark = Color(0xFF163139);

  // Legacy static aliases (prefer semantic helpers below when BuildContext is available)
  static const Color error = errorLight;
  static const Color warning = Color(0xFFD98A1A);
  static const Color success = successLight;
  static const Color info = infoLight;

  static Color successColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? successDark : successLight;
  static Color successSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? successSoftDark : successSoftLight;
  static Color warningColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? warningDark : warningLight;
  static Color warningSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? warningSoftDark : warningSoftLight;
  static Color dangerColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? errorDark : errorLight;
  static Color dangerSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? errorSoftDark : errorSoftLight;
  static Color infoColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? infoDark : infoLight;
  static Color infoSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? infoSoftDark : infoSoftLight;
  static Color brandOnSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? primaryOnSoftDark : primaryOnSoftLight;
  static Color brandSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? primarySoftDark : primarySoftLight;

  // ─── Pure Neutral Dark Palette (DELTA Charcoal) ────────────────────────────
  static const Color backgroundDark = Color(0xFF1A1718);
  static const Color surfaceDark = Color(0xFF141213);
  static const Color surfaceVariantDark = Color(0xFF231F20); // QIU Black
  static const Color surfaceElevatedDark = Color(0xFF2A2628);
  static const Color navSurfaceDark = Color(0xFF141213);
  static const Color borderDark = Color(0xFF3E393B);
  static const Color borderStrongDark = Color(0xFF5F595B);

  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFB8B4B5);
  static const Color textTertiaryDark = Color(0xFF8C8789);

  // ─── Pure Neutral Light Palette (DELTA Neutral) ────────────────────────────
  static const Color backgroundLight = Color(0xFFF4F4F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFECECEE);
  static const Color surfaceElevatedLight = Color(0xFFFFFFFF);
  static const Color navSurfaceLight = Color(0xFFF9F9FA);
  static const Color borderLight = Color(0xFFE4E4E7);
  static const Color borderStrongLight = Color(0xFFD4D4D8);

  static const Color textPrimaryLight = Color(0xFF231F20); // QIU Black
  static const Color textSecondaryLight = Color(0xFF65656D);
  static const Color textTertiaryLight = Color(0xFF868690);

  // Legacy neutral fallbacks retained for backwards compatibility
  static const Color textSecondary = textSecondaryLight;
  static const Color textTertiary = textTertiaryLight;
  static const Color surfaceBorder = borderLight;
  static const Color surface = surfaceLight;
  static const Color surfaceVariant = surfaceVariantLight;

  // ─── Corporate Typography ──────────────────────────────────────────────────
  static const String fontFamily = 'Poppins';
  static const List<String> fontFamilyFallback = ['D-DIN', 'Segoe UI', 'Arial', 'sans-serif'];

  // ─── Liquid Glass Gradients ────────────────────────────────────────────────
  static LinearGradient primaryGradient(BuildContext context) => const LinearGradient(
        colors: [primaryLight, primary, primaryDark],
        stops: [0.0, 0.48, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  static LinearGradient primaryHoverGradient(BuildContext context) => const LinearGradient(
        colors: [Color(0xFFF6585B), primary, Color(0xFFB3191D)],
        stops: [0.0, 0.48, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  static LinearGradient dangerGradient(BuildContext context) => const LinearGradient(
        colors: [Color(0xFFC9413A), Color(0xFFB3352F), Color(0xFF942722)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  static LinearGradient accentGradient(BuildContext context) => const LinearGradient(
        colors: [primaryLight, primary, primaryDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient backgroundGradient(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      colors: isDark
          ? const [Color(0xFF161314), backgroundDark, Color(0xFF141213)]
          : const [Color(0xFFECECEE), backgroundLight, Color(0xFFEAEAEF)],
      stops: const [0.0, 0.5, 1.0],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static LinearGradient glassFillGradient(BuildContext context, {bool elevated = false}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return elevated
          ? const LinearGradient(
              colors: [Color(0xCC2C2C32), Color(0xA818181C), Color(0xB8222228)],
              stops: [0.0, 0.54, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : const LinearGradient(
              colors: [Color(0xB8242429), Color(0x94131316), Color(0xA81C1C20)],
              stops: [0.0, 0.52, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
    }
    return elevated
        ? const LinearGradient(
            colors: [Color(0xEBFFFFFF), Color(0xC2FAFAFB), Color(0xD6FFFFFF)],
            stops: [0.0, 0.54, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Color(0xD1FFFFFF), Color(0x9EF8F8F9), Color(0xBDFFFFFF)],
            stops: [0.0, 0.52, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );
  }

  static LinearGradient accentGlassGradient(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? const LinearGradient(
            colors: [Color(0x5CE92D30), Color(0x17FFFFFF), Color(0x38E92D30)],
            stops: [0.0, 0.48, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Color(0x2EE92D30), Color(0xC7FFFFFF), Color(0x1CE92D30)],
            stops: [0.0, 0.48, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );
  }

  // ─── Shadows ───────────────────────────────────────────────────────────────
  static List<BoxShadow> cardShadow(BuildContext context, {bool elevated = false}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: elevated ? 0.46 : 0.38),
          blurRadius: elevated ? 44 : 36,
          offset: Offset(0, elevated ? 18 : 14),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: elevated ? 0.30 : 0.24),
          blurRadius: elevated ? 14 : 10,
          offset: const Offset(0, 3),
        ),
      ];
    }
    return [
      BoxShadow(
        color: qiuBlack.withValues(alpha: elevated ? 0.09 : 0.07),
        blurRadius: elevated ? 40 : 32,
        offset: Offset(0, elevated ? 16 : 12),
      ),
      BoxShadow(
        color: qiuBlack.withValues(alpha: elevated ? 0.05 : 0.04),
        blurRadius: elevated ? 12 : 10,
        offset: const Offset(0, 3),
      ),
    ];
  }

  static List<BoxShadow> primaryShadow(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: primary.withValues(alpha: isDark ? 0.32 : 0.22),
        blurRadius: 22,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: primary.withValues(alpha: isDark ? 0.16 : 0.10),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }

  // ─── Spacing & Radii Tokens (DELTA Spec 2.2) ───────────────────────────────
  static const double radiusXs = 6;
  static const double radiusSm = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusPill = 999;

  static const double controlHeight = 48;
  static const double compactControlHeight = 44;

  // ─── ThemeData Builders ────────────────────────────────────────────────────
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);
  static ThemeData get lightTheme => _buildTheme(Brightness.light);

  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final Color bgColor = isDark ? backgroundDark : backgroundLight;
    final Color surfColor = isDark ? surfaceDark : surfaceLight;
    final Color surfVariant = isDark ? surfaceVariantDark : surfaceVariantLight;
    final Color borderColor = isDark ? borderDark : borderLight;
    final Color tPrimary = isDark ? textPrimaryDark : textPrimaryLight;
    final Color tSecondary = isDark ? textSecondaryDark : textSecondaryLight;
    final Color tTertiary = isDark ? textTertiaryDark : textTertiaryLight;
    final Color errColor = isDark ? errorDark : errorLight;

    final TextTheme baseText = (isDark ? ThemeData.dark() : ThemeData.light()).textTheme;
    final TextTheme textTheme = baseText.apply(
      bodyColor: tPrimary,
      displayColor: tPrimary,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      scaffoldBackgroundColor: bgColor,
      colorScheme: isDark
          ? ColorScheme.dark(
              primary: primary,
              onPrimary: qiuWhite,
              primaryContainer: primarySoftDark,
              onPrimaryContainer: primaryOnSoftDark,
              secondary: primaryOnSoftDark,
              onSecondary: qiuBlack,
              surface: surfaceDark,
              onSurface: textPrimaryDark,
              onSurfaceVariant: textSecondaryDark,
              surfaceContainerHighest: surfaceVariantDark,
              outline: borderDark,
              outlineVariant: borderStrongDark,
              error: errColor,
              onError: qiuBlack,
            )
          : ColorScheme.light(
              primary: primary,
              onPrimary: qiuWhite,
              primaryContainer: primarySoftLight,
              onPrimaryContainer: primaryOnSoftLight,
              secondary: primaryDark,
              onSecondary: qiuWhite,
              surface: surfaceLight,
              onSurface: textPrimaryLight,
              onSurfaceVariant: textSecondaryLight,
              surfaceContainerHighest: surfaceVariantLight,
              outline: borderLight,
              outlineVariant: borderStrongLight,
              error: errColor,
              onError: qiuWhite,
            ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: tPrimary,
        ),
        iconTheme: IconThemeData(color: tPrimary),
      ),
      cardTheme: CardThemeData(
        color: surfColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: qiuWhite,
          disabledBackgroundColor: isDark ? const Color(0xFF2B2729) : const Color(0xFFE4E4E7),
          disabledForegroundColor: tTertiary,
          elevation: 0,
          minimumSize: const Size(0, controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tPrimary,
          side: BorderSide(color: borderColor),
          minimumSize: const Size(0, compactControlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? primaryOnSoftDark : primaryDark,
          minimumSize: const Size(0, compactControlHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfColor.withValues(alpha: isDark ? 0.78 : 0.86),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        floatingLabelStyle: TextStyle(
          color: isDark ? primaryOnSoftDark : primaryDark,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(
            color: isDark ? primaryOnSoftDark : primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: errColor, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: errColor, width: 1.5),
        ),
        labelStyle: TextStyle(color: tSecondary),
        hintStyle: TextStyle(color: tTertiary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(qiuWhite),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: isDark ? borderStrongDark : borderStrongLight, width: 1.5),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfColor,
        selectedItemColor: primary,
        unselectedItemColor: tSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? surfaceElevatedDark : qiuBlack,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: qiuWhite,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: isDark ? borderDark : Colors.transparent),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: BorderSide(color: borderColor),
        ),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: tPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          color: tSecondary,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfVariant,
        selectedColor: isDark ? primarySoftDark : primarySoftLight,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: tPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusPill),
          side: BorderSide(color: borderColor),
        ),
      ),
    );
  }
}
