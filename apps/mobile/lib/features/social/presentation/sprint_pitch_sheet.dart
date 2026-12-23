import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/social_models.dart';

/// Screen ID: `SOC-MOB-006` — Sprint Pitch Detail modal (`screen_07.png`).
Future<void> showSprintPitchSheet(BuildContext context, SprintItem sprint) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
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
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PitchBlock(title: 'The Problem?', body: sprint.problem),
          _PitchBlock(title: 'The Solution?', body: sprint.solution),
          _PitchBlock(title: 'Prototype', body: sprint.prototype),
          _PitchBlock(title: 'Market Research & Feasibility Study', body: sprint.marketResearch),
          _PitchBlock(title: 'Pilot Programs & Testing', body: sprint.pilotPrograms),
          _PitchBlock(title: 'Funding', body: sprint.funding),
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
  const _PitchBlock({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(color: AppColors.textSecondary, height: 1.45)),
        ],
      ),
    );
  }
}
