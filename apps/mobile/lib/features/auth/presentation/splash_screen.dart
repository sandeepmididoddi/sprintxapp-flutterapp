import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sprintx_logo.dart';

/// Screen ID: `AUTH-MOB-001` — SprintX Splash screen (`screen_01.png`).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(flex: 3),
              const SprintXLogo(size: 200),
              const SizedBox(height: 28),
              const Text(
                '"Where Startups Take\nFlight! Worldwide"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
              const Spacer(flex: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => context.go('/home'),
                    child: const Text(
                      'Explore App',
                      style: TextStyle(color: AppColors.primaryBlue, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/foundation'),
                    child: const Text(
                      'API Health',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Continue to onboarding',
                    onPressed: () => context.go('/onboarding'),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 28),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
