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
      backgroundColor: isDark ? Colors.transparent : null,
      appBar: AppBar(title: const Text('4i Path')),
      body: ListView(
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
    );
  }
}
