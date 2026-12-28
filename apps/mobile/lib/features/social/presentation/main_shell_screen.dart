import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../comm/presentation/notifications_screen.dart';
import '../../mentors/presentation/integrations_screen.dart';
import '../../mentors/presentation/mentors_screen.dart';
import '../../mentors/presentation/my_schedule_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/social_providers.dart';
import 'explore_screen.dart';
import 'home_feed_screen.dart';
import 'nc_screen.dart';
import 'profile_screen.dart';
import 'publish_screen.dart';

/// Glass floating 5-tab navigation shell (`Home`, `Explore`, `Create`, `NC`, `Menu`).
/// `Profile` is mapped strictly to the top-right user avatar on Home.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tabIndex = 0;

  void _selectTab(int idx) {
    if (_tabIndex == idx) return;
    if (ref.read(appSettingsProvider).hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _tabIndex = idx);
  }

  void _openMenuDrawer() {
    if (ref.read(appSettingsProvider).hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    _scaffoldKey.currentState?.openEndDrawer();
  }

  void _openProfileFullScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProfileScreen(),
      ),
    );
  }

  void _openExplore({int exploreTab = 0, String? filter}) {
    final notifier = ref.read(socialFeedProvider.notifier);
    notifier.setHomeTab(exploreTab);
    if (filter != null) notifier.setFilter(filter);
    _selectTab(1);
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final pages = [
      HomeFeedScreen(
        onOpenExplore: _openExplore,
        onOpenProfile: _openProfileFullScreen,
      ),
      const ExploreScreen(),
      const PublishScreen(),
      const NcScreen(),
    ];

    final bodyContent = IndexedStack(index: _tabIndex, children: pages);

    return Scaffold(
      key: _scaffoldKey,
      extendBody: true,
      drawerScrimColor: Colors.black.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? 0.36 : 0.16,
      ),
      endDrawer: _SprintXMenuDrawer(
        onOpenProfile: _openProfileFullScreen,
      ),
      body: MeshGradientBackdrop(child: bodyContent),
      bottomNavigationBar: SafeArea(
        top: false,
        child: GlassContainer(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          borderRadius: 28,
          blurSigma: 16,
          tintColor: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF0E0E18).withValues(alpha: 0.78)
              : Colors.white.withValues(alpha: 0.84),
          borderColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.black.withValues(alpha: 0.08),
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                _BottomNavTab(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                  selected: _tabIndex == 0,
                  activeColor: primary,
                  onTap: () => _selectTab(0),
                ),
                _BottomNavTab(
                  icon: Icons.search_rounded,
                  activeIcon: Icons.search_rounded,
                  label: 'Explore',
                  selected: _tabIndex == 1,
                  activeColor: primary,
                  onTap: () => _selectTab(1),
                ),
                Expanded(
                  child: Tooltip(
                    message: 'Create',
                    child: InkWell(
                      onTap: () => _selectTab(2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary,
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.30),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Create',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: _tabIndex == 2 ? FontWeight.w700 : FontWeight.w500,
                              color: _tabIndex == 2 ? primary : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _BottomNavTab(
                  icon: Icons.forum_outlined,
                  activeIcon: Icons.forum_rounded,
                  label: 'NC',
                  selected: _tabIndex == 3,
                  activeColor: primary,
                  onTap: () => _selectTab(3),
                ),
                _BottomNavTab(
                  icon: Icons.menu_rounded,
                  activeIcon: Icons.menu_rounded,
                  label: 'Menu',
                  selected: false,
                  activeColor: primary,
                  onTap: _openMenuDrawer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavTab extends StatelessWidget {
  const _BottomNavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
    return Expanded(
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, color: selected ? activeColor : muted, size: 22),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeColor : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Right-to-left sliding Liquid Glass Menu drawer opened from the 3-lines `Menu` tab.
/// Ready to hold additional menu items as requested next.
class _SprintXMenuDrawer extends StatelessWidget {
  const _SprintXMenuDrawer({required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark
        ? Colors.white.withValues(alpha: 0.68)
        : const Color(0xFF334155);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.08);

    return Drawer(
      width: 296,
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: SafeArea(
        child: GlassContainer(
          margin: const EdgeInsets.fromLTRB(0, 10, 10, 10),
          borderRadius: 28,
          blurSigma: 26,
          boxShadow: const [],
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.46)
              : Colors.white.withValues(alpha: 0.50),
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.36)
              : Colors.white.withValues(alpha: 0.90),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: isDark ? 0.24 : 0.14),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: primary.withValues(alpha: isDark ? 0.44 : 0.30),
                            width: 0.9,
                          ),
                        ),
                        child: Icon(Icons.menu_open_rounded, color: primary, size: 19),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Menu',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: titleColor,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const Spacer(),
                      GlassContainer(
                        borderRadius: 20,
                        blurSigma: 16,
                        boxShadow: const [],
                        tintColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.35),
                        borderColor: isDark
                            ? Colors.white.withValues(alpha: 0.26)
                            : Colors.white.withValues(alpha: 0.80),
                        child: IconButton(
                          tooltip: 'Close menu',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close_rounded, color: titleColor, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: dividerColor),
                const SizedBox(height: 6),
                _DrawerGlassTile(
                  icon: Icons.person_outline_rounded,
                  label: 'My Profile',
                  accent: primary,
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    onOpenProfile();
                  },
                ),
                _DrawerGlassTile(
                  icon: Icons.workspace_premium_rounded,
                  label: 'Verified Mentors',
                  accent: primary,
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MentorsScreen()),
                    );
                  },
                ),
                _DrawerGlassTile(
                  icon: Icons.calendar_month_rounded,
                  label: 'My Schedule',
                  accent: primary,
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MyScheduleScreen()),
                    );
                  },
                ),
                _DrawerGlassTile(
                  icon: Icons.extension_outlined,
                  label: 'Connected Apps',
                  accent: primary,
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const IntegrationsScreen()),
                    );
                  },
                ),
                _DrawerGlassTile(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  accent: primary,
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
                    );
                  },
                ),
                _DrawerGlassTile(
                  icon: Icons.tune_rounded,
                  label: 'Settings & Themes',
                  accent: primary,
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
                const Spacer(),
                Divider(height: 1, color: dividerColor),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  child: Text(
                    'SprintX Menu · More options coming soon',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: subColor),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerGlassTile extends StatelessWidget {
  const _DrawerGlassTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.titleColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final Color titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      dense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.40 : 0.26),
            width: 0.9,
          ),
        ),
        child: Icon(icon, color: accent, size: 19),
      ),
      title: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w600, color: titleColor),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: titleColor.withValues(alpha: 0.48),
      ),
      onTap: onTap,
    );
  }
}
