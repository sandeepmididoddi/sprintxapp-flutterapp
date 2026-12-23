import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.caption,
  });

  final IconData icon;
  final String caption;
}

const List<_OnboardingSlide> _slides = [
  _OnboardingSlide(
    icon: Icons.lightbulb_circle_outlined,
    caption: '"Set Up, Connect, And Kickstart Your Startup Journey!"',
  ),
  _OnboardingSlide(
    icon: Icons.rocket_launch_outlined,
    // Note: Figma slides 2 & 3 had duplicate copy; flagged in SCREEN_INVENTORY.md.
    caption: '"Build Your Profile, Share Milestones, And Launch Faster!"',
  ),
  _OnboardingSlide(
    icon: Icons.groups_rounded,
    caption: '"Hubs: Empowering Collaboration, Fueling Startup Growth!"',
  ),
  _OnboardingSlide(
    icon: Icons.trending_up_rounded,
    caption: '"Investors: Discover Potential, Fund Innovation, Drive Success!"',
  ),
  _OnboardingSlide(
    icon: Icons.hub_outlined,
    caption: '"Discover The Amazing Benefits Of Joining Our Community!"',
  ),
];

/// Screen IDs: `AUTH-MOB-002`..`006` — 5-slide onboarding carousel (`screen_01.png`).
class OnboardingCarouselScreen extends StatefulWidget {
  const OnboardingCarouselScreen({super.key});

  @override
  State<OnboardingCarouselScreen> createState() => _OnboardingCarouselScreenState();
}

class _OnboardingCarouselScreenState extends State<OnboardingCarouselScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index >= _slides.length - 1) {
      context.go('/welcome');
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, i) {
                  final slide = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 220,
                          height: 290,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: AppColors.border, width: 4),
                          ),
                          child: Center(
                            child: Icon(slide.icon, size: 88, color: AppColors.primaryBlue),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          slide.caption,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                gradient: LinearGradient(
                  colors: [AppColors.brightBlue, AppColors.mintEnd],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (dot) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 6,
                        width: dot == _index ? 22 : 6,
                        decoration: BoxDecoration(
                          color: dot == _index ? Colors.white : Colors.white54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => context.go('/welcome'),
                        child: const Text(
                          'Skip >>',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _next,
                        child: Text(
                          _index == _slides.length - 1 ? 'Get Started >' : 'Next >',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
