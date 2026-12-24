import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_logo.dart';

/// Screen ID: `AUTH-MOB-007` — Welcome To SprintX
/// Upgraded with **Premium Glassmorphism + Soft Neumorphism + Mesh Gradient + 3D Floating Elements**.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SprintXGlassColors.obsidian,
      body: MeshGradientBackdrop(
        forceDark: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Subtle floating 3D gemstone accent in the background
            Positioned(
              top: 40,
              right: -50,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.45,
                  child: Image.asset(
                    'assets/images/gem_hero.png',
                    width: 210,
                    height: 210,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      ),
                    ),
                    const Spacer(),
                    GlassContainer(
                      borderRadius: 28,
                      blurSigma: 16,
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                      tintColor: Colors.white.withValues(alpha: 0.08),
                      borderColor: Colors.white.withValues(alpha: 0.16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Welcome To SprintX',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Connect with founders, investors, hubs & live events worldwide.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFB8B8CC),
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const SprintXLogo(size: 164),
                          const SizedBox(height: 30),
                          NeumorphicPillButton(
                            label: 'Register',
                            onPressed: () => context.push('/auth/register'),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accentGreen,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () => context.push('/auth/sign-in'),
                              child: const Text(
                                'Sign In',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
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
