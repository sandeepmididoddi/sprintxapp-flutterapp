import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../auth/application/auth_providers.dart';
import '../../comm/application/comm_providers.dart';
import '../../comm/presentation/notifications_screen.dart';
import '../../mentors/presentation/mentors_screen.dart';
import '../application/social_providers.dart';
import 'article_detail_screen.dart';
import 'events_screen.dart';
import 'home_live_feed_section.dart';
import 'hubs_screen.dart';
import 'investors_screen.dart';
import 'user_profile_sheet.dart';
import 'widgets/connections_rail_and_sheet.dart';
import 'widgets/thread_post_row.dart';

/// Pure Liquid Glass **Home Feed** rebuilt on a **Threads + X infinite stream**:
/// 1. **Zone 1 (Preserved):** Translucent Liquid Glass Greeting + Bell + 3D Avatar
/// 2. **Zone 2 (Preserved):** 2×2 Glass Bento (`Mentors`, `Investors`, `Events`, `Hubs`)
/// 3. **Pinned Glass Tab Bar:** `Trending Articles` | `Connections` (sticky header!)
/// 4. **Zone 3 (Infinite Virtualized `SliverList.builder`):**
///    - `Trending Articles`: live WebSocket queue pill + category chips + `ThreadPostRow` stream
///    - `Connections`: compact `People to know` rail (+ `See all` 3-tier sheet) + infinite posts
///      strictly *from your connections*!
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
  final ScrollController _scrollController = ScrollController();
  final Map<int, double> _scrollByTab = {0: 0, 1: 0};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final notifier = ref.read(socialFeedProvider.notifier);
    notifier.setUserNearTop(_scrollController.offset < 120);

    // Prefetch next cursor page when approaching ~380px from bottom (Trending feed only)
    final max = _scrollController.position.maxScrollExtent;
    final isConnections = ref.read(socialFeedProvider).selectedHomeTab == 1;
    if (!isConnections && max > 200 && _scrollController.offset >= max - 380) {
      notifier.loadMore(forConnectionsTab: false);
    }
  }

  void _switchTab(int nextTab) {
    final currentTab = ref.read(socialFeedProvider).selectedHomeTab;
    if (currentTab == nextTab) return;
    if (_scrollController.hasClients) {
      _scrollByTab[currentTab] = _scrollController.offset;
    }
    ref.read(socialFeedProvider.notifier).setHomeTab(nextTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final saved = _scrollByTab[nextTab] ?? 0;
      final target = saved.clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.jumpTo(target);
    });
  }

  void _jumpToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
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
    // Exact demo Dark Glass tint (#121122 @ 0.62) & Light Glass tint (white @ 0.72)
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final draft = ref.watch(onboardingDraftProvider);
    final firstName = draft.firstName.trim().isEmpty ? 'Sandeep' : draft.firstName.trim();
    final roleLabel = (draft.primaryPersona ?? 'Founder').trim();
    final unread = ref.watch(commProvider).unreadCountFor(null);

    final social = ref.watch(socialFeedProvider);
    final notifier = ref.read(socialFeedProvider.notifier);
    final isConnectionsTab = social.selectedHomeTab == 1;
    final feedItems =
        isConnectionsTab ? social.filteredConnectionArticles : social.filteredArticles;
    final isLoadingMore =
        isConnectionsTab ? social.connectionsLoadingMore : social.trendingLoadingMore;
    final hasMore = isConnectionsTab ? social.connectionsHasMore : social.trendingHasMore;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            RefreshIndicator(
              color: primary,
              onRefresh: () => notifier.refreshFeed(),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ZONE 1 & ZONE 2 (Preserved Pure Liquid Glass Greeting + 2×2 Bento)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          // Borderless greeting header sitting directly on the Light/Dark Glass mesh
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_greeting()} 👋',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: subColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        firstName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 23,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                          color: titleColor,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: primary.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(999),
                                          border:
                                              Border.all(color: primary.withValues(alpha: 0.28)),
                                        ),
                                        child: Text(
                                          roleLabel,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const NotificationsScreen(),
                                      ),
                                    ),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isDark
                                            ? const Color(0xFF121122).withValues(alpha: 0.72)
                                            : Colors.white.withValues(alpha: 0.86),
                                        border: Border.all(
                                          color: isDark
                                              ? Colors.white.withValues(alpha: 0.18)
                                              : Colors.white.withValues(alpha: 0.94),
                                        ),
                                      ),
                                      child: Center(
                                        child: Badge(
                                          isLabelVisible: unread > 0,
                                          backgroundColor: const Color(0xFFEC4899),
                                          label: Text(
                                            '$unread',
                                            style: const TextStyle(fontSize: 9),
                                          ),
                                          child: Icon(
                                            Icons.notifications_none_rounded,
                                            color: titleColor,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Tooltip(
                                  message: 'My Profile',
                                  child: InkWell(
                                    onTap: widget.onOpenProfile,
                                    customBorder: const CircleBorder(),
                                    child: SprintXAvatar(
                                      name: firstName,
                                      role: draft.primaryPersona,
                                      avatarKey: draft.avatarKey,
                                      radius: 23,
                                      borderColor: Colors.white.withValues(alpha: 0.85),
                                      borderWidth: 2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          Row(
                            children: [
                              Expanded(
                                child: _BentoTile(
                                  label: 'Mentors',
                                  subtitle: 'Verified · 1:1',
                                  icon: Icons.workspace_premium_rounded,
                                  accent: const Color(0xFF7C3AED),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const MentorsScreen(),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _BentoTile(
                                  label: 'Investors',
                                  subtitle: 'Angels & VCs',
                                  icon: Icons.monetization_on_rounded,
                                  accent: const Color(0xFF0284C7),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const InvestorsScreen(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _BentoTile(
                                  label: 'Events',
                                  subtitle: 'QR Passes',
                                  icon: Icons.calendar_month_rounded,
                                  accent: const Color(0xFFDB2777),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const EventsScreen(),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _BentoTile(
                                  label: 'Hubs',
                                  subtitle: 'Live Map',
                                  icon: Icons.apartment_rounded,
                                  accent: const Color(0xFF059669),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const HubsScreen(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // PINNED STICKY TAB BAR (Threads / X style)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: StickyHomeFeedTabBarDelegate(
                      selectedTab: social.selectedHomeTab,
                      onSelectTab: _switchTab,
                      isDark: isDark,
                      primary: primary,
                    ),
                  ),

                  // Contextual Content: Trending Articles stream OR direct 3-Section Connections Grid
                  if (isConnectionsTab) ...[
                    const SliverToBoxAdapter(
                      child: ConnectionsDirectorySection(),
                    ),
                  ] else ...[
                    const SliverToBoxAdapter(
                      child: TrendingFilterSubBar(),
                    ),
                    if (feedItems.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: GlassContainer(
                            borderRadius: 22,
                            blurSigma: 12,
                            boxShadow: const [],
                            padding: const EdgeInsets.all(22),
                            child: Text(
                              'No articles in ${social.selectedFilter} yet — publish the first update via +!',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.8, color: subColor, height: 1.4),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverList.builder(
                        itemCount: feedItems.length,
                        itemBuilder: (context, idx) {
                          final article = feedItems[idx];
                          return ThreadPostRow(
                            article: article,
                            commentCount: social.totalCommentsFor(article),
                            isAuthorConnected: notifier.isAuthorConnected(article),
                            onOpenDetail: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ArticleDetailScreen(articleId: article.id),
                              ),
                            ),
                            onOpenAuthor: () => showUserProfileSheet(
                              context,
                              name: article.authorName,
                              role: article.authorRole,
                            ),
                            onLike: () => notifier.toggleLike(article.id),
                            onRepost: () => notifier.toggleRepost(article.id),
                            onBookmark: () => notifier.toggleBookmark(article.id),
                            onQuickFollow: () =>
                                notifier.toggleConnectByAuthorName(article.authorName),
                          );
                        },
                      ),
                    SliverToBoxAdapter(
                      child: FeedPaginationFooter(
                        isLoadingMore: isLoadingMore,
                        hasMore: hasMore,
                        itemCount: feedItems.length,
                        onLoadMore: () => notifier.loadMore(forConnectionsTab: false),
                        onRefreshAndTop: () {
                          _jumpToTop();
                          notifier.refreshFeed();
                        },
                      ),
                    ),
                  ],

                  const SliverToBoxAdapter(child: SizedBox(height: 104)),
                ],
              ),
            ),

            // Floating X-style "↑ N new post(s) · Tap to view" Pill Overlay (Trending only!)
            if (!isConnectionsTab && social.pendingLiveArticles.isNotEmpty)
              Positioned(
                top: 56,
                left: 0,
                right: 0,
                child: Center(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        notifier.flushPendingLiveArticles();
                        _jumpToTop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Text(
                          '↑ ${social.pendingLiveArticles.length} new post(s) · Tap to view',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white60 : const Color(0xFF64748B);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: isDark
                ? const Color(0xFF121122).withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.80),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.96),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: subColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
