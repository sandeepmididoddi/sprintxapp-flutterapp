import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
  /// Returns a SINGLE open-source font family applied uniformly across the entire app
  /// (zero mixed pairings) whenever the user picks a Font Style in Settings.
  static String fontFamilyFor(SprintXFontPairing style) {
    return switch (style) {
      SprintXFontPairing.inter => GoogleFonts.inter().fontFamily ?? 'Inter',
      SprintXFontPairing.poppins =>
        GoogleFonts.poppins().fontFamily ?? 'Poppins',
      SprintXFontPairing.jakartaInter =>
        GoogleFonts.plusJakartaSans().fontFamily ?? 'Plus Jakarta Sans',
      SprintXFontPairing.manropeInter =>
        GoogleFonts.manrope().fontFamily ?? 'Manrope',
      // Bundled locally in assets/fonts/Caveat-Regular.ttf so it works 100% offline too!
      SprintXFontPairing.caveatInter => 'Caveat',
    };
  }

  static ({String body, String display}) fontFamiliesFor(SprintXFontPairing style) {
    final single = fontFamilyFor(style);
    return (body: single, display: single);
  }

  static TextTheme _buildTextTheme(
    Color primary,
    Color secondary,
    SprintXFontPairing style,
    SprintXFontWeight weight,
  ) {
    final font = fontFamilyFor(style);
    final isCaveat = style == SprintXFontPairing.caveatInter;
    final isSmallBold = weight == SprintXFontWeight.semiBold;
    final bump = isCaveat ? 3.5 : 0.0;

    final bodyW = isSmallBold ? FontWeight.w500 : FontWeight.w400;
    final labelW = isSmallBold ? FontWeight.w600 : FontWeight.w500;
    final titleW = isSmallBold ? FontWeight.w700 : FontWeight.w600;
    final headingW = isSmallBold ? FontWeight.w800 : FontWeight.w700;

    return TextTheme(
      displayLarge: TextStyle(fontFamily: font, color: primary, fontWeight: headingW),
      displayMedium: TextStyle(fontFamily: font, color: primary, fontWeight: headingW),
      displaySmall: TextStyle(fontFamily: font, color: primary, fontWeight: headingW),
      headlineLarge: TextStyle(
        fontFamily: font,
        fontSize: 28 + bump,
        fontWeight: headingW,
        letterSpacing: isCaveat ? 0 : -0.7,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontFamily: font,
        fontSize: 24 + bump,
        fontWeight: headingW,
        letterSpacing: isCaveat ? 0 : -0.6,
        color: primary,
      ),
      headlineSmall: TextStyle(
        fontFamily: font,
        fontSize: 22 + bump,
        fontWeight: headingW,
        letterSpacing: isCaveat ? 0 : -0.5,
        height: 1.2,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontFamily: font,
        fontSize: 19 + bump,
        fontWeight: titleW,
        letterSpacing: isCaveat ? 0 : -0.35,
        height: 1.25,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontFamily: font,
        fontSize: 15.5 + (isCaveat ? 2.5 : 0),
        fontWeight: titleW,
        letterSpacing: isCaveat ? 0 : -0.2,
        height: 1.3,
        color: primary,
      ),
      titleSmall: TextStyle(
        fontFamily: font,
        fontSize: 13.5 + (isCaveat ? 2.0 : 0),
        fontWeight: titleW,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontFamily: font,
        fontSize: 15 + (isCaveat ? 2.5 : 0),
        fontWeight: bodyW,
        height: 1.45,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontFamily: font,
        fontSize: 13.5 + (isCaveat ? 2.0 : 0),
        fontWeight: bodyW,
        height: 1.42,
        color: primary,
      ),
      bodySmall: TextStyle(
        fontFamily: font,
        fontSize: 12 + (isCaveat ? 1.5 : 0),
        fontWeight: bodyW,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontFamily: font,
        fontSize: 13.5 + (isCaveat ? 2.0 : 0),
        fontWeight: labelW,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontFamily: font,
        fontSize: 12 + (isCaveat ? 1.5 : 0),
        fontWeight: labelW,
        color: primary,
      ),
      labelSmall: TextStyle(
        fontFamily: font,
        fontSize: 10.5 + (isCaveat ? 1.5 : 0),
        fontWeight: labelW,
        color: secondary,
      ),
    );
  }

  static ThemeData build(
    SprintXThemePreset preset, {
    required Brightness brightness,
    SprintXFontPairing fontPairing = SprintXFontPairing.inter,
    SprintXFontWeight fontWeight = SprintXFontWeight.regular,
  }) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? preset.darkPrimary : preset.lightPrimary;
    final secondary = isDark ? preset.darkSecondary : preset.lightSecondary;
    final canvas = isDark ? preset.darkCanvas : preset.lightCanvas;
    final surface = isDark ? preset.darkSurface : preset.lightSurface;
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final borderColor = isDark ? const Color(0x1AFFFFFF) : const Color(0x170F172A);
    final font = fontFamilyFor(fontPairing);
    final isCaveat = fontPairing == SprintXFontPairing.caveatInter;
    final isSmallBold = fontWeight == SprintXFontWeight.semiBold;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: font,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: surface,
        brightness: brightness,
      ),
      // Opaque base canvas eliminates transparent overlapping bleed during route transitions.
      // Embedded shell tabs (Home/Explore/Create/NC) opt into Colors.transparent inside MainShellScreen.
      scaffoldBackgroundColor: canvas,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textTheme: _buildTextTheme(textPrimary, textSecondary, fontPairing, fontWeight),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: isCaveat ? 23 : 18,
          fontWeight: isSmallBold ? FontWeight.w800 : FontWeight.w700,
          letterSpacing: isCaveat ? 0 : -0.4,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(color: textPrimary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: isDark
            ? const Color(0xFF121122).withValues(alpha: 0.62)
            : Colors.white.withValues(alpha: 0.72),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.94),
            width: 1.0,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF121122).withValues(alpha: 0.88)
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
        backgroundColor: const Color(0xFF15803D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.34),
            width: 1.0,
          ),
        ),
        contentTextStyle: TextStyle(
          fontFamily: font,
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: isSmallBold ? FontWeight.w600 : FontWeight.w500,
        ),
        actionTextColor: Colors.white,
        closeIconColor: Colors.white70,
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
          fontFamily: font,
          color: textPrimary,
          fontSize: 12,
          fontWeight: isSmallBold ? FontWeight.w600 : FontWeight.w500,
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
        backgroundColor: isDark
            ? const Color(0xFF121122).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.92),
        surfaceTintColor: Colors.transparent,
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
          textStyle: TextStyle(
            fontFamily: font,
            fontSize: isCaveat ? 17 : 14.5,
            fontWeight: isSmallBold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.24), width: 0.9),
          ),
          textStyle: TextStyle(
            fontFamily: font,
            fontSize: isCaveat ? 17 : 14.5,
            fontWeight: isSmallBold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static ThemeData light() => build(SprintXThemePreset.signature, brightness: Brightness.light);
  static ThemeData dark() => build(SprintXThemePreset.signature, brightness: Brightness.dark);
}
