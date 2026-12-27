import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/biometric_lock_service.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../../core/widgets/sprintx_cover.dart';
import '../../auth/application/auth_providers.dart';
import '../../membership/application/membership_providers.dart';
import '../../membership/presentation/badges_sheet.dart';
import '../../membership/presentation/membership_plans_sheet.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/social_providers.dart';
import '../domain/social_models.dart';
import 'sprint_pitch_sheet.dart';
import 'user_profile_sheet.dart';

const Color _kFigmaGreenRing = Color(0xFF22E06B);
const Color _kSprintGreen = Color(0xFF1AD63A);
const Color _kDateTeal = Color(0xFF14B8A6);

/// Screen ID: `SOC-MOB-005` — Pure Liquid Glassmorphism Own Profile
/// Fully adaptive across Light & Dark themes, all theme presets, and all font pairings.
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
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final scheme = Theme.of(ctx).colorScheme;
        final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              MediaQuery.of(ctx).viewInsets.bottom + 14,
            ),
            child: GlassContainer(
              borderRadius: 28,
              blurSigma: 26,
              boxShadow: const [],
              tintColor: isDark
                  ? const Color(0xFF0C0C1A).withValues(alpha: 0.88)
                  : Colors.white.withValues(alpha: 0.88),
              borderColor: isDark
                  ? Colors.white.withValues(alpha: 0.24)
                  : scheme.primary.withValues(alpha: 0.28),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Update Your Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 14),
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
                    Text(
                      'Role',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kSprintXPersonas.map((p) {
                        final selected = persona == p;
                        return ChoiceChip(
                          label: Text(p, style: const TextStyle(fontSize: 11.5)),
                          selected: selected,
                          selectedColor: scheme.primary,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : textColor,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          onSelected: (_) => setModalState(() => persona = p),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: scheme.primary,
                        foregroundColor: Colors.white,
                      ),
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
          ),
        );
      },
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
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final scheme = Theme.of(ctx).colorScheme;
        final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              MediaQuery.of(ctx).viewInsets.bottom + 14,
            ),
            child: GlassContainer(
              borderRadius: 28,
              blurSigma: 26,
              boxShadow: const [],
              tintColor: isDark
                  ? const Color(0xFF0C0C1A).withValues(alpha: 0.88)
                  : Colors.white.withValues(alpha: 0.88),
              borderColor: isDark
                  ? Colors.white.withValues(alpha: 0.24)
                  : scheme.primary.withValues(alpha: 0.28),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Create Innovation Sprint',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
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
                      children: SprintStage.values.map((s) {
                        final selected = stage == s;
                        return ChoiceChip(
                          label: Text(s.label, style: const TextStyle(fontSize: 11)),
                          selected: selected,
                          selectedColor: _kSprintGreen,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : textColor,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setModalState(() => stage = s),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: scheme.primary,
                        foregroundColor: Colors.white,
                      ),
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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);
    final social = ref.watch(socialFeedProvider);
    final mem = ref.watch(membershipProvider);
    final settings = ref.watch(appSettingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final displayName = draft.firstName.isEmpty
        ? 'SprintX Founder'
        : '${draft.firstName} ${draft.lastName}'.trim();
    final email = draft.email.isEmpty ? 'founder@sprintx.dev' : draft.email;
    final persona = draft.primaryPersona ?? 'Entrepreneur';
    final activeCover = resolveSprintXCover(draft.coverKey);
    final headerIconColor = activeCover.lightIcons ? Colors.white : Colors.black87;
    final headerPillBg = activeCover.lightIcons
        ? Colors.black.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.42);

    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final secondaryText = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final glassTint = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.58);
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : scheme.primary.withValues(alpha: 0.18);
    final canvasBase = isDark ? settings.preset.darkCanvas : const Color(0xFFF3F4FA);

    return Scaffold(
      backgroundColor: canvasBase,
      body: Stack(
        children: [
          // Luminous ambient mesh backdrop so Pure Liquid Glass refracts color gracefully
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.85, -0.1),
                    radius: 1.05,
                    colors: [
                      activeCover.glowColor.withValues(alpha: isDark ? 0.20 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.88, 0.55),
                    radius: 1.0,
                    colors: [
                      scheme.primary.withValues(alpha: isDark ? 0.20 : 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Scrollable Liquid Glass Profile content
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 104),
            child: Column(
              children: [
                // Dynamic Profile Cover Header (4I Gems + 6 curated themes)
                SizedBox(
                  height: 238,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      SprintXCoverBanner(
                        cover: activeCover,
                        height: 175,
                      ),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              GlassContainer(
                                borderRadius: 24,
                                blurSigma: 18,
                                boxShadow: const [],
                                tintColor: headerPillBg,
                                borderColor: activeCover.lightIcons
                                    ? Colors.white.withValues(alpha: 0.30)
                                    : Colors.white.withValues(alpha: 0.65),
                                child: IconButton(
                                  tooltip: 'Edit Cover Background',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () async {
                                    final chosen = await showSprintXCoverPickerSheet(
                                      context,
                                      currentName: displayName,
                                      currentRole: persona,
                                      currentAvatarKey: draft.avatarKey,
                                      currentCoverKey: draft.coverKey,
                                    );
                                    if (chosen != null) {
                                      ref.read(onboardingDraftProvider.notifier).selectCover(chosen);
                                    }
                                  },
                                  icon: Icon(Icons.edit_outlined, color: headerIconColor, size: 20),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GlassContainer(
                                borderRadius: 24,
                                blurSigma: 18,
                                boxShadow: const [],
                                tintColor: headerPillBg,
                                borderColor: activeCover.lightIcons
                                    ? Colors.white.withValues(alpha: 0.30)
                                    : Colors.white.withValues(alpha: 0.65),
                                child: IconButton(
                                  tooltip: 'Settings & Themes',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const SettingsScreen(),
                                    ),
                                  ),
                                  icon: Icon(
                                    Icons.settings_outlined,
                                    color: headerIconColor,
                                    size: 20,
                                  ),
                                ),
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
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kFigmaGreenRing.withValues(alpha: 0.25),
                                      blurRadius: 16,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: SprintXAvatar(
                                  name: displayName,
                                  role: persona,
                                  avatarKey: draft.avatarKey,
                                  radius: 54,
                                  borderColor: _kFigmaGreenRing,
                                  borderWidth: 3.5,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 4,
                              bottom: 4,
                              child: InkWell(
                                customBorder: const CircleBorder(),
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
                                child: GlassContainer(
                                  borderRadius: 16,
                                  blurSigma: 16,
                                  boxShadow: const [],
                                  tintColor: isDark
                                      ? const Color(0xFF1A1A2E).withValues(alpha: 0.90)
                                      : Colors.white.withValues(alpha: 0.92),
                                  borderColor: isDark
                                      ? Colors.white.withValues(alpha: 0.32)
                                      : scheme.primary.withValues(alpha: 0.30),
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: Icon(Icons.add, size: 17, color: primaryText),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 146,
                        right: 18,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 19.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    email,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11.5, color: secondaryText),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: _kSprintGreen,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: _openEditProfile,
                              child: GlassContainer(
                                borderRadius: 20,
                                blurSigma: 16,
                                boxShadow: const [],
                                tintColor: glassTint,
                                borderColor: glassBorder,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 13,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      persona,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: primaryText,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 15,
                                      color: secondaryText,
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
                // Pure Liquid Glass Stats Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlassContainer(
                    borderRadius: 22,
                    blurSigma: 22,
                    boxShadow: const [],
                    tintColor: glassTint,
                    borderColor: glassBorder,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatItem(
                            value: '486',
                            label: 'Followers',
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.black.withValues(alpha: 0.08),
                        ),
                        Expanded(
                          child: _StatItem(
                            value: '1.2k',
                            label: 'Connections',
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.black.withValues(alpha: 0.08),
                        ),
                        Expanded(
                          child: _StatItem(
                            value: '100',
                            label: 'Engagements',
                            primaryText: primaryText,
                            secondaryText: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Glowing Liquid Glass Upgrade to SprintX Pro Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => showMembershipPlansSheet(context),
                    child: GlassContainer(
                      borderRadius: 22,
                      blurSigma: 24,
                      boxShadow: const [],
                      tintColor: const Color(0xFF1A103D).withValues(alpha: isDark ? 0.68 : 0.88),
                      borderColor: mem.isPaid
                          ? const Color(0xFF4ADE80).withValues(alpha: 0.55)
                          : const Color(0xFFA78BFA).withValues(alpha: 0.52),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: mem.isPaid
                                  ? const Color(0xFF16A34A).withValues(alpha: 0.28)
                                  : const Color(0xFF7C3AED).withValues(alpha: 0.34),
                              border: Border.all(
                                color: mem.isPaid
                                    ? const Color(0xFF4ADE80).withValues(alpha: 0.55)
                                    : const Color(0xFFC4B5FD).withValues(alpha: 0.5),
                              ),
                            ),
                            child: Icon(
                              mem.isPaid
                                  ? Icons.workspace_premium_rounded
                                  : Icons.auto_awesome_rounded,
                              color: mem.isPaid
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFFDDD6FE),
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mem.isPaid
                                      ? 'SprintX ${mem.activePlan.name} Active'
                                      : 'Upgrade to Pro',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  mem.isPaid
                                      ? '${mem.activePlan.mentorFeeDiscountPct}% off mentor fee · Manage plan'
                                      : 'Verified badge, mentor discounts & priority connects.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                            ),
                            child: Text(
                              mem.isPaid ? 'Manage >' : 'Upgrade >',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Pure Liquid Glass Segmented Capsule Tab Bar with smooth gliding glass lens
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlassContainer(
                    borderRadius: 24,
                    blurSigma: 22,
                    boxShadow: const [],
                    tintColor: glassTint,
                    borderColor: glassBorder,
                    padding: const EdgeInsets.all(5),
                    child: Material(
                      type: MaterialType.transparency,
                      child: SizedBox(
                        height: 38,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const labels = ['Sprints', 'Bio', 'Articles', 'Account'];
                            final tabW = constraints.maxWidth / labels.length;
                            return Stack(
                              children: [
                                // Gliding Liquid Glass lens indicator
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                  left: _selectedSubTab * tabW,
                                  top: 0,
                                  bottom: 0,
                                  width: tabW,
                                  child: IgnorePointer(
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 260),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(19),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isDark
                                              ? [
                                                  Colors.white.withValues(alpha: 0.24),
                                                  activeCover.glowColor.withValues(alpha: 0.28),
                                                ]
                                              : [
                                                  Colors.white.withValues(alpha: 0.92),
                                                  activeCover.glowColor.withValues(alpha: 0.22),
                                                ],
                                        ),
                                        border: Border.all(
                                          color: isDark
                                              ? Colors.white.withValues(alpha: 0.45)
                                              : Colors.white.withValues(alpha: 0.96),
                                          width: 1.25,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Crisp interactive tab labels
                                Row(
                                  children: labels.asMap().entries.map((entry) {
                                    final active = _selectedSubTab == entry.key;
                                    return Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(19),
                                        onTap: () {
                                          if (_selectedSubTab == entry.key) return;
                                          HapticFeedback.selectionClick();
                                          setState(() => _selectedSubTab = entry.key);
                                        },
                                        child: Center(
                                          child: AnimatedScale(
                                            scale: active ? 1.04 : 0.98,
                                            duration: const Duration(milliseconds: 220),
                                            curve: Curves.easeOutCubic,
                                            child: AnimatedDefaultTextStyle(
                                              duration: const Duration(milliseconds: 220),
                                              curve: Curves.easeOutCubic,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight:
                                                    active ? FontWeight.w800 : FontWeight.w600,
                                                color: active
                                                    ? primaryText
                                                    : primaryText.withValues(alpha: 0.66),
                                              ),
                                              child: Text(entry.value, textAlign: TextAlign.center),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_selectedSubTab),
                      child: _selectedSubTab == 0
                          ? _SprintsSection(
                              sprints: social.sprints,
                              onAddSprint: _openNewSprintModal,
                              glassTint: glassTint,
                              glassBorder: glassBorder,
                              primaryText: primaryText,
                              secondaryText: secondaryText,
                              accent: scheme.primary,
                            )
                          : _selectedSubTab == 1
                              ? _BioSection(
                                  onEdit: _openEditProfile,
                                  glassTint: glassTint,
                                  glassBorder: glassBorder,
                                  primaryText: primaryText,
                                  secondaryText: secondaryText,
                                  accent: scheme.primary,
                                )
                              : _selectedSubTab == 2
                                  ? _ArticlesSection(
                                      count: social.articles.length,
                                      glassTint: glassTint,
                                      glassBorder: glassBorder,
                                      primaryText: primaryText,
                                      secondaryText: secondaryText,
                                      accent: scheme.primary,
                                    )
                                  : _AccountHubSection(
                                      onOpenSettings: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const SettingsScreen(),
                                        ),
                                      ),
                                      profiles: social.profiles,
                                      glassTint: glassTint,
                                      glassBorder: glassBorder,
                                      primaryText: primaryText,
                                      secondaryText: secondaryText,
                                      accent: scheme.primary,
                                    ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    required this.primaryText,
    required this.secondaryText,
  });

  final String value;
  final String label;
  final Color primaryText;
  final Color secondaryText;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: primaryText),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11.5, color: secondaryText)),
      ],
    );
  }
}

class _SprintsSection extends StatelessWidget {
  const _SprintsSection({
    required this.sprints,
    required this.onAddSprint,
    required this.glassTint,
    required this.glassBorder,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
  });

  final List<SprintItem> sprints;
  final VoidCallback onAddSprint;
  final Color glassTint;
  final Color glassBorder;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'SPRINTX GOAL FOR YOUR INNOVATION',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                  color: primaryText,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onAddSprint,
              icon: const Icon(Icons.add_rounded, size: 18, color: _kDateTeal),
              label: Text(
                'New',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...sprints.map(
          (sprint) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlassContainer(
              borderRadius: 22,
              blurSigma: 22,
              boxShadow: const [],
              tintColor: glassTint,
              borderColor: glassBorder,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => showSprintPitchSheet(context, sprint),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: sprint.stage.progress,
                            minHeight: 8,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : Colors.black.withValues(alpha: 0.08),
                            valueColor: const AlwaysStoppedAnimation(_kSprintGreen),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: ['IDEATION', 'MVP', 'SEED FUND', 'READY']
                              .map(
                                (label) => Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryText,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF0D9488), Color(0xFF2DD4BF)],
                                ),
                                borderRadius: BorderRadius.circular(12),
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
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: primaryText,
                                ),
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
          ),
        ),
      ],
    );
  }
}

class _BioSection extends StatelessWidget {
  const _BioSection({
    required this.onEdit,
    required this.glassTint,
    required this.glassBorder,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
  });

  final VoidCallback onEdit;
  final Color glassTint;
  final Color glassBorder;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      blurSigma: 22,
      boxShadow: const [],
      tintColor: glassTint,
      borderColor: glassBorder,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'About me',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
              ),
              TextButton(
                onPressed: onEdit,
                child: Text('Edit', style: TextStyle(color: accent, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Building high-impact products and connecting with founders, investors, and hubs '
            'across the SprintX ecosystem.',
            style: TextStyle(height: 1.5, color: secondaryText),
          ),
        ],
      ),
    );
  }
}

class _ArticlesSection extends StatelessWidget {
  const _ArticlesSection({
    required this.count,
    required this.glassTint,
    required this.glassBorder,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
  });

  final int count;
  final Color glassTint;
  final Color glassBorder;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      blurSigma: 22,
      boxShadow: const [],
      tintColor: glassTint,
      borderColor: glassBorder,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: Icon(Icons.article_outlined, color: accent),
          title: Text(
            '$count Articles in Feed',
            style: TextStyle(fontWeight: FontWeight.w700, color: primaryText),
          ),
          subtitle: Text(
            'Use the Publish tab to share new updates.',
            style: TextStyle(color: secondaryText),
          ),
        ),
      ),
    );
  }
}

class _AccountHubSection extends ConsumerWidget {
  const _AccountHubSection({
    required this.onOpenSettings,
    required this.profiles,
    required this.glassTint,
    required this.glassBorder,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
  });

  final VoidCallback onOpenSettings;
  final List<EcosystemProfile> profiles;
  final Color glassTint;
  final Color glassBorder;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final mem = ref.watch(membershipProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final divColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.06);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassContainer(
          borderRadius: 22,
          blurSigma: 22,
          boxShadow: const [],
          tintColor: glassTint,
          borderColor: glassBorder,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.settings_outlined, color: primaryText),
                  title: Text(
                    'Settings',
                    style: TextStyle(fontWeight: FontWeight.w600, color: primaryText),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: secondaryText),
                  onTap: onOpenSettings,
                ),
                Divider(height: 1, indent: 56, color: divColor),
                ListTile(
                  leading: Icon(Icons.credit_card_outlined, color: accent),
                  title: Text(
                    'Plan & Subscription',
                    style: TextStyle(fontWeight: FontWeight.w600, color: primaryText),
                  ),
                  trailing: Text(
                    mem.activePlan.name,
                    style: TextStyle(fontWeight: FontWeight.w700, color: accent),
                  ),
                  onTap: () => showMembershipPlansSheet(context),
                ),
                Divider(height: 1, indent: 56, color: divColor),
                ListTile(
                  leading: Icon(Icons.workspace_premium_outlined, color: primaryText),
                  title: Text(
                    'Badges',
                    style: TextStyle(fontWeight: FontWeight.w600, color: primaryText),
                  ),
                  trailing: Text(
                    '${mem.allBadges.where((b) => b.unlocked).length} unlocked',
                    style: TextStyle(fontSize: 12, color: secondaryText),
                  ),
                  onTap: () => showBadgesSheet(context),
                ),
                Divider(height: 1, indent: 56, color: divColor),
                ListTile(
                  leading: Icon(Icons.account_balance_outlined, color: primaryText),
                  title: Text(
                    'My Cards & Linked Banks',
                    style: TextStyle(fontWeight: FontWeight.w600, color: primaryText),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: secondaryText),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('UPI / Bank payout linking opens with Razorpay live keys.'),
                    ),
                  ),
                ),
                Divider(height: 1, indent: 56, color: divColor),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded, color: Color(0xFF16A34A)),
                  title: Text(
                    'Enable Fingerprint / Face ID',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: primaryText,
                    ),
                  ),
                  value: settings.biometricLockEnabled,
                  activeTrackColor: const Color(0xFF16A34A),
                  onChanged: (next) async {
                    final notifier = ref.read(appSettingsProvider.notifier);
                    if (next) {
                      final res = await ref.read(biometricLockServiceProvider).authenticate();
                      if (!context.mounted) return;
                      if (res.ok) notifier.toggleBiometricLock(true);
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(res.message)));
                    } else {
                      notifier.toggleBiometricLock(false);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Discover Connections',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: primaryText),
        ),
        const SizedBox(height: 8),
        ...profiles.map(
          (p) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassContainer(
              borderRadius: 18,
              blurSigma: 20,
              boxShadow: const [],
              tintColor: glassTint,
              borderColor: glassBorder,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  onTap: () => showUserProfileSheet(context, name: p.name, role: p.subtitle),
                  leading: SprintXAvatar(
                    name: p.name,
                    role: p.subtitle,
                    radius: 20,
                    borderColor: accent.withValues(alpha: 0.45),
                    borderWidth: 1.4,
                  ),
                  title: Text(
                    p.name,
                    style: TextStyle(fontWeight: FontWeight.w700, color: primaryText),
                  ),
                  subtitle: Text(
                    p.subtitle,
                    style: TextStyle(fontSize: 12, color: secondaryText),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: secondaryText),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
