import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_widgets.dart';

class _GemstoneSlide {
  const _GemstoneSlide({
    required this.step,
    required this.pillar,
    required this.stoneName,
    required this.colorLabel,
    required this.assetPath,
    required this.values,
    required this.tagline,
    required this.glowColor,
    required this.accentColor,
  });

  final String step;
  final String pillar;
  final String stoneName;
  final String colorLabel;
  final String assetPath;
  final List<String> values;
  final String tagline;
  final Color glowColor;
  final Color accentColor;
}

const List<_GemstoneSlide> _slides = [
  _GemstoneSlide(
    step: '01',
    pillar: 'INSPIRE',
    stoneName: 'Amethyst',
    colorLabel: 'Purple / Pink',
    assetPath: 'assets/images/gem_amethyst.png',
    values: ['Imagination', 'Vision', 'Wisdom', 'Possibility'],
    tagline: 'A great idea begins with inspiration.',
    glowColor: Color(0xFFEC4899),
    accentColor: Color(0xFFC084FC),
  ),
  _GemstoneSlide(
    step: '02',
    pillar: 'INNOVATE',
    stoneName: 'Amber / Citrine',
    colorLabel: 'Orange',
    assetPath: 'assets/images/gem_amber.png',
    values: ['Creativity', 'Original thinking', 'Experimentation', 'Transformation'],
    tagline: 'Ideas become possibilities through innovation.',
    glowColor: Color(0xFFF97316),
    accentColor: Color(0xFFFB923C),
  ),
  _GemstoneSlide(
    step: '03',
    pillar: 'INITIATE',
    stoneName: 'Smoky Quartz',
    colorLabel: 'Black',
    assetPath: 'assets/images/gem_quartz.png',
    values: ['Courage', 'Discipline', 'Grounding', 'Determination'],
    tagline: 'Every great vision needs someone willing to take the first step.',
    glowColor: Color(0xFFF59E0B),
    accentColor: Color(0xFFD6D3D1),
  ),
  _GemstoneSlide(
    step: '04',
    pillar: 'IMPACT',
    stoneName: 'Emerald',
    colorLabel: 'Green',
    assetPath: 'assets/images/gem_emerald.png',
    values: ['Prosperity', 'Growth', 'Relationships', 'Lasting value'],
    tagline: 'Real success is measured by the impact we create.',
    glowColor: Color(0xFF10B981),
    accentColor: Color(0xFF34D399),
  ),
];

/// Screen IDs: `AUTH-MOB-002`..`005` — 4-gemstone full-screen onboarding carousel.
/// Built with **Premium Glassmorphism + Soft Neumorphism + Mesh Gradient + 3D Floating Elements**.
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
    if (_index < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      context.go('/onboarding/persona');
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];

    return Scaffold(
      backgroundColor: SprintXGlassColors.obsidian,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.35),
            radius: 1.05,
            colors: [
              slide.glowColor.withValues(alpha: 0.24),
              const Color(0xFF0A0A14),
              SprintXGlassColors.obsidian,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: step indicator pill + Skip >>
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GlassContainer(
                      forceDark: true,
                      borderRadius: 20,
                      blurSigma: 12,
                      tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.40),
                      borderColor: slide.accentColor.withValues(alpha: 0.42),
                      boxShadow: const [],
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Text(
                        '${slide.step} / 04',
                        style: TextStyle(
                          color: slide.accentColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/onboarding/persona'),
                      child: const Text(
                        'Skip >>',
                        style: TextStyle(
                          color: Color(0xFFC4C4D4),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 4-slide full-screen PageView
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _GemstoneSlideView(slide: _slides[i]),
                ),
              ),
              // Bottom progress dots + Next > / Get Started
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(
                        _slides.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.only(right: 8),
                          width: _index == i ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _index == i
                                ? slide.accentColor
                                : Colors.white.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: _index == _slides.length - 1 ? 156 : 120,
                      child: NeumorphicPillButton(
                        height: 46,
                        label: _index == _slides.length - 1 ? 'Get Started' : 'Next >',
                        onPressed: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GemstoneSlideView extends StatelessWidget {
  const _GemstoneSlideView({required this.slide});

  final _GemstoneSlide slide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          // 3D floating gemstone hero with radial glow
          Flexible(
            flex: 6,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          slide.glowColor.withValues(alpha: 0.42),
                          slide.glowColor.withValues(alpha: 0.12),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Image.asset(
                    slide.assetPath,
                    width: 240,
                    height: 260,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
          ),
          // Frosted glass info card with stone name, tagline & 4 core values
          GlassContainer(
            forceDark: true,
            borderRadius: 26,
            blurSigma: 16,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.44),
            borderColor: slide.accentColor.withValues(alpha: 0.42),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${slide.step} · ${slide.pillar}',
                  style: TextStyle(
                    color: slide.accentColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${slide.stoneName} – ${slide.colorLabel}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  slide.tagline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFD1D1E0),
                    fontSize: 13.5,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: slide.values.map((v) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: slide.glowColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: slide.accentColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        v,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
