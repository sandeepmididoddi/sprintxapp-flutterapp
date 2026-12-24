import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../application/social_providers.dart';
import 'explore_screen.dart';
import 'home_feed_screen.dart';
import 'nc_screen.dart';
import 'profile_screen.dart';
import 'publish_screen.dart';

/// Glass floating 5-tab navigation shell (`Home`, `Explore`, `Create`, `NC`, `Profile`).
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _tabIndex = 0;

  void _selectTab(int idx) {
    if (_tabIndex == idx) return;
    if (ref.read(appSettingsProvider).hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _tabIndex = idx);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pages = [
      HomeFeedScreen(
        onOpenExplore: _openExplore,
        onOpenProfile: () => _selectTab(4),
      ),
      const ExploreScreen(),
      const PublishScreen(),
      const NcScreen(),
      const ProfileScreen(),
    ];

    final bodyContent = IndexedStack(index: _tabIndex, children: pages);

    return Scaffold(
      extendBody: true,
      body: isDark ? MeshGradientBackdrop(child: bodyContent) : bodyContent,
      bottomNavigationBar: SafeArea(
        top: false,
        child: GlassContainer(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          borderRadius: 28,
          blurSigma: 16,
          tintColor: isDark
              ? const Color(0xFF0E0E18).withValues(alpha: 0.78)
              : Colors.white.withValues(alpha: 0.84),
          borderColor: isDark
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
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: 'Profile',
                  selected: _tabIndex == 4,
                  activeColor: primary,
                  onTap: () => _selectTab(4),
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
