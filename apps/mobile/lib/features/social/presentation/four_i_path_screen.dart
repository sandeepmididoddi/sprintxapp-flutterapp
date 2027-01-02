import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
// FUTURE (Phase 7 — AI/MCP parked): import '../../ai/presentation/ai_pitch_sheet.dart';

class _FourIStage {
  const _FourIStage({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bgColor,
    required this.darkBgColor,
    required this.accentColor,
    required this.actionHint,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color bgColor;
  final Color darkBgColor;
  final Color accentColor;
  final String actionHint;
}

const List<_FourIStage> _stages = [
  _FourIStage(
    title: 'Inspire',
    subtitle: 'Discover ideas, trends & opportunities',
    icon: Icons.lightbulb_outline_rounded,
    bgColor: Color(0xFFF3EFFE),
    darkBgColor: Color(0xFF1F1638),
    accentColor: Color(0xFF6D28D9),
    actionHint: 'Explore Trending Articles and startup stories to spark your next big idea.',
  ),
  _FourIStage(
    title: 'Innovate',
    subtitle: 'Build, validate & grow your solution',
    icon: Icons.rocket_launch_outlined,
    bgColor: Color(0xFFEFF6FF),
    darkBgColor: Color(0xFF11223E),
    accentColor: Color(0xFF1D4ED8),
    actionHint: 'Create an Innovation Sprint in your Profile and move from IDEATION to MVP.',
  ),
  _FourIStage(
    title: 'Initiate',
    subtitle: 'Get funding, mentorship & partnerships',
    icon: Icons.monetization_on_outlined,
    bgColor: Color(0xFFFFF7ED),
    darkBgColor: Color(0xFF36210B),
    accentColor: Color(0xFFF59E0B),
    actionHint: 'Connect with Investors, Mentors, and Hubs inside Explore and NC.',
  ),
  _FourIStage(
    title: 'Impact',
    subtitle: 'Scale, create value & make a difference',
    icon: Icons.trending_up_rounded,
    bgColor: Color(0xFFECFDF5),
    darkBgColor: Color(0xFF0A2A20),
    accentColor: Color(0xFF10B981),
    actionHint: 'Launch publicly, host ecosystem events, and hire talent from Startup Jobs.',
  ),
];

/// Screen matching Image 2 (`4i Path in SprintX`), opened from Option B `4i Path` nav tab.
class FourIPathScreen extends StatelessWidget {
  const FourIPathScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      appBar: AppBar(title: const Text('4i Path')),
      body: MeshGradientBackdrop(
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          GlassContainer(
            borderRadius: 22,
            blurSigma: 14,
            padding: const EdgeInsets.all(18),
            child: Row(
                children: [
                  ClipOval(
                    child: Container(
                      width: 82,
                      height: 82,
                      color: Colors.white,
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        'assets/images/logo_4i.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '4i Path in SprintX',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'A simple, powerful journey for the startup ecosystem.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _stages.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (context, i) {
              final stage = _stages[i];
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    builder: (ctx) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(stage.icon, color: stage.accentColor, size: 28),
                              const SizedBox(width: 10),
                              Text(
                                stage.title,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(stage.subtitle, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          Text(
                            stage.actionHint,
                            style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: primary),
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Got it'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? stage.darkBgColor : stage.bgColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: stage.accentColor.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: stage.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(stage.icon, color: stage.accentColor, size: 26),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        stage.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: stage.accentColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stage.subtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 28),
          // Defer watermark wordmark & boldened skyline artwork until route transition settles
          TransitionDeferred(
            child: Column(
              children: [
                Center(
                  child: Column(
                    children: [
                      Opacity(
                        opacity: isDark ? 0.86 : 0.90,
                        child: ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: isDark
                                ? const [
                                    Color(0xFFC084FC),
                                    Color(0xFF60A5FA),
                                    Color(0xFFF472B6),
                                  ]
                                : [
                                    const Color(0xFF6D28D9),
                                    primary,
                                    SprintXGlassColors.magenta,
                                  ],
                          ).createShader(bounds),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'sprintxapp',
                              style: TextStyle(
                                fontFamily: 'Caveat',
                                fontSize: 36,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Inspire · Innovate · Initiate · Impact',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              letterSpacing: 0.9,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.62)
                                  : const Color(0xFF334155).withValues(alpha: 0.85),
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'SprintX Global Systems · 4i Path Stamp',
                        style: TextStyle(
                          fontSize: 10.5,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.42)
                              : const Color(0xFF475569).withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                // Dual-layer micro-offset thickens thin architectural skyline lines cleanly!
                Opacity(
                  opacity: isDark ? 0.94 : 0.96,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Stack(
                      children: [
                        Transform.translate(
                          offset: const Offset(0.55, 0.35),
                          child: Image.asset(
                            isDark
                                ? 'assets/images/sprintx_skyline_dark.png'
                                : 'assets/images/sprintx_skyline_v2.png',
                            width: double.infinity,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(-0.35, -0.25),
                          child: Image.asset(
                            isDark
                                ? 'assets/images/sprintx_skyline_dark.png'
                                : 'assets/images/sprintx_skyline_v2.png',
                            width: double.infinity,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                        Image.asset(
                          isDark
                              ? 'assets/images/sprintx_skyline_dark.png'
                              : 'assets/images/sprintx_skyline_v2.png',
                          width: double.infinity,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          // FUTURE (Phase 7 — AI/MCP parked):
          // Re-enable this card when AI Pitch Assistant is approved for launch.
          // Card(
          //   child: ListTile(
          //     title: const Text('AI Pitch Assistant'),
          //     onTap: () => showAiPitchSheet(context),
          //   ),
          // ),
        ],
      ),
      ),
    );
  }
}
