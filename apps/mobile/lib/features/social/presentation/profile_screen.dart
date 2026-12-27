import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../auth/application/auth_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/social_providers.dart';
import '../domain/social_models.dart';
import 'sprint_pitch_sheet.dart';
import 'user_profile_sheet.dart';

const Color _kWaveCyanTop = Color(0xFF63F5FF);
const Color _kWaveCyanMid = Color(0xFFBDFBFF);
const Color _kFigmaBlue = Color(0xFF1B4FE0);
const Color _kFigmaGreenRing = Color(0xFF22E06B);
const Color _kSprintGreen = Color(0xFF1AD63A);
const Color _kDateTeal = Color(0xFF33D1CC);

/// Screen ID: `SOC-MOB-005` — Own Profile matching Figma `Pro Max - 44, 46, 48, 49, 51`.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _selectedSubTab = 0;

  void _openEditProfile() {
    final draft = ref.read(onboardingDraftProvider);
    final firstCtrl = TextEditingController(text: draft.firstName);
    final lastCtrl = TextEditingController(text: draft.lastName);
    var persona = draft.primaryPersona ?? 'Entrepreneur';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            20,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Update Your Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: firstCtrl,
                      decoration: const InputDecoration(labelText: 'First Name'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: lastCtrl,
                      decoration: const InputDecoration(labelText: 'Last Name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Role', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kSprintXPersonas
                    .map(
                      (p) => ChoiceChip(
                        label: Text(p, style: const TextStyle(fontSize: 11.5)),
                        selected: persona == p,
                        selectedColor: _kFigmaBlue,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: persona == p ? Colors.white : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setModalState(() => persona = p),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _kFigmaBlue),
                onPressed: () {
                  ref.read(onboardingDraftProvider.notifier).saveRegistration(
                        firstName: firstCtrl.text,
                        lastName: lastCtrl.text,
                        username: draft.username,
                        email: draft.email,
                        phoneNumber: draft.phoneNumber,
                        dateOfBirth: draft.dateOfBirth,
                      );
                  ref.read(onboardingDraftProvider.notifier).selectPersona(persona);
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile updated.')),
                  );
                },
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openNewSprintModal() {
    final titleCtrl = TextEditingController();
    final problemCtrl = TextEditingController();
    final solutionCtrl = TextEditingController();
    var stage = SprintStage.ideation;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            20,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Create Innovation Sprint',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Sprint Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: problemCtrl,
                decoration: const InputDecoration(labelText: 'Problem Statement'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: solutionCtrl,
                decoration: const InputDecoration(labelText: 'Your Solution'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: SprintStage.values
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s.label, style: const TextStyle(fontSize: 11)),
                        selected: stage == s,
                        selectedColor: _kSprintGreen,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: stage == s ? Colors.white : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setModalState(() => stage = s),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _kFigmaBlue),
                onPressed: () {
                  if (titleCtrl.text.trim().isEmpty) return;
                  ref.read(socialFeedProvider.notifier).addSprint(
                        SprintItem(
                          id: 'sp-${DateTime.now().millisecondsSinceEpoch}',
                          dayLabel: '${DateTime.now().day}',
                          monthLabel: 'NOW',
                          title: titleCtrl.text.trim(),
                          stage: stage,
                          problem: problemCtrl.text.trim().isEmpty
                              ? 'To be defined.'
                              : problemCtrl.text.trim(),
                          solution: solutionCtrl.text.trim().isEmpty
                              ? 'To be defined.'
                              : solutionCtrl.text.trim(),
                          prototype: 'Draft stage',
                          marketResearch: 'In progress',
                          pilotPrograms: 'Planned',
                          funding: 'Update with round target',
                        ),
                      );
                  Navigator.of(ctx).pop();
                },
                child: const Text('Create Sprint'),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
        padding: const EdgeInsets.only(bottom: 92),
        child: Column(
          children: [
            // Exact Figma cyan curved wave top header
            SizedBox(
              height: 235,
              width: double.infinity,
              child: Stack(
                children: [
                  CustomPaint(
                    size: const Size(double.infinity, 175),
                    painter: _ProfileWavePainter(),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton.icon(
                            onPressed: () => context.go('/foundation'),
                            icon: const Icon(
                              Icons.monitor_heart_outlined,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                            label: const Text(
                              'API Health',
                              style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Edit Profile',
                                onPressed: _openEditProfile,
                                icon: const Icon(Icons.edit_outlined, color: Colors.black87),
                              ),
                              IconButton(
                                tooltip: 'Settings & Themes',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SettingsScreen(),
                                  ),
                                ),
                                icon: const Icon(Icons.settings_outlined, color: Colors.black87),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 8,
                    child: Stack(
                      children: [
                        GestureDetector(
                          onTap: () async {
                            final chosen = await showSprintXAvatarPickerSheet(
                              context,
                              currentName: displayName,
                              currentRole: persona,
                              currentAvatarKey: draft.avatarKey,
                            );
                            if (chosen != null) {
                              ref.read(onboardingDraftProvider.notifier).selectAvatar(chosen);
                            }
                          },
                          child: Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: _kFigmaGreenRing, width: 3.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: SprintXAvatar(
                              name: displayName,
                              role: persona,
                              avatarKey: draft.avatarKey,
                              radius: 50,
                              borderColor: Colors.transparent,
                              borderWidth: 0,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: InkWell(
                            onTap: () async {
                              final chosen = await showSprintXAvatarPickerSheet(
                                context,
                                currentName: displayName,
                                currentRole: persona,
                                currentAvatarKey: draft.avatarKey,
                              );
                              if (chosen != null) {
                                ref.read(onboardingDraftProvider.notifier).selectAvatar(chosen);
                              }
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(Icons.add, size: 17, color: AppColors.textPrimary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 146,
                    right: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                email,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 14,
                              color: _kSprintGreen,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: _openEditProfile,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.info_outline_rounded,
                                    size: 13, color: _kFigmaBlue),
                                const SizedBox(width: 6),
                                Text(
                                  persona,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 15,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatItem(value: '486', label: 'Followers'),
                  _StatItem(value: '1.2k', label: 'Connections'),
                  _StatItem(value: '100', label: 'Engagements'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Exact Figma blue pill segmented tab bar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: ['Sprints', 'Bio', 'Articles', 'Discover'].asMap().entries.map((entry) {
                  final active = _selectedSubTab == entry.key;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedSubTab = entry.key);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? _kFigmaBlue : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          entry.value,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: _selectedSubTab == 0
                  ? _SprintsSection(
                      sprints: social.sprints,
                      onAddSprint: _openNewSprintModal,
                    )
                  : _selectedSubTab == 1
                      ? _BioSection(onEdit: _openEditProfile)
                      : _selectedSubTab == 2
                          ? _ArticlesSection(count: social.articles.length)
                          : _DiscoverSection(profiles: social.profiles),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [_kWaveCyanTop, _kWaveCyanMid, Colors.white],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(rect);

    final path = Path()
      ..lineTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.22,
        size.height * 0.42,
        size.width * 0.52,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.80,
        size.height * 0.90,
        size.width,
        size.height * 0.62,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _SprintsSection extends StatelessWidget {
  const _SprintsSection({required this.sprints, required this.onAddSprint});

  final List<SprintItem> sprints;
  final VoidCallback onAddSprint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'SPRINTX GOAL FOR YOUR INNOVATION',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            TextButton.icon(
              onPressed: onAddSprint,
              icon: const Icon(Icons.add_rounded, size: 18, color: _kDateTeal),
              label: const Text('New', style: TextStyle(fontSize: 12, color: _kFigmaBlue)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...sprints.map(
          (sprint) => Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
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
                        backgroundColor: const Color(0xFFD1D5DB),
                        valueColor: const AlwaysStoppedAnimation(_kSprintGreen),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('IDEATION',
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                        Text('MVP', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                        Text('SEED FUND',
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                        Text('READY', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: _kDateTeal,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Text(
                                sprint.dayLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                sprint.monthLabel,
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            sprint.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                        ),
                        const Icon(Icons.add_rounded, color: _kDateTeal, size: 26),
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
  const _BioSection({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('About me', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                TextButton(onPressed: onEdit, child: const Text('Edit')),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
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
        leading: const Icon(Icons.article_outlined, color: _kFigmaBlue),
        title: Text('$count Articles in Feed'),
        subtitle: const Text('Use the Publish tab to share new updates.'),
      ),
    );
  }
}

class _DiscoverSection extends StatelessWidget {
  const _DiscoverSection({required this.profiles});

  final List<EcosystemProfile> profiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: profiles
          .map(
            (p) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => showUserProfileSheet(context, name: p.name, role: p.subtitle),
                leading: CircleAvatar(
                  backgroundColor: AppColors.lavenderWash,
                  child: Text(p.name.substring(0, 1).toUpperCase()),
                ),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(p.subtitle, style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
              ),
            ),
          )
          .toList(),
    );
  }
}
