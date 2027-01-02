import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/social_models.dart';

/// Screen ID: `SOC-MOB-006` — Sprint Pitch Detail modal (`screen_07.png`).
Future<void> showSprintPitchSheet(BuildContext context, SprintItem sprint) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  final subColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: isDark
        ? const Color(0xFF121122).withValues(alpha: 0.94)
        : Colors.white.withValues(alpha: 0.94),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      builder: (_, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  sprint.title,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: titleColor),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: Icon(Icons.close, color: titleColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PitchBlock(title: 'The Problem?', body: sprint.problem, titleColor: titleColor, bodyColor: subColor),
          _PitchBlock(title: 'The Solution?', body: sprint.solution, titleColor: titleColor, bodyColor: subColor),
          _PitchBlock(title: 'Prototype', body: sprint.prototype, titleColor: titleColor, bodyColor: subColor),
          _PitchBlock(title: 'Market Research & Feasibility Study', body: sprint.marketResearch, titleColor: titleColor, bodyColor: subColor),
          _PitchBlock(title: 'Pilot Programs & Testing', body: sprint.pilotPrograms, titleColor: titleColor, bodyColor: subColor),
          _PitchBlock(title: 'Funding', body: sprint.funding, titleColor: titleColor, bodyColor: subColor),
          const Divider(height: 28),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline, color: AppColors.accentViolet),
            title: const Text('Pitchdeck File', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              sprint.pitchdeckLocked
                  ? 'Connect with the founder to request access.'
                  : 'Authorized access granted.',
            ),
          ),
        ],
      ),
    ),
  );
}

class _PitchBlock extends StatelessWidget {
  const _PitchBlock({
    required this.title,
    required this.body,
    required this.titleColor,
    required this.bodyColor,
  });

  final String title;
  final String body;
  final Color titleColor;
  final Color bodyColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: titleColor)),
          const SizedBox(height: 4),
          Text(body, style: TextStyle(color: bodyColor, height: 1.45)),
        ],
      ),
    );
  }
}
