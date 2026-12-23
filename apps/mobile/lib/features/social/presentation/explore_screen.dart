import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/social_providers.dart';

/// Screen ID: `SOC-MOB-003` — Explore & Connections (`screen_06.png`).
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(socialFeedProvider);
    final notifier = ref.read(socialFeedProvider.notifier);
    final query = state.searchQuery.trim().toLowerCase();

    final recommended = state.profiles
        .where(
          (p) =>
              !p.isConnection &&
              (query.isEmpty ||
                  p.name.toLowerCase().contains(query) ||
                  p.subtitle.toLowerCase().contains(query)),
        )
        .toList();
    final connections = state.profiles
        .where(
          (p) =>
              p.isConnection &&
              (query.isEmpty ||
                  p.name.toLowerCase().contains(query) ||
                  p.subtitle.toLowerCase().contains(query)),
        )
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFEDE9FE),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              onChanged: notifier.setSearchQuery,
              decoration: const InputDecoration(
                hintText: 'Search founders, startups, hubs...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'RECOMMENDED',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...recommended.map(
              (p) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person_outline, color: AppColors.primaryBlue),
                  ),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(p.subtitle),
                  trailing: TextButton(
                    onPressed: () => notifier.toggleFollowProfile(p.id),
                    child: Text(p.isFollowing ? 'Following' : 'Follow'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'YOUR CONNECTIONS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...connections.map(
              (p) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.people_outline, color: AppColors.accentGreen),
                  ),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(p.subtitle),
                  trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
