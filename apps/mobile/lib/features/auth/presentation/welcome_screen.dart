import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_widgets.dart';

/// Screen ID: `AUTH-MOB-007` — Welcome To SprintX
/// Uses the official transparent SprintX purple swoosh logo + harmonized violet/magenta CTAs.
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
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: GlassContainer(
                              forceDark: true,
                              borderRadius: 28,
                              blurSigma: 18,
                              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                              tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.44),
                              borderColor: const Color(0xFFC084FC).withValues(alpha: 0.40),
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
                                  color: Color(0xFFD4D4E4),
                                  fontSize: 13.5,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 22),
                              // Soft white luminous circular halo so the black "SprintX" text pops
                              Container(
                                width: 172,
                                height: 172,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.92),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF9333EA).withValues(alpha: 0.45),
                                      blurRadius: 28,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/images/logo_sprintx_swoosh.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: 28),
                              // Register CTA harmonized with the SprintX purple/magenta swoosh
                              Container(
                                width: double.infinity,
                                height: 52,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(26),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF7C3AED),
                                      Color(0xFF9333EA),
                                      Color(0xFFC026D3),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF9333EA).withValues(alpha: 0.45),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(26),
                                    onTap: () => context.push('/auth/register'),
                                    child: const Center(
                                      child: Text(
                                        'Register',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              // Sign In frosted violet glass CTA
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: const Color(0xFF9333EA).withValues(alpha: 0.22),
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: const Color(0xFFD8B4FE).withValues(alpha: 0.55),
                                      width: 1.3,
                                    ),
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
                      ),
                    ),
                    ),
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
