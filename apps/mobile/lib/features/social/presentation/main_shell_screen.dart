import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'community_placeholder_screen.dart';
import 'explore_screen.dart';
import 'home_feed_screen.dart';
import 'profile_screen.dart';
import 'publish_screen.dart';

/// Dark navy 5-tab navigation shell extracted directly from SprintX Figma mockups.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _tabIndex = 0;

  static const List<Widget> _pages = [
    HomeFeedScreen(),
    ExploreScreen(),
    PublishScreen(),
    CommunityPlaceholderScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: _pages),
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: AppColors.darkNav,
            indicatorColor: AppColors.primaryBlue,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 11,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: Colors.white,
              ),
            ),
            iconTheme: WidgetStateProperty.all(
              const IconThemeData(color: Colors.white),
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          height: 68,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explore'),
            NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: 'Publish'),
            NavigationDestination(
              icon: Badge(label: Text('3'), child: Icon(Icons.forum_outlined)),
              selectedIcon: Badge(label: Text('3'), child: Icon(Icons.forum)),
              label: 'Community',
            ),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
