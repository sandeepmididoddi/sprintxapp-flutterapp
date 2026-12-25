import 'dart:ui';

import 'package:flutter/material.dart';

/// Core design tokens for SprintX's **Liquid Glassmorphism** design system.
/// Clean translucent surfaces with **subtle shining specular borders ONLY**
/// (zero neumorphic white haze or foggy center shadows).
class SprintXGlassColors {
  const SprintXGlassColors._();

  static const Color obsidian = Color(0xFF050508);
  static const Color deepPurple = Color(0xFF2E1065);
  static const Color sprintXPurple = Color(0xFF7C3AED);
  static const Color electricBlue = Color(0xFF2563EB);
  static const Color magenta = Color(0xFFEC4899);
  static const Color mutedSlate = Color(0xFF737A87);
  static const Color softWhite = Color(0xFFF5F5FA);
}

/// Pure **Liquid Glass** surface:
/// - Deep crystal-clear translucent fill (no milky center glow).
/// - Subtle specular **shining gradient border ONLY** around the rim.
/// - Clean `BackdropFilter` blur for authentic glass refraction.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blurSigma = 16,
    this.padding,
    this.margin,
    this.tintColor,
    this.borderColor,
    this.boxShadow,
    this.forceDark,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;
  final bool? forceDark;

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark ??
        (Theme.of(context).brightness == Brightness.dark ||
            (tintColor != null && tintColor!.computeLuminance() < 0.25));

    final fill = tintColor ??
        (isDark
            ? const Color(0xFF0B0B16).withValues(alpha: 0.42)
            : Colors.white.withValues(alpha: 0.30));

    final rimColor = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.78));

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: const EdgeInsets.all(1.1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              // Subtle liquid-glass rim shine ONLY on the border edges
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  rimColor,
                  rimColor.withValues(alpha: isDark ? 0.08 : 0.22),
                  rimColor.withValues(alpha: isDark ? 0.20 : 0.55),
                ],
              ),
            ),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(
                  (borderRadius - 1.1).clamp(0.0, double.infinity),
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sleek **Liquid Glass** primary pill button (replaces old neumorphic white button).
class NeumorphicPillButton extends StatelessWidget {
  const NeumorphicPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            color: Colors.white.withValues(alpha: 0.90),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 1.0,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(height / 2),
              onTap: onPressed,
              child: Center(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: SprintXGlassColors.obsidian,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Adaptive ambient mesh gradient backdrop:
/// - Dark Mode: `#050508` obsidian with deep-purple, electric-blue & magenta glows.
/// - Light Mode: crisp pastel Indigo–Lavender–Cyan gradient for real glass refraction.
class MeshGradientBackdrop extends StatelessWidget {
  const MeshGradientBackdrop({
    super.key,
    required this.child,
    this.forceDark = false,
  });

  final Widget child;
  final bool forceDark;

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark || Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF050508), Color(0xFF100A24), Color(0xFF050508)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFE0E7FF), Color(0xFFEDE9FE), Color(0xFFCFFAFE)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -80,
            left: -60,
            child: _AmbientGlow(
              size: 360,
              color: SprintXGlassColors.sprintXPurple.withValues(alpha: isDark ? 0.30 : 0.34),
            ),
          ),
          Positioned(
            top: 170,
            right: -60,
            child: _AmbientGlow(
              size: 330,
              color: SprintXGlassColors.magenta.withValues(alpha: isDark ? 0.24 : 0.26),
            ),
          ),
          Positioned(
            bottom: -70,
            left: -20,
            child: _AmbientGlow(
              size: 310,
              color: SprintXGlassColors.electricBlue.withValues(alpha: isDark ? 0.22 : 0.26),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
