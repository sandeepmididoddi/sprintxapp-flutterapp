import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/sprintx_logo.dart';
import '../../auth/application/auth_providers.dart';
import '../../comm/application/comm_providers.dart';
import '../../comm/presentation/notifications_screen.dart';
import 'community_placeholder_screen.dart';

class _TrendingStartup {
  const _TrendingStartup({
    required this.id,
    required this.name,
    required this.tagline,
    required this.icon,
    required this.tileColor,
  });

  final String id;
  final String name;
  final String tagline;
  final IconData icon;
  final Color tileColor;
}

const List<_TrendingStartup> _trendingStartups = [
  _TrendingStartup(
    id: 'st-greencharge',
    name: 'GreenCharge',
    tagline: 'EV Battery Swapping · Seed',
    icon: Icons.ev_station_rounded,
    tileColor: Color(0xFFE0F2FE),
  ),
  _TrendingStartup(
    id: 'st-quantum',
    name: 'Quantum.ai',
    tagline: 'AI Robotics & Compute · Pre-Seed',
    icon: Icons.memory_rounded,
    tileColor: Color(0xFFEDE9FE),
  ),
  _TrendingStartup(
    id: 'st-urobotics',
    name: 'Urobotics',
    tagline: 'Industrial Automation · MVP',
    icon: Icons.precision_manufacturing_rounded,
    tileColor: Color(0xFFDCFCE7),
  ),
];

