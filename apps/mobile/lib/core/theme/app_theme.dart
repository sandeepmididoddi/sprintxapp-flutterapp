import 'package:flutter/material.dart';

import 'theme_controller.dart';

/// Shared SprintX color tokens & dynamic Light/Dark theme builder for all 3 presets.
abstract final class AppColors {
  static const Color primaryBlue = Color(0xFF1B4FE0);
  static const Color brightBlue = Color(0xFF2557F6);
  static const Color accentViolet = Color(0xFF7C3AED);
  static const Color accentPink = Color(0xFFD96BD9);
  static const Color accentGreen = Color(0xFF10B981);
  static const Color mintEnd = Color(0xFF6EE7B7);
  static const Color lavenderWash = Color(0xFFF3F0FF);
  static const Color profileCyan = Color(0xFF67E8F9);
  static const Color darkNav = Color(0xFF0B0F1A);
  static const Color canvas = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF3F4F6);
  static const Color border = Color(0xFFE5E7EB);
  static const Color hairline = Color(0x14000000);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF9CA3AF);
}

abstract final class AppTheme {
  static TextTheme _textTheme(
    Color primary,
    Color secondary, {
    String? displayFontFamily,
  }) {
    return TextTheme(
      headlineSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: displayFontFamily == 'Caveat' ? 27 : 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        height: 1.2,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: displayFontFamily == 'Caveat' ? 24 : 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.25,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: displayFontFamily == 'Caveat' ? 20 : 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 1.3,
        color: primary,
      ),
      bodyLarge: TextStyle(fontSize: 15, height: 1.5, color: primary),
      bodyMedium: TextStyle(fontSize: 13.5, height: 1.45, color: primary),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondary),
      labelLarge: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: primary),
    );
  }

  static ThemeData build(
    SprintXThemePreset preset, {
    required Brightness brightness,
    SprintXFontPairing fontPairing = SprintXFontPairing.jakartaInter,
  }) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? preset.darkPrimary : preset.lightPrimary;
    final secondary = isDark ? preset.darkSecondary : preset.lightSecondary;
    final canvas = isDark ? preset.darkCanvas : preset.lightCanvas;
    final surface = isDark ? preset.darkSurface : preset.lightSurface;
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor = isDark ? const Color(0x22FFFFFF) : const Color(0x14000000);
    final displayFont = fontPairing == SprintXFontPairing.caveatInter ? 'Caveat' : null;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: surface,
        brightness: brightness,
      ),
      scaffoldBackgroundColor: canvas,
      textTheme: _textTheme(textPrimary, textSecondary, displayFontFamily: displayFont),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(color: textPrimary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: isDark
            ? const Color(0xFF0C0C18).withValues(alpha: 0.48)
            : Colors.white.withValues(alpha: 0.34),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.20)
                : Colors.white.withValues(alpha: 0.72),
            width: 1.0,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF101020).withValues(alpha: 0.90)
            : Colors.white.withValues(alpha: 0.92),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.24)
                : primary.withValues(alpha: 0.22),
            width: 1.1,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: isDark
            ? const Color(0xFF191930).withValues(alpha: 0.88)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.90),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.28)
                : primary.withValues(alpha: 0.30),
            width: 1.1,
          ),
        ),
        contentTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: primary,
        closeIconColor: textSecondary,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF191930).withValues(alpha: 0.92)
              : Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.26)
                : primary.withValues(alpha: 0.28),
          ),
        ),
        textStyle: TextStyle(
          color: textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark
            ? const Color(0xFF141428).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.94),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.24)
                : primary.withValues(alpha: 0.24),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xFF10101C) : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.45),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.16) : Colors.white,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          backgroundColor: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.white.withValues(alpha: 0.65),
          side: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.22) : Colors.white,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: isDark ? Colors.black : Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.24), width: 0.9),
          ),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  static ThemeData light() => build(SprintXThemePreset.signature, brightness: Brightness.light);
  static ThemeData dark() => build(SprintXThemePreset.signature, brightness: Brightness.dark);
}
