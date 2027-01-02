import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Three core selectable SprintX theme presets derived from the user's color plates.
enum SprintXThemePreset {
  signature(
    label: 'SprintX Liquid Glass',
    subtitle: 'Signature Violet + Electric Sky Glass',
    heroStart: Color(0xFF281096),
    heroEnd: Color(0xFF6B42F6),
    lightPrimary: Color(0xFF6D28D9),
    lightSecondary: Color(0xFF0EA5E9),
    lightCanvas: Color(0xFFF3ECFF),
    lightSurface: Color(0xFFFFFFFF),
    darkPrimary: Color(0xFF7C3AED),
    darkSecondary: Color(0xFF0EA5E9),
    darkCanvas: Color(0xFF090814),
    darkSurface: Color(0xFF100E1E),
  ),
  // Parked for future Pro / white-label customization (UI selector commented out in Settings).
  emerald(
    label: 'Emerald Growth',
    subtitle: 'Calm, premium & growth-focused (Emerald + Teal)',
    heroStart: Color(0xFF064E3B),
    heroEnd: Color(0xFF0F766E),
    lightPrimary: Color(0xFF059669),
    lightSecondary: Color(0xFF0F766E),
    lightCanvas: Color(0xFFF4FBF8),
    lightSurface: Color(0xFFFFFFFF),
    darkPrimary: Color(0xFF34D399),
    darkSecondary: Color(0xFF2DD4BF),
    darkCanvas: Color(0xFF071310),
    darkSurface: Color(0xFF0F201B),
  ),
  aurora(
    label: 'Aurora Electric',
    subtitle: 'Vibrant and creative (Cyan + Magenta)',
    heroStart: Color(0xFF312E81),
    heroEnd: Color(0xFF9333EA),
    lightPrimary: Color(0xFF6366F1),
    lightSecondary: Color(0xFFEC4899),
    lightCanvas: Color(0xFFF5F3FF),
    lightSurface: Color(0xFFFFFFFF),
    darkPrimary: Color(0xFF22D3EE),
    darkSecondary: Color(0xFFF472B6),
    darkCanvas: Color(0xFF0B0914),
    darkSurface: Color(0xFF151226),
  );

  const SprintXThemePreset({
    required this.label,
    required this.subtitle,
    required this.heroStart,
    required this.heroEnd,
    required this.lightPrimary,
    required this.lightSecondary,
    required this.lightCanvas,
    required this.lightSurface,
    required this.darkPrimary,
    required this.darkSecondary,
    required this.darkCanvas,
    required this.darkSurface,
  });

  final String label;
  final String subtitle;
  final Color heroStart;
  final Color heroEnd;
  final Color lightPrimary;
  final Color lightSecondary;
  final Color lightCanvas;
  final Color lightSurface;
  final Color darkPrimary;
  final Color darkSecondary;
  final Color darkCanvas;
  final Color darkSurface;
}

enum SprintXFontPairing {
  inter('Inter', 'Crisp modern startup neo-grotesk'),
  poppins('Poppins', 'Clean balanced open-source style'),
  // Parked options for future Pro / white-label customization:
  jakartaInter('Plus Jakarta Sans', 'Sharp modern startup feel'),
  manropeInter('Manrope', 'Geometric & crisp numbers'),
  caveatInter('Caveat', 'Expressive handwritten founder style');

  const SprintXFontPairing(this.label, this.description);
  final String label;
  final String description;
}

enum SprintXFontWeight {
  regular('Regular', 'Clean balanced readability'),
  semiBold('Semi Bold', 'Crisp slightly bold feel');

  const SprintXFontWeight(this.label, this.description);
  final String label;
  final String description;
}

class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.preset = SprintXThemePreset.signature,
    this.fontPairing = SprintXFontPairing.inter,
    this.fontWeight = SprintXFontWeight.regular,
    this.textScale = 1.0,
    this.hapticsEnabled = true,
    this.pushNotifications = true,
    this.emailNotifications = true,
    this.mentionsReplies = true,
    this.publicProfile = true,
    this.biometricLockEnabled = false,
  });

  final ThemeMode themeMode;
  final SprintXThemePreset preset;
  final SprintXFontPairing fontPairing;
  final SprintXFontWeight fontWeight;
  final double textScale;
  final bool hapticsEnabled;
  final bool pushNotifications;
  final bool emailNotifications;
  final bool mentionsReplies;
  final bool publicProfile;
  final bool biometricLockEnabled;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    SprintXThemePreset? preset,
    SprintXFontPairing? fontPairing,
    SprintXFontWeight? fontWeight,
    double? textScale,
    bool? hapticsEnabled,
    bool? pushNotifications,
    bool? emailNotifications,
    bool? mentionsReplies,
    bool? publicProfile,
    bool? biometricLockEnabled,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      preset: preset ?? this.preset,
      fontPairing: fontPairing ?? this.fontPairing,
      fontWeight: fontWeight ?? this.fontWeight,
      textScale: textScale ?? this.textScale,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      mentionsReplies: mentionsReplies ?? this.mentionsReplies,
      publicProfile: publicProfile ?? this.publicProfile,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() => const AppSettingsState();

  void setThemeMode(ThemeMode mode) => state = state.copyWith(themeMode: mode);
  void setPreset(SprintXThemePreset preset) => state = state.copyWith(preset: preset);
  void setFontPairing(SprintXFontPairing pairing) => state = state.copyWith(fontPairing: pairing);
  void setFontWeight(SprintXFontWeight weight) => state = state.copyWith(fontWeight: weight);
  void setTextScale(double scale) => state = state.copyWith(textScale: scale);
  void toggleHaptics(bool v) => state = state.copyWith(hapticsEnabled: v);
  void togglePush(bool v) => state = state.copyWith(pushNotifications: v);
  void toggleEmail(bool v) => state = state.copyWith(emailNotifications: v);
  void toggleMentions(bool v) => state = state.copyWith(mentionsReplies: v);
  void togglePublicProfile(bool v) => state = state.copyWith(publicProfile: v);
  void toggleBiometricLock(bool v) => state = state.copyWith(biometricLockEnabled: v);
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);
