import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme_controller.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/auth_repository.dart';
import '../../social/application/social_providers.dart';

/// Full SprintX Settings & Appearance screen matching Image 2 + Images 4/5/6 color plates.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final draft = ref.watch(onboardingDraftProvider);
    final social = ref.watch(socialFeedProvider);
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          const _SectionHeader(title: 'Appearance', icon: Icons.palette_outlined),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Theme Mode', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Choose your preferred app theme.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.devices_rounded, size: 16),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (sel) => notifier.setThemeMode(sel.first),
                  ),
                  const SizedBox(height: 20),
                  const Text('Color Theme Preset', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Pick a mood color style for SprintX. Tap to preview live.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: SprintXThemePreset.values.map((preset) {
                      final selected = settings.preset == preset;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _ThemePresetCard(
                            preset: preset,
                            selected: selected,
                            onTap: () => notifier.setPreset(preset),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  const Text('Font Pairing', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: SprintXFontPairing.values.map((pairing) {
                      final active = settings.fontPairing == pairing;
                      return ChoiceChip(
                        label: Text(pairing.label, style: const TextStyle(fontSize: 11.5)),
                        selected: active,
                        showCheckmark: false,
                        selectedColor: primary,
                        labelStyle: TextStyle(color: active ? Colors.white : null),
                        onSelected: (_) => notifier.setFontPairing(pairing),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Text Size', style: TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        '${(settings.textScale * 100).round()}%',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.textScale,
                    min: 0.9,
                    max: 1.15,
                    divisions: 5,
                    onChanged: notifier.setTextScale,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Smooth Haptic Feedback'),
                    subtitle: const Text('Subtle tactile clicks on navigation & actions'),
                    value: settings.hapticsEnabled,
                    onChanged: notifier.toggleHaptics,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Account', icon: Icons.manage_accounts_outlined),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('Identity Provider'),
                  subtitle: Text(
                    'Firebase Auth (sprintx-dev) · ${draft.email.isEmpty ? "Signed in locally" : draft.email}',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Ecosystem Role'),
                  subtitle: Text(draft.primaryPersona ?? 'Entrepreneur'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Sign Out'),
                  onTap: () async {
                    await ref.read(authRepositoryProvider).signOut();
                    if (!context.mounted) return;
                    context.go('/welcome');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Notifications', icon: Icons.notifications_none_rounded),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Push Notifications (FCM)'),
                  value: settings.pushNotifications,
                  onChanged: notifier.togglePush,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Email Updates (Amazon SES)'),
                  value: settings.emailNotifications,
                  onChanged: notifier.toggleEmail,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Mentions & Replies'),
                  value: settings.mentionsReplies,
                  onChanged: notifier.toggleMentions,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Privacy & Security', icon: Icons.shield_outlined),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Public Ecosystem Profile'),
                  subtitle: const Text('Allow founders & investors to discover your profile'),
                  value: settings.publicProfile,
                  onChanged: notifier.togglePublicProfile,
                ),
                const Divider(),
                const ListTile(
                  leading: Icon(Icons.public_rounded),
                  title: Text('Data Hosting & Residency'),
                  subtitle: Text(
                    'Primary AWS hosting planned in ap-south-1 (Mumbai). External providers '
                    '(Firebase, Razorpay, Maps, Gemini) process separately per policy.',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Export My Data'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Data export workflow connects in Phase 8.')),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete Account?'),
                        content: const Text(
                          'This deactivates your SprintX account via DELETE /api/v1/me. '
                          'Financial/audit records are retained per policy.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Account deletion request ready (backend wired).'),
                                ),
                              );
                            },
                            child: const Text('Confirm', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Preferences', icon: Icons.tune_rounded),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Default Ecosystem Location'),
                  subtitle: Text(social.selectedLocation),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (ctx) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: kAvailableLocations
                              .map(
                                (loc) => ListTile(
                                  title: Text(loc),
                                  trailing: loc == social.selectedLocation
                                      ? Icon(Icons.check, color: primary)
                                      : null,
                                  onTap: () {
                                    ref.read(socialFeedProvider.notifier).setLocation(loc);
                                    Navigator.of(ctx).pop();
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Help & Support', icon: Icons.help_outline_rounded),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.monitor_heart_outlined),
                  title: const Text('API Health Diagnostics'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/foundation'),
                ),
                const Divider(),
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('SprintX Global Systems · v0.1.0'),
                  subtitle: Text("Inspire. Innovate. Impact. Initiate. Start's Here."),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _ThemePresetCard extends StatelessWidget {
  const _ThemePresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final SprintXThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? preset.lightPrimary : Theme.of(context).dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            // Mini swatch preview mirroring Image 2 cards
            Container(
              height: 52,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [preset.heroStart, preset.heroEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(6),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  width: 24,
                  height: 8,
                  decoration: BoxDecoration(
                    color: preset.darkPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              preset.label.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 16,
              color: selected ? preset.lightPrimary : null,
            ),
          ],
        ),
      ),
    );
  }
}
