import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Placeholder tab for Phase 5 Communities (`ECO-MOB-001`) keeping the 5-tab bar cohesive.
class CommunityPlaceholderScreen extends StatelessWidget {
  const CommunityPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final communities = [
      ('SprintX.Com Joint Community', '1M Connects'),
      ('AI Robotics', '10M Connects'),
      ('Early Stage Startups', '80k Connects'),
      ('Investments', '10K Explorers'),
      ('Co-Founders Choice', '40K Connects'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.lavenderWash,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Communities & live chat arrive in Phases 4–5 (previewing Figma layout).',
              style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
          ),
          ...communities.map(
            (c) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryBlue,
                  child: Icon(Icons.groups, color: Colors.white),
                ),
                title: Text(c.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(c.$2),
                trailing: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                    minimumSize: const Size(100, 36),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Join requests activate in Phase 5.')),
                    );
                  },
                  child: const Text('Join', style: TextStyle(fontSize: 12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
