import 'package:curved_navigation_bar_pro/curved_navigation_bar_pro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../comm/presentation/notifications_screen.dart';
import '../../events/presentation/my_tickets_screen.dart';
import '../../mentors/presentation/integrations_screen.dart';
import '../../mentors/presentation/mentors_screen.dart';
import '../../mentors/presentation/my_schedule_screen.dart';
import '../../payments/domain/payment_methods_models.dart';
import '../../payments/presentation/payment_methods_screen.dart';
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

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bodyContent = RepaintBoundary(
      child: MeshGradientBackdrop(
        child: IndexedStack(index: _tabIndex, children: pages),
      ),
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      extendBody: true,
      drawerScrimColor: Colors.black.withValues(alpha: isDark ? 0.36 : 0.14),
      endDrawer: _SprintXMenuDrawer(
        onOpenProfile: _openProfileFullScreen,
      ),
      body: bodyContent,
      bottomNavigationBar: CurvedNavigationBarPro(
        currentIndex: _tabIndex,
        onTap: (index) {
          if (index == 4) {
            _openMenuDrawer();
            return;
          }
          _selectTab(index);
        },
        useSafeArea: true,
        backgroundColor: isDark ? const Color(0xFF0D0B18) : Colors.white,
        activeColor: primary,
        activeIconColor: Colors.white,
        fabColor: primary,
        inactiveColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
        barHeight: 74,
        fabRadius: 24,
        fabGap: 7,
        fabSink: 12,
        notchShoulderRadius: 18,
        cornerRadius: 22,
        contentPadding: 10,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.42 : 0.12),
        animationDuration: const Duration(milliseconds: 260),
        animationCurve: Curves.easeOutCubic,
        showLabel: true,
        inactiveIconSize: 22,
        activeIconSize: 24,
        activeTextStyle: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: primary,
        ),
        inactiveTextStyle: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
        ),
        items: const [
          CurvedNavigationItemPro(
            inactiveWidget: Tooltip(message: 'Home', child: Icon(Icons.home_outlined)),
            activeWidget: Tooltip(message: 'Home', child: Icon(Icons.home_rounded)),
            label: 'Home',
          ),
          CurvedNavigationItemPro(
            inactiveWidget: Tooltip(message: 'Explore', child: Icon(Icons.search_rounded)),
            activeWidget: Tooltip(message: 'Explore', child: Icon(Icons.search_rounded)),
            label: 'Explore',
          ),
          CurvedNavigationItemPro(
            inactiveWidget: Tooltip(message: 'Create', child: Icon(Icons.add_rounded)),
            activeWidget: Tooltip(message: 'Create', child: Icon(Icons.add_rounded)),
            label: 'Create',
          ),
          CurvedNavigationItemPro(
            inactiveWidget: Tooltip(message: 'NC', child: Icon(Icons.forum_outlined)),
            activeWidget: Tooltip(message: 'NC', child: Icon(Icons.forum_rounded)),
            label: 'NC',
          ),
          CurvedNavigationItemPro(
            inactiveWidget: Tooltip(message: 'Menu', child: Icon(Icons.menu_rounded)),
            activeWidget: Tooltip(message: 'Menu', child: Icon(Icons.menu_rounded)),
            label: 'Menu',
          ),
        ],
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

    return RepaintBoundary(
      child: Drawer(
        width: 296,
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(0, 10, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: isDark
                  ? const Color(0xFF121122).withValues(alpha: 0.94)
                  : Colors.white.withValues(alpha: 0.95),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.98),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.10),
                  blurRadius: 20,
                  offset: const Offset(-4, 6),
                ),
              ],
            ),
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
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : const Color(0xFF0F172A).withValues(alpha: 0.05),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.18)
                                : const Color(0xFF0F172A).withValues(alpha: 0.08),
                          ),
                        ),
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
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    children: [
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
                  icon: Icons.confirmation_number_outlined,
                  label: 'My Tickets & Passes',
                  accent: const Color(0xFF10B981),
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MyTicketsScreen()),
                    );
                  },
                ),
                _DrawerGlassTile(
                  icon: Icons.credit_card_rounded,
                  label: 'Payment Methods & Billing',
                  accent: const Color(0xFF0EA5E9),
                  titleColor: titleColor,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PaymentMethodsScreen(
                          intent: PaymentIntent(
                            purpose: PaymentPurpose.manage,
                            title: 'Payment Methods & Billing',
                            subtitle: 'RBI CoFT tokenized cards, UPI & country',
                          ),
                        ),
                      ),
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
                    ],
                  ),
                ),
                Divider(height: 1, color: dividerColor),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  child: Text(
                    'SprintX Global Systems · v0.1.0',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: subColor),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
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
