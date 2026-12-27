import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/sprintx_logo.dart';
import '../../auth/application/auth_providers.dart';
import '../../comm/application/comm_providers.dart';
import '../../comm/presentation/notifications_screen.dart';
import '../../mentors/presentation/mentors_screen.dart';
import 'community_placeholder_screen.dart';
import 'events_screen.dart';
import 'hubs_screen.dart';
import 'investors_screen.dart';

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
  int? _activeFourIIndex;

  void _copyReferralLink(String username) {
    final handle = username.trim().isEmpty ? 'sprintx_member' : username.trim();
    final link = 'https://sprintx.app/invite?ref=$handle';
    Clipboard.setData(ClipboardData(text: link));
    if (ref.read(appSettingsProvider).hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Referral link copied: $link')),
    );
  }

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
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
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
                        Tooltip(
                          message: 'My Profile',
                          child: InkWell(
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
            // Categories heading matching Trending in SprintX style
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Categories',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 12),
            // 4 Quick-Category pastel tiles matching Image 1
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      label: 'Mentors',
                      icon: Icons.workspace_premium_rounded,
                      bgColor: isDark ? const Color(0xFF1E1B4B) : const Color(0xFFEEF0FF),
                      iconColor: const Color(0xFF6D28D9),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const MentorsScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      label: 'Investors',
                      icon: Icons.monetization_on_rounded,
                      bgColor: isDark ? const Color(0xFF3B2409) : const Color(0xFFFFF4E6),
                      iconColor: const Color(0xFFF59E0B),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const InvestorsScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      label: 'Hubs',
                      icon: Icons.apartment_rounded,
                      bgColor: isDark ? const Color(0xFF172554) : const Color(0xFFEEF2FF),
                      iconColor: const Color(0xFF4338CA),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const HubsScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      label: 'Events',
                      icon: Icons.calendar_month_rounded,
                      bgColor: isDark ? const Color(0xFF3B122B) : const Color(0xFFFDF2F8),
                      iconColor: const Color(0xFFDB2777),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const EventsScreen()),
                      ),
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
            const SizedBox(height: 22),
            // 4i Path section moved directly below Trending in SprintX (with 3D gemstone icons + Refer link button)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '4i Path in SprintX',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Inspire · Innovate · Initiate · Impact',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: primary.withValues(alpha: 0.12),
                      foregroundColor: primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _copyReferralLink(draft.username),
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: const Text(
                      'Refer',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _homeFourIStages.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.96,
                ),
                itemBuilder: (context, i) {
                  final stage = _homeFourIStages[i];
                  final selected = _activeFourIIndex == i;
                  return AnimatedScale(
                    scale: selected ? 1.03 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _activeFourIIndex = i);
                        _showFourIStageSheet(context, stage, primary, draft.username);
                      },
                      child: GlassContainer(
                        borderRadius: 20,
                        blurSigma: 12,
                        padding: const EdgeInsets.all(14),
                        tintColor: isDark
                            ? stage.glowColor.withValues(alpha: selected ? 0.22 : 0.12)
                            : stage.lightBg.withValues(alpha: 0.85),
                        borderColor: selected
                            ? stage.accentColor
                            : stage.accentColor.withValues(alpha: 0.28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        stage.glowColor.withValues(alpha: 0.42),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                Image.asset(
                                  stage.assetPath,
                                  width: 54,
                                  height: 54,
                                  fit: BoxFit.contain,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${stage.step} · ${stage.title}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: stage.accentColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              stage.subtitle,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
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
                      onTap: () => _showJobGlassDialog(context, job, primary),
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
            const SizedBox(height: 28),
            // Minimal borderless brand signature ("sprintxapp" in Caveat bold)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Center(
                child: Column(
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        colors: isDark
                            ? const [
                                Color(0xFFC084FC),
                                Color(0xFF60A5FA),
                                Color(0xFFF472B6),
                              ]
                            : [
                                preset.heroStart,
                                primary,
                                SprintXGlassColors.magenta,
                              ],
                      ).createShader(bounds),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'sprintxapp',
                          style: TextStyle(
                            fontFamily: 'Caveat',
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Inspire · Innovate · Initiate · Impact',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            letterSpacing: 0.9,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            // Independent brand emblem skyline footer artwork (separate from sprintxapp card)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Image.asset(
                isDark
                    ? 'assets/images/sprintx_skyline_dark.png'
                    : 'assets/images/sprintx_skyline_v2.png',
                width: double.infinity,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showJobGlassDialog(BuildContext context, EcosystemJob job, Color primary) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Job Details',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Material(
                color: Colors.transparent,
                child: GlassContainer(
                  borderRadius: 26,
                  blurSigma: 14,
                  tintColor: isDark
                      ? const Color(0xFF10101E).withValues(alpha: 0.82)
                      : Colors.white.withValues(alpha: 0.88),
                  borderColor: isDark
                      ? Colors.white.withValues(alpha: 0.22)
                      : Colors.black.withValues(alpha: 0.10),
                  padding: const EdgeInsets.all(22),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(Icons.work_outline_rounded, color: primary, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    job.title,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Posted by ${job.company}',
                                          style: TextStyle(
                                            color: primary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 15,
                                        color: Color(0xFF10B981),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _JobDetailPill(
                              icon: Icons.location_on_outlined,
                              label: job.location,
                              color: primary,
                            ),
                            _JobDetailPill(
                              icon: Icons.schedule_rounded,
                              label: job.jobType,
                              color: const Color(0xFF059669),
                            ),
                            _JobDetailPill(
                              icon: Icons.workspace_premium_outlined,
                              label: job.experience,
                              color: const Color(0xFFD97706),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Role Overview',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          job.description,
                          style: const TextStyle(fontSize: 13.5, height: 1.5),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'What You Will Work On',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '• Collaborate directly with ${job.company} founding engineers & product leads.\n'
                          '• Ship production milestones in weekly SprintX product cycles.\n'
                          '• Competitive compensation + early-stage equity growth opportunity.',
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(height: 1.55),
                        ),
                        const SizedBox(height: 20),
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
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, anim, _, child) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }
}

class _JobDetailPill extends StatelessWidget {
  const _JobDetailPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ],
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

class _QuickTile extends StatefulWidget {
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
  State<_QuickTile> createState() => _QuickTileState();
}

class _QuickTileState extends State<_QuickTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 8),
          child: child,
        ),
      ),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1.0,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              color: widget.bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: widget.iconColor.withValues(alpha: _pressed ? 0.35 : 0.10),
              ),
            ),
            child: Column(
              children: [
                AnimatedScale(
                  scale: _pressed ? 1.12 : 1.0,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  child: Icon(widget.icon, color: widget.iconColor, size: 28),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeFourIStage {
  const _HomeFourIStage({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.values,
    required this.tagline,
    required this.glowColor,
    required this.accentColor,
    required this.lightBg,
  });

  final String step;
  final String title;
  final String subtitle;
  final String assetPath;
  final List<String> values;
  final String tagline;
  final Color glowColor;
  final Color accentColor;
  final Color lightBg;
}

const List<_HomeFourIStage> _homeFourIStages = [
  _HomeFourIStage(
    step: '01',
    title: 'Inspire',
    subtitle: 'Imagination · Vision · Wisdom',
    assetPath: 'assets/images/gem_amethyst.png',
    values: ['Imagination', 'Vision', 'Wisdom', 'Possibility'],
    tagline: 'A great idea begins with inspiration.',
    glowColor: Color(0xFFEC4899),
    accentColor: Color(0xFF9333EA),
    lightBg: Color(0xFFF5F3FF),
  ),
  _HomeFourIStage(
    step: '02',
    title: 'Innovate',
    subtitle: 'Creativity · Experimentation',
    assetPath: 'assets/images/gem_amber.png',
    values: ['Creativity', 'Original thinking', 'Experimentation', 'Transformation'],
    tagline: 'Ideas become possibilities through innovation.',
    glowColor: Color(0xFFF97316),
    accentColor: Color(0xFFEA580C),
    lightBg: Color(0xFFFFF7ED),
  ),
  _HomeFourIStage(
    step: '03',
    title: 'Initiate',
    subtitle: 'Courage · Discipline · Action',
    assetPath: 'assets/images/gem_quartz.png',
    values: ['Courage', 'Discipline', 'Grounding', 'Determination'],
    tagline: 'Every great vision needs someone willing to take the first step.',
    glowColor: Color(0xFFF59E0B),
    accentColor: Color(0xFF475569),
    lightBg: Color(0xFFF1F5F9),
  ),
  _HomeFourIStage(
    step: '04',
    title: 'Impact',
    subtitle: 'Prosperity · Growth · Value',
    assetPath: 'assets/images/gem_emerald.png',
    values: ['Prosperity', 'Growth', 'Relationships', 'Lasting value'],
    tagline: 'Real success is measured by the impact we create.',
    glowColor: Color(0xFF10B981),
    accentColor: Color(0xFF059669),
    lightBg: Color(0xFFECFDF5),
  ),
];

void _showFourIStageSheet(
  BuildContext context,
  _HomeFourIStage stage,
  Color primary,
  String username,
) {
  final handle = username.trim().isEmpty ? 'sprintx_member' : username.trim();
  final inviteLink = 'https://sprintx.app/invite?ref=$handle';
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(stage.assetPath, width: 46, height: 46, fit: BoxFit.contain),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stage.step} · ${stage.title.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: stage.accentColor,
                        ),
                      ),
                      Text(
                        stage.tagline,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: stage.values
                  .map(
                    (v) => Chip(
                      label: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: inviteLink));
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Referral link copied: $inviteLink')),
                      );
                    },
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: const Text('Refer via Link'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: primary),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
