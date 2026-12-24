import 'dart:ui';

import 'package:flutter/material.dart';

/// Core design tokens for SprintX's
/// **Premium Glassmorphism + Soft Neumorphism + Mesh Gradient + 3D Floating Elements** system.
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

/// Selective frosted-glass surface.
/// Use ONLY for hero sections, floating navigation, premium cards, and overlays
/// so body text and primary actions remain crisp and readable.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blurSigma = 14,
    this.padding,
    this.margin,
    this.tintColor,
    this.borderColor,
    this.boxShadow,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = tintColor ??
        (isDark
            ? const Color(0xFF141422).withValues(alpha: 0.58)
            : Colors.white.withValues(alpha: 0.72));
    final border = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.black.withValues(alpha: 0.08));

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: border, width: 1),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Soft neumorphic luminous pill button matching the `"Get Started"` CTA on Screen 1.
class NeumorphicPillButton extends StatelessWidget {
  const NeumorphicPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFE7E7EF),
            Color(0xFFD6D6E2),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: SprintXGlassColors.sprintXPurple.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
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
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deep `#050508` obsidian background with subtle ambient mesh glows.
class MeshGradientBackdrop extends StatelessWidget {
  const MeshGradientBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: SprintXGlassColors.obsidian),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle deep purple top-left glow
          Positioned(
            top: -110,
            left: -90,
            child: _AmbientGlow(
              size: 320,
              color: SprintXGlassColors.sprintXPurple.withValues(alpha: 0.22),
            ),
          ),
          // Subtle magenta center glow behind hero gem
          Positioned(
            top: 150,
            right: -60,
            child: _AmbientGlow(
              size: 290,
              color: SprintXGlassColors.magenta.withValues(alpha: 0.16),
            ),
          ),
          // Subtle electric blue bottom-left glow
          Positioned(
            bottom: -90,
            left: -40,
            child: _AmbientGlow(
              size: 260,
              color: SprintXGlassColors.electricBlue.withValues(alpha: 0.14),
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
