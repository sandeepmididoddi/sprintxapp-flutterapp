import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/application/auth_providers.dart';
import '../application/social_providers.dart';
import '../domain/social_models.dart';
import 'sprint_pitch_sheet.dart';

/// Screen ID: `SOC-MOB-005` — Own Profile with Figma cyan wave & Sprints bar (`screen_06`–`07`).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _selectedSubTab = 0;

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);
    final social = ref.watch(socialFeedProvider);
    final displayName = draft.firstName.isEmpty
        ? 'SprintX Founder'
        : '${draft.firstName} ${draft.lastName}'.trim();
    final email = draft.email.isEmpty ? 'founder@sprintx.dev' : draft.email;
    final persona = draft.primaryPersona ?? 'Entrepreneur';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.profileCyan, Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: () => context.go('/foundation'),
                          icon: const Icon(Icons.health_and_safety_outlined, size: 18),
                          label: const Text('API Health'),
                        ),
                        IconButton(
                          tooltip: 'Sign in screen',
                          onPressed: () => context.go('/welcome'),
                          icon: const Icon(Icons.logout_rounded),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: AppColors.accentGreen, width: 3),
                          ),
                          child: const Icon(Icons.person, size: 44, color: AppColors.primaryBlue),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              Chip(
                                label: Text(persona, style: const TextStyle(fontSize: 11)),
                                visualDensity: VisualDensity.compact,
                                side: const BorderSide(color: AppColors.border),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(value: '486', label: 'Followers'),
                        _StatItem(value: '1.2k', label: 'Connections'),
                        _StatItem(value: '100', label: 'Engagements'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: ['Sprints', 'Bio', 'Articles', 'Discover'].asMap().entries.map((entry) {
                  final active = _selectedSubTab == entry.key;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(
                          entry.value,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: active ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                        selected: active,
                        selectedColor: AppColors.primaryBlue,
                        onSelected: (_) => setState(() => _selectedSubTab = entry.key),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: _selectedSubTab == 0
                  ? _SprintsSection(sprints: social.sprints)
                  : _selectedSubTab == 1
                      ? const _BioSection()
                      : _ArticlesSection(count: social.articles.length),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _SprintsSection extends StatelessWidget {
  const _SprintsSection({required this.sprints});

  final List<SprintItem> sprints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SPRINTX GOAL FOR YOUR INNOVATION',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...sprints.map(
          (sprint) => Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 14),
            child: InkWell(
              onTap: () => showSprintPitchSheet(context, sprint),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: sprint.stage.progress,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: const AlwaysStoppedAnimation(AppColors.accentGreen),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('IDEATION', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                        Text('MVP', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                        Text('SEED FUND', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                        Text('READY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2DD4BF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Text(
                                sprint.dayLabel,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              Text(sprint.monthLabel, style: const TextStyle(fontSize: 9)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            sprint.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                        ),
                        const Icon(Icons.add, color: Color(0xFF0D9488)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BioSection extends StatelessWidget {
  const _BioSection();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('About me', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            SizedBox(height: 8),
            Text(
              'Building high-impact products and connecting with founders, investors, and hubs '
              'across the SprintX ecosystem.',
              style: TextStyle(height: 1.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticlesSection extends StatelessWidget {
  const _ArticlesSection({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.article_outlined, color: AppColors.primaryBlue),
        title: Text('$count Articles in Feed'),
        subtitle: const Text('Use the Publish tab to share new updates.'),
      ),
    );
  }
}
