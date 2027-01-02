import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_module_header.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../events/domain/events_models.dart';
import '../../events/presentation/event_detail_screen.dart';
import 'community_placeholder_screen.dart';
import 'four_i_path_screen.dart';

/// Modern **Explore Discovery Hub** (swapped cleanly with Home!):
/// - Shared `GlassModuleHeader` (floating filter pills + detached circular search)
/// - Featured Event Editorial Banner
/// - Trending Startups 2-up Glass Cards (`GreenCharge`, `Quantum.ai`, `Urobotics`)
/// - 4i Innovation Path (`Inspire · Innovate · Initiate · Impact`)
/// - Startup Jobs with 1-tap `Apply` → NC Jobs
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _query = '';
  String _filter = 'All';
  final Set<String> _followedStartups = {};

  static const List<GlassFilterOption> _filters = [
    GlassFilterOption(value: 'All', icon: Icons.grid_view_rounded),
    GlassFilterOption(value: 'Startups', icon: Icons.rocket_launch_rounded),
    GlassFilterOption(value: 'Jobs', icon: Icons.work_outline_rounded),
    GlassFilterOption(value: '4i Path', icon: Icons.auto_awesome_rounded),
    GlassFilterOption(value: 'Events', icon: Icons.confirmation_number_outlined),
  ];

  static const _startups = [
    (
      id: 'st-greencharge',
      name: 'GreenCharge',
      tag: 'Seed',
      sub: 'EV battery swap · Hyd',
      icon: Icons.ev_station_rounded,
      color: Color(0xFF0284C7),
    ),
    (
      id: 'st-quantum',
      name: 'Quantum.ai',
      tag: 'MVP',
      sub: 'Robotics compute · Blr',
      icon: Icons.memory_rounded,
      color: Color(0xFF7C3AED),
    ),
    (
      id: 'st-urobotics',
      name: 'Urobotics',
      tag: 'Pre-Seed',
      sub: 'Industrial auto · Hyd',
      icon: Icons.precision_manufacturing_rounded,
      color: Color(0xFF059669),
    ),
  ];

  static const _pillars = [
    (name: 'Inspire', sub: 'Vision', asset: 'assets/images/gem_amethyst.png', color: Color(0xFF7C3AED)),
    (name: 'Innovate', sub: 'Build', asset: 'assets/images/gem_sapphire.png', color: Color(0xFF0284C7)),
    (name: 'Initiate', sub: 'Launch', asset: 'assets/images/gem_rose.png', color: Color(0xFFDB2777)),
    (name: 'Impact', sub: 'Scale', asset: 'assets/images/gem_emerald.png', color: Color(0xFF059669)),
  ];

  bool _showSection(String key) => _filter == 'All' || _filter == key;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final primary = Theme.of(context).colorScheme.primary;
    final q = _query.trim().toLowerCase();

    final featuredEvent = ref.watch(eventsProvider).events.firstOrNull;
    final ecoJobs = ref.watch(ecosystemProvider).jobs;
    final matchedStartups = _startups
        .where((s) => q.isEmpty || s.name.toLowerCase().contains(q) || s.sub.toLowerCase().contains(q))
        .toList();
    final matchedJobs = ecoJobs
        .where((j) =>
            q.isEmpty || j.title.toLowerCase().contains(q) || j.company.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GlassModuleHeader(
              title: 'Explore',
              subtitle: 'Startups · Jobs · 4i Path · Events',
              filters: _filters,
              selectedFilter: _filter,
              onFilterChanged: (v) => setState(() => _filter = v),
              searchHint: 'Search startups, jobs, 4i path, events...',
              onQueryChanged: (v) => setState(() => _query = v),
              showBackButton: false,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                children: [
                  if (_showSection('Events') && featuredEvent != null) ...[
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(26),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EventDetailScreen(eventId: featuredEvent.id),
                          ),
                        ),
                        child: SizedBox(
                          height: 158,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(26),
                                child: Image.asset(
                                  featuredEvent.bannerAsset,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Color(0xFF4C1D95), Color(0xFFDB2777)],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(26),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.16),
                                        Colors.black.withValues(alpha: 0.78),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.24),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            'FEATURED · ${featuredEvent.dayLabel} ${featuredEvent.monthLabel}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.35),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            '+${featuredEvent.attendeeCount} Going',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                featuredEvent.title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w800,
                                                  height: 1.2,
                                                ),
                                              ),
                                              Text(
                                                '${featuredEvent.city} · ${featuredEvent.formattedPrice} One-Time',
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: const Text(
                                            'Book →',
                                            style: TextStyle(
                                              color: Color(0xFF3B0764),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (_showSection('Startups') && matchedStartups.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Trending Startups',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800, color: titleColor),
                        ),
                        Text(
                          '${matchedStartups.length} active',
                          style: TextStyle(fontSize: 11.5, color: subColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 152,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: matchedStartups.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, i) {
                          final s = matchedStartups[i];
                          final following = _followedStartups.contains(s.id);
                          return SizedBox(
                            width: 158,
                            child: GlassContainer(
                              borderRadius: 22,
                              blurSigma: 20,
                              boxShadow: const [],
                              padding: const EdgeInsets.all(13),
                              tintColor: isDark
                                  ? const Color(0xFF0B0B16).withValues(alpha: 0.56)
                                  : Colors.white.withValues(alpha: 0.72),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: s.color.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(11),
                                        ),
                                        child: Icon(s.icon, color: s.color, size: 18),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: s.color.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          s.tag,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: s.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    s.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                    ),
                                  ),
                                  Text(
                                    s.sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 10.5, color: subColor),
                                  ),
                                  const Spacer(),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 30,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(60, 30),
                                        padding: EdgeInsets.zero,
                                        backgroundColor: following
                                            ? const Color(0xFF10B981)
                                            : primary.withValues(alpha: 0.16),
                                        foregroundColor: following ? Colors.white : primary,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          if (!following) {
                                            _followedStartups.add(s.id);
                                          } else {
                                            _followedStartups.remove(s.id);
                                          }
                                        });
                                        showSprintXSnack(
                                          context,
                                          following
                                              ? 'Unfollowed ${s.name}'
                                              : 'Following ${s.name}!',
                                        );
                                      },
                                      child: Text(
                                        following ? 'Following ✓' : '+ Follow',
                                        style: const TextStyle(
                                            fontSize: 11, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (_showSection('4i Path')) ...[
                    Row(
                      children: [
                        Text(
                          '4i Innovation Path',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800, color: titleColor),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(
                              const ClipboardData(text: 'https://sprintx.app/invite'),
                            );
                            showSprintXSnack(context, 'Referral link copied!');
                          },
                          child: Text(
                            'Refer ↗',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700, color: primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 20,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          for (var i = 0; i < _pillars.length; i++) ...[
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                      builder: (_) => const FourIPathScreen()),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: _pillars[i].color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _pillars[i].color.withValues(alpha: 0.34),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Image.asset(
                                        _pillars[i].asset,
                                        width: 28,
                                        height: 28,
                                        errorBuilder: (_, _, _) => Icon(
                                          Icons.diamond_rounded,
                                          size: 22,
                                          color: _pillars[i].color,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        _pillars[i].name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: titleColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (i < _pillars.length - 1) const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (_showSection('Jobs') && matchedJobs.isNotEmpty) ...[
                    Text(
                      'Startup Jobs',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800, color: titleColor),
                    ),
                    const SizedBox(height: 10),
                    for (final job in matchedJobs) ...[
                      GlassContainer(
                        borderRadius: 20,
                        blurSigma: 20,
                        boxShadow: const [],
                        padding: const EdgeInsets.all(13),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.work_outline_rounded,
                                  color: Color(0xFF059669), size: 20),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    job.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: titleColor,
                                    ),
                                  ),
                                  Text(
                                    '${job.company} · ${job.location}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, color: subColor),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              height: 34,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(68, 34),
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  backgroundColor: job.applied
                                      ? const Color(0xFF10B981)
                                      : primary,
                                  foregroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: job.applied
                                    ? null
                                    : () {
                                        ref.read(ecosystemProvider.notifier).applyJob(job.id);
                                        showSprintXSnack(
                                            context, 'Applied to ${job.title} @ ${job.company}!');
                                      },
                                child: Text(
                                  job.applied ? 'Applied ✓' : 'Apply',
                                  style: const TextStyle(
                                      fontSize: 11.5, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
