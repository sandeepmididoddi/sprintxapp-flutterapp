import 'dart:ui';

import 'package:flutter/material.dart';

/// Core design tokens for SprintX's **Liquid Glassmorphism** design system.
/// Clean translucent surfaces with **subtle shining specular borders ONLY**
/// (zero neumorphic white haze or foggy center shadows).
class SprintXGlassColors {
  const SprintXGlassColors._();

  // Exact Dark Glass tokens matching the approved Target Demo visual
  static const Color obsidian = Color(0xFF090814);
  static const Color darkMid = Color(0xFF180B30);
  static const Color darkDeepBlue = Color(0xFF0B1628);
  static const Color darkGlassSurface = Color(0xFF100E1E);
  static const Color deepPurple = Color(0xFF2E1065);
  static const Color sprintXPurple = Color(0xFF7C3AED);
  static const Color lightAccentPurple = Color(0xFF6D28D9);
  static const Color electricBlue = Color(0xFF0EA5E9);
  static const Color magenta = Color(0xFFA855F7);
  static const Color mutedSlate = Color(0xFF94A3B8);
  static const Color softWhite = Color(0xFFF8FAFC);

  // Exact Light Glass base gradient tokens
  static const Color lightBgA = Color(0xFFF3ECFF);
  static const Color lightBgB = Color(0xFFE6F4FF);
  static const Color lightBgC = Color(0xFFFDF2F8);

  /// Opaque canvas color matching the active brightness (prevents transparent bleed on transitions).
  static Color opaqueCanvas(Brightness brightness) =>
      brightness == Brightness.dark ? obsidian : lightBgA;
}

/// Pure **Liquid Glass** surface with **transition-aware GPU optimization**:
/// - While the enclosing `ModalRoute` is actively animating (`forward` / `reverse`),
///   `BackdropFilter` is bypassed and replaced by a lightweight frosted fallback fill so
///   screen open/close animations stay locked at 60/120fps.
/// - Once settled (`completed`), `ImageFilter.blur` engages capped strictly at `14.0` max.
/// - Always wrapped in `RepaintBoundary`.
class GlassContainer extends StatefulWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blurSigma = 12,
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
  State<GlassContainer> createState() => _GlassContainerState();
}

class _GlassContainerState extends State<GlassContainer> {
  Animation<double>? _routeAnimation;
  bool _routeAnimating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextAnim = ModalRoute.of(context)?.animation;
    if (nextAnim != _routeAnimation) {
      _routeAnimation?.removeStatusListener(_onStatusChanged);
      _routeAnimation = nextAnim;
      _routeAnimating = _isAnimatingStatus(nextAnim?.status);
      _routeAnimation?.addStatusListener(_onStatusChanged);
    }
  }

  bool _isAnimatingStatus(AnimationStatus? status) =>
      status == AnimationStatus.forward || status == AnimationStatus.reverse;

  void _onStatusChanged(AnimationStatus status) {
    final nowAnimating = _isAnimatingStatus(status);
    if (nowAnimating != _routeAnimating && mounted) {
      setState(() => _routeAnimating = nowAnimating);
    }
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.forceDark ??
        (Theme.of(context).brightness == Brightness.dark ||
            (widget.tintColor != null && widget.tintColor!.computeLuminance() < 0.25));

    final fill = widget.tintColor ??
        (isDark
            ? SprintXGlassColors.darkGlassSurface.withValues(alpha: 0.62)
            : Colors.white.withValues(alpha: 0.72));

    final rimColor = widget.borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.94));

    final effectiveSigma = widget.blurSigma.clamp(0.0, 14.0);
    final innerRadius = (widget.borderRadius - 1.1).clamp(0.0, double.infinity);

    final decoratedContent = Container(
      padding: const EdgeInsets.all(1.1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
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
        padding: widget.padding,
        decoration: BoxDecoration(
          color: _routeAnimating
              ? fill.withValues(alpha: (fill.a + 0.16).clamp(0.0, 0.94))
              : fill,
          borderRadius: BorderRadius.circular(innerRadius),
        ),
        child: widget.child,
      ),
    );

    return RepaintBoundary(
      child: Container(
        margin: widget.margin,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: widget.boxShadow ??
              [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: (_routeAnimating || effectiveSigma <= 0.1)
              ? decoratedContent
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: effectiveSigma, sigmaY: effectiveSigma),
                  child: decoratedContent,
                ),
        ),
      ),
    );
  }
}

/// Defers rendering heavy subtrees (e.g. complex lists, decoded banners, grids) until the
/// incoming `ModalRoute` slide/fade animation completes — keeping frame 1 locked at 60/120fps.
class TransitionDeferred extends StatefulWidget {
  const TransitionDeferred({
    super.key,
    required this.child,
    this.placeholder,
  });

  final Widget child;
  final Widget? placeholder;

  @override
  State<TransitionDeferred> createState() => _TransitionDeferredState();
}

class _TransitionDeferredState extends State<TransitionDeferred> {
  Animation<double>? _routeAnimation;
  bool _ready = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextAnim = ModalRoute.of(context)?.animation;
    if (nextAnim != _routeAnimation) {
      _routeAnimation?.removeStatusListener(_onStatus);
      _routeAnimation = nextAnim;
      final isTransitioning = nextAnim != null &&
          (nextAnim.status == AnimationStatus.forward ||
              nextAnim.status == AnimationStatus.reverse);
      _ready = !isTransitioning;
      if (!_ready) {
        _routeAnimation!.addStatusListener(_onStatus);
      }
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
      _routeAnimation?.removeStatusListener(_onStatus);
      if (mounted && !_ready) {
        setState(() => _ready = true);
      }
    }
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return widget.child;
    return widget.placeholder ?? const SizedBox.shrink();
  }
}

/// Sleek **Liquid Glass** primary pill button (capped blur <= 12, RepaintBoundary).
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
    return RepaintBoundary(
      child: ClipRRect(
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
      ),
    );
  }
}

/// Adaptive **opaque** ambient mesh gradient backdrop (alpha = 1.0 base prevents any
/// transparent bleed between routes during slide/fade transitions).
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
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  colors: [
                    SprintXGlassColors.obsidian,
                    SprintXGlassColors.darkMid,
                    SprintXGlassColors.darkDeepBlue,
                  ],
                  stops: [0.0, 0.52, 1.0],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [
                    SprintXGlassColors.lightBgA,
                    SprintXGlassColors.lightBgB,
                    SprintXGlassColors.lightBgC,
                  ],
                  stops: [0.0, 0.52, 1.0],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -90,
              left: -70,
              child: _AmbientGlow(
                size: 400,
                color: const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.36 : 0.22),
              ),
            ),
            Positioned(
              top: 120,
              right: -90,
              child: _AmbientGlow(
                size: 360,
                color: const Color(0xFF0EA5E9).withValues(alpha: isDark ? 0.26 : 0.18),
              ),
            ),
            Positioned(
              bottom: -85,
              left: 0,
              child: _AmbientGlow(
                size: 380,
                color: const Color(0xFFEC4899).withValues(alpha: isDark ? 0.22 : 0.14),
              ),
            ),
            child,
          ],
        ),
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
