import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_widgets.dart';

/// Screen ID: `AUTH-MOB-001` — Redesigned 1st screen matching Reference 1:
/// **Premium Glassmorphism + Soft Neumorphism + Mesh Gradient + 3D Floating Elements**
/// on exact `#050508` obsidian background.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SprintXGlassColors.obsidian,
      body: MeshGradientBackdrop(
        forceDark: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft out-of-focus background gemstone depth layer (upper-left)
            Positioned(
              top: 46,
              left: -58,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 5.5, sigmaY: 5.5),
                  child: Opacity(
                    opacity: 0.72,
                    child: SizedBox(
                      width: 210,
                      height: 210,
                      child: Image.asset(
                        'assets/images/gems_cluster.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.topLeft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Soft out-of-focus background gemstone depth layer (lower-right)
            Positioned(
              bottom: 185,
              right: -46,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
                  child: Opacity(
                    opacity: 0.68,
                    child: Transform.rotate(
                      angle: 0.25,
                      child: SizedBox(
                        width: 220,
                        height: 220,
                        child: Image.asset(
                          'assets/images/gems_cluster.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Foreground interactive content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                child: Column(
                  children: [
                    // Top bar: SprintX wordmark + frosted glass "Sign in" pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(9),
                                gradient: const LinearGradient(
                                  colors: [
                                    SprintXGlassColors.sprintXPurple,
                                    SprintXGlassColors.magenta,
                                  ],
                                ),
                              ),
                              child: const Center(
                                child: Text(
                                  'X',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'SprintX',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                        GlassContainer(
                          forceDark: true,
                          borderRadius: 28,
                          blurSigma: 14,
                          tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.42),
                          borderColor: Colors.white.withValues(alpha: 0.34),
                          boxShadow: const [],
                          child: InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: () => context.go('/auth/sign-in'),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                              child: Text(
                                'Sign in',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Centered 3D floating cluster gemstone with subtle glow & bobbing motion
                    Flexible(
                      flex: 9,
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _floatCtrl,
                          builder: (context, child) {
                            final dy = (0.5 - _floatCtrl.value) * 14.0;
                            return Transform.translate(offset: Offset(0, dy), child: child);
                          },
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 300,
                                height: 300,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      SprintXGlassColors.magenta.withValues(alpha: 0.34),
                                      SprintXGlassColors.sprintXPurple.withValues(alpha: 0.18),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              Image.asset(
                                'assets/images/gems_cluster.png',
                                width: 340,
                                height: 360,
                                fit: BoxFit.contain,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Crisp headline + subtitle pushed lower near the bottom
                    const Text(
                      '"Where Startups Take\nFlight! Worldwide"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Inspire · Innovate · Initiate · Impact — built for founders, investors & hubs.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFB4B4C6),
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    // Soft neumorphic "Get Started" pill button
                    NeumorphicPillButton(
                      label: 'Get Started',
                      onPressed: () => context.go('/onboarding'),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => context.go('/home'),
                          child: const Text(
                            'Explore App',
                            style: TextStyle(
                              color: Color(0xFFC4B5FD),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Text('·', style: TextStyle(color: Colors.white30)),
                        TextButton(
                          onPressed: () => context.go('/foundation'),
                          child: const Text(
                            'API Health',
                            style: TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