/// Redesigned Home Screen matching the user's Image 1 reference exactly.
/// (`Trending Articles` & `Connections` have moved completely into `ExploreScreen`.)
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({
    super.key,
    this.onOpenExplore,
    this.onOpenProfile,
  });

  final void Function({int exploreTab, String? filter})? onOpenExplore;
  final VoidCallback? onOpenProfile;

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  final Set<String> _followedIds = {};
  final PageController _carouselController = PageController();
  int _carouselIndex = 0;

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _openEcosystemSheet(int tabIndex) {
    ref.read(ecosystemProvider.notifier).selectTab(tabIndex);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CommunityPlaceholderScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final preset = settings.preset;
    final draft = ref.watch(onboardingDraftProvider);
    final firstName = draft.firstName.isEmpty ? 'Sandeep' : draft.firstName;
    final unread = ref.watch(commProvider).unreadCountFor(null);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Deep indigo/violet gradient top header matching Image 1
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [preset.heroStart, preset.heroEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Bold geometric SprintX "X" mark
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text(
                              'X',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'SprintX',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Notifications',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          ),
                          icon: Badge(
                            isLabelVisible: unread > 0,
                            backgroundColor: const Color(0xFFEC4899),
                            label: Text('$unread', style: const TextStyle(fontSize: 9)),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: widget.onOpenProfile,
                          customBorder: const CircleBorder(),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            child: Text(
                              firstName.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '${_greeting()}, $firstName 👋',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Build · Fund · Grow · Together',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),
                    // 3-slide themed hero carousel:
                    //   Slide 1: SprintX logo (NO 4i on logo) + 4i orbit badges
                    //   Slide 2: Real 4i logo PNG asset + 4i Path in SprintX
                    //   Slide 3: India's Startup Ecosystem, Connected rocket banner
                    SizedBox(
                      height: 158,
                      child: PageView(
                        controller: _carouselController,
                        onPageChanged: (idx) => setState(() => _carouselIndex = idx),
                        children: [
                          // Slide 1 — SprintX Brand (NO 4i on logo)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.24),
                                  Colors.white.withValues(alpha: 0.14),
                                ],
                                begin: Alignment.bottomLeft,
                                end: Alignment.topRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _OrbitPill(icon: Icons.lightbulb_outline_rounded, label: 'Inspire'),
                                _OrbitPill(icon: Icons.rocket_launch_outlined, label: 'Innovate'),
                                Container(
                                  width: 102,
                                  height: 102,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: const SprintXLogo(size: 94),
                                ),
                                _OrbitPill(icon: Icons.monetization_on_outlined, label: 'Initiate'),
                                _OrbitPill(icon: Icons.trending_up_rounded, label: 'Impact'),
                              ],
                            ),
                          ),
                          // Slide 2 — Real 4i Logo PNG asset
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  preset.heroEnd.withValues(alpha: 0.85),
                                  Colors.black.withValues(alpha: 0.28),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
                            ),
                            child: Row(
                              children: [
                                ClipOval(
                                  child: Container(
                                    width: 96,
                                    height: 96,
                                    color: Colors.white,
                                    padding: const EdgeInsets.all(4),
                                    child: Image.asset(
                                      'assets/images/logo_4i.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                const Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '4i Path in SprintX',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Inspire · Innovate · Initiate · Impact',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Slide 3 — India's Startup Ecosystem, Connected
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.26),
                                  Colors.white.withValues(alpha: 0.12),
                                ],
                                begin: Alignment.bottomLeft,
                                end: Alignment.topRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    "India's Startup\nEcosystem, Connected",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withValues(alpha: 0.14),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.rocket_launch_rounded,
                                      size: 46,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (dot) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 6,
                          width: _carouselIndex == dot ? 20 : 6,
                          decoration: BoxDecoration(
                            color: _carouselIndex == dot ? Colors.white : Colors.white38,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // 4 Quick-Category pastel tiles matching Image 1
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      label: 'Startups',
                      icon: Icons.rocket_launch_rounded,
                      bgColor: isDark ? const Color(0xFF1E1B4B) : const Color(0xFFEEF0FF),
                      iconColor: const Color(0xFF6D28D9),
                      onTap: () => widget.onOpenExplore?.call(exploreTab: 0, filter: 'AIStartups'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      label: 'Investors',
                      icon: Icons.monetization_on_rounded,
                      bgColor: isDark ? const Color(0xFF3B2409) : const Color(0xFFFFF4E6),
                      iconColor: const Color(0xFFF59E0B),
                      onTap: () => widget.onOpenExplore?.call(exploreTab: 0, filter: 'Investments'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      label: 'Hubs',
                      icon: Icons.apartment_rounded,
                      bgColor: isDark ? const Color(0xFF172554) : const Color(0xFFEEF2FF),
                      iconColor: const Color(0xFF4338CA),
                      onTap: () => _openEcosystemSheet(0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      label: 'Events',
                      icon: Icons.calendar_month_rounded,
                      bgColor: isDark ? const Color(0xFF3B122B) : const Color(0xFFFDF2F8),
                      iconColor: const Color(0xFFDB2777),
                      onTap: () => _openEcosystemSheet(1),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            // Trending in SprintX section header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Trending in SprintX',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () => widget.onOpenExplore?.call(exploreTab: 0, filter: 'All'),
                    child: Text(
                      'View all →',
                      style: TextStyle(color: primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Startup cards (GreenCharge first, matching Image 1!)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: _trendingStartups.map((st) {
                  final followed = _followedIds.contains(st.id);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: isDark ? primary.withValues(alpha: 0.16) : st.tileColor,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(st.icon, size: 28, color: primary),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        st.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 17,
                                      color: Color(0xFF10B981),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  st.tagline,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: followed
                                  ? Theme.of(context).colorScheme.surfaceContainerHighest
                                  : primary,
                              foregroundColor: followed
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Colors.white,
                              minimumSize: const Size(82, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              if (settings.hapticsEnabled) {
                                HapticFeedback.selectionClick();
                              }
                              setState(() {
                                if (followed) {
                                  _followedIds.remove(st.id);
                                } else {
                                  _followedIds.add(st.id);
                                }
                              });
                            },
                            child: Text(
                              followed ? 'Following' : 'Follow',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),
            // Jobs moved to Home screen bottom with themed cards & full startup job details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Startup Jobs',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: ref.watch(ecosystemProvider).jobs.map((job) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        builder: (ctx) => Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.title,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${job.company} · ${job.location}',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                children: [
                                  Chip(label: Text(job.jobType)),
                                  Chip(label: Text(job.experience)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(job.description, style: const TextStyle(height: 1.45)),
                              const SizedBox(height: 18),
                              ElevatedButton(
                                onPressed: job.applied
                                    ? null
                                    : () {
                                        ref.read(ecosystemProvider.notifier).applyJob(job.id);
                                        Navigator.of(ctx).pop();
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Applied to ${job.title} @ ${job.company}!'),
                                          ),
                                        );
                                      },
                                child: Text(job.applied ? 'Applied' : 'Apply Now'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.work_outline_rounded, color: primary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        job.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        '${job.company} · ${job.location}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: job.applied
                                        ? Theme.of(context).colorScheme.surfaceContainerHighest
                                        : primary,
                                    foregroundColor: job.applied
                                        ? Theme.of(context).colorScheme.onSurface
                                        : Colors.white,
                                    minimumSize: const Size(74, 34),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: job.applied
                                      ? null
                                      : () => ref.read(ecosystemProvider.notifier).applyJob(job.id),
                                  child: Text(
                                    job.applied ? 'Applied' : 'Apply',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    job.jobType,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: primary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    job.experience,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitPill extends StatelessWidget {
  const _OrbitPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 17),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
