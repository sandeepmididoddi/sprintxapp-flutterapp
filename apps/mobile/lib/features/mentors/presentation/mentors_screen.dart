import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../domain/mentor_models.dart';
import 'book_appointment_screen.dart';
import 'integrations_screen.dart';
import 'my_schedule_screen.dart';

/// Modern Liquid Glass Mentors Marketplace with smooth motion,
/// expandable mentor details (Experience, Sprints, Collaborations),
/// and guaranteed-visible Book Now CTA.
class MentorsScreen extends ConsumerStatefulWidget {
  const MentorsScreen({super.key});

  @override
  ConsumerState<MentorsScreen> createState() => _MentorsScreenState();
}

class _MentorsScreenState extends ConsumerState<MentorsScreen> {
  String _selectedFilter = 'All';
  String _query = '';
  bool _bookmarkedOnly = false;
  final Set<String> _expandedIds = <String>{};

  static const _filters = [
    'All',
    'Top',
    'Famous',
    'Nearby',
    'Known',
    'Pitch Deck',
    'Ideation',
    'Investor Talk',
  ];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final filtered = state.mentors.where((m) {
      if (_bookmarkedOnly && !state.bookmarkedIds.contains(m.id)) return false;
      if (_query.isNotEmpty) {
        final hay = '${m.name} ${m.tagline} ${m.companyRole} ${m.city}'.toLowerCase();
        if (!hay.contains(_query.toLowerCase())) return false;
      }
      switch (_selectedFilter) {
        case 'Top':
          return m.rating >= 4.8;
        case 'Famous':
          return m.isTopFeatured;
        case 'Nearby':
          return m.distanceKm <= 10.0;
        case 'Known':
          return m.isKnown;
        case 'Pitch Deck':
        case 'Ideation':
        case 'Investor Talk':
          return m.specialties.contains(_selectedFilter);
        default:
          return true;
      }
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Modern spacious top header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _GlassIconBtn(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Verified Mentors',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  'Book 1-on-1 strategy, pitch deck & growth slots',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Sleek Search Pill
                      GlassContainer(
                        borderRadius: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v.trim()),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            icon: Icon(Icons.search_rounded, size: 20, color: primary),
                            hintText: 'Search mentors, city, pitch deck...',
                            hintStyle: TextStyle(
                              fontSize: 13.5,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Modern Quick Action Pills (replaces cramped top-bar icons)
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionPill(
                              icon: Icons.calendar_month_rounded,
                              label: 'My Schedule',
                              accent: const Color(0xFF10B981),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const MyScheduleScreen(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickActionPill(
                              icon: Icons.extension_rounded,
                              label: 'Apps',
                              accent: const Color(0xFF6366F1),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const IntegrationsScreen(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _QuickActionPill(
                            icon: _bookmarkedOnly
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            label: 'Saved',
                            accent: _bookmarkedOnly
                                ? const Color(0xFFEC4899)
                                : const Color(0xFF64748B),
                            active: _bookmarkedOnly,
                            onTap: () => setState(() => _bookmarkedOnly = !_bookmarkedOnly),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Filter chips
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _filters.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final f = _filters[idx];
                            final selected = f == _selectedFilter;
                            return ChoiceChip(
                              label: Text(
                                f,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              selected: selected,
                              onSelected: (_) => setState(() => _selectedFilter = f),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: Text('No mentors match this filter.')),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, idx) {
                      final mentor = filtered[idx];
                      final bookmarked = state.bookmarkedIds.contains(mentor.id);
                      final expanded = _expandedIds.contains(mentor.id);
                      // Lightweight staggered entrance animation
                      return TweenAnimationBuilder<double>(
                        duration: Duration(milliseconds: 280 + (idx * 70)),
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, (1 - value) * 18),
                              child: child,
                            ),
                          );
                        },
                        child: _MentorProfileCard(
                          mentor: mentor,
                          bookmarked: bookmarked,
                          expanded: expanded,
                          onToggleExpand: () {
                            setState(() {
                              if (!expanded) {
                                _expandedIds.add(mentor.id);
                              } else {
                                _expandedIds.remove(mentor.id);
                              }
                            });
                          },
                          onToggleBookmark: () =>
                              ref.read(mentorsProvider.notifier).toggleBookmark(mentor.id),
                          onBookTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BookAppointmentScreen(mentor: mentor),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassIconBtn extends StatelessWidget {
  const _GlassIconBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: GlassContainer(
        borderRadius: 14,
        padding: const EdgeInsets.all(10),
        child: Icon(icon, size: 18),
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: GlassContainer(
        borderRadius: 16,
        tintColor: active ? accent.withValues(alpha: 0.20) : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? accent : (isDark ? Colors.white : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Upgraded Liquid Glass Mentor Card with guaranteed Book Now CTA
/// and smooth expandable "Details about Mentor" section.
class _MentorProfileCard extends StatelessWidget {
  const _MentorProfileCard({
    required this.mentor,
    required this.bookmarked,
    required this.expanded,
    required this.onToggleExpand,
    required this.onToggleBookmark,
    required this.onBookTap,
  });

  final MentorProfileItem mentor;
  final bool bookmarked;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onToggleBookmark;
  final VoidCallback onBookTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fadeBase = isDark ? const Color(0xFF0E0E1A) : Colors.white;
    final todayAvailability = getMentorDayAvailability(DateTime.now(), mentor);
    final isTodayOpen = todayAvailability == MentorDayAvailability.available;

    return GlassContainer(
      borderRadius: 26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Gradient Cover fading cleanly into glass body
          SizedBox(
            height: 112,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: mentor.coverColors,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        fadeBase.withValues(alpha: 0.65),
                        fadeBase.withValues(alpha: 0.94),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: InkWell(
                    onTap: onToggleBookmark,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      child: Icon(
                        bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        size: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 6,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: CircleAvatar(
                          radius: 25,
                          backgroundColor: mentor.coverColors.first,
                          child: Text(
                            mentor.avatarInitials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Live availability status badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: isTodayOpen
                              ? const Color(0xFF10B981).withValues(alpha: 0.22)
                              : Colors.grey.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isTodayOpen
                                ? const Color(0xFF10B981).withValues(alpha: 0.6)
                                : Colors.grey.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isTodayOpen ? const Color(0xFF10B981) : Colors.grey,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isTodayOpen ? 'Available' : 'Not available today',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isTodayOpen ? const Color(0xFF047857) : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Core details
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        mentor.name,
                        style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (mentor.isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 18),
                    ],
                    const Spacer(),
                    if (mentor.isTopFeatured)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Top · 15%',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  mentor.tagline,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.work_outline_rounded,
                      size: 14,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${mentor.companyRole} · ${mentor.city} (${mentor.distanceKm.toStringAsFixed(1)} km)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Expandable "Details about Mentor" toggle
                InkWell(
                  onTap: onToggleExpand,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF7C3AED)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Details about Mentor (Experience · Sprints · Collabs)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF7C3AED),
                            ),
                          ),
                        ),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 220),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Color(0xFF7C3AED),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Smooth expandable body
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: expanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.white.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.black.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _DetailSectionTitle(
                                  icon: Icons.badge_outlined,
                                  title: 'Experience',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  mentor.experienceSummary,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: isDark ? Colors.white70 : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const _DetailSectionTitle(
                                  icon: Icons.bolt_rounded,
                                  title: 'Sprints & Programs',
                                ),
                                const SizedBox(height: 4),
                                ...mentor.sprintsCompleted.map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('• ', style: TextStyle(fontWeight: FontWeight.w800)),
                                        Expanded(
                                          child: Text(
                                            s,
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const _DetailSectionTitle(
                                  icon: Icons.handshake_outlined,
                                  title: 'Collaborations',
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: mentor.collaborations
                                      .map(
                                        (c) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            c,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF7C3AED),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),
                // Tools row
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (mentor.tools.contains('google_meet'))
                      const _ToolChip(icon: Icons.videocam_rounded, label: 'Meet', color: Color(0xFF10B981)),
                    if (mentor.tools.contains('google_calendar'))
                      const _ToolChip(icon: Icons.calendar_month_rounded, label: 'Calendar', color: Color(0xFF2563EB)),
                    if (mentor.tools.contains('notion'))
                      _ToolChip(
                        icon: Icons.description_rounded,
                        label: 'Notion',
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                  ],
                ),
                const Divider(height: 22),
                // Guaranteed-visible Pricing + Book Now row (zero overflow!)
                Row(
                  children: [
                    _StatItem(top: '★ ${mentor.rating}', bottom: '${mentor.sessionsCount} sessions'),
                    const SizedBox(width: 14),
                    _StatItem(
                      top: '₹${mentor.hourlyRateInr}/hr',
                      bottom: '₹${mentor.dailyRateInr}/day',
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onBookTap,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6D28D9), Color(0xFFDB2777)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Book Now',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                          ],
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
    );
  }
}

class _DetailSectionTitle extends StatelessWidget {
  const _DetailSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: const Color(0xFF7C3AED)),
        const SizedBox(width: 5),
        Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.top, required this.bottom});

  final String top;
  final String bottom;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(top, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
        Text(bottom, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
      ],
    );
  }
}
