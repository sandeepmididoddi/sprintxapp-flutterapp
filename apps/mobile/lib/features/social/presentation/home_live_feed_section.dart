import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../application/social_providers.dart';
import 'widgets/thread_post_row.dart';

/// Pinned Pure Liquid Glass tab header for Home (`Trending Articles | Connections`).
/// Mirrors Threads & X sticky top switcher while matching SprintX glassmorphism tokens.
class StickyHomeFeedTabBarDelegate extends SliverPersistentHeaderDelegate {
  const StickyHomeFeedTabBarDelegate({
    required this.selectedTab,
    required this.onSelectTab,
    required this.isDark,
    required this.primary,
  });

  final int selectedTab;
  final ValueChanged<int> onSelectTab;
  final bool isDark;
  final Color primary;

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : const Color(0xFF0F172A).withValues(alpha: 0.10);
    final surfaceColor = isDark
        ? const Color(0xFF0E0B1D).withValues(alpha: overlapsContent ? 0.84 : 0.50)
        : Colors.white.withValues(alpha: overlapsContent ? 0.88 : 0.72);

    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: surfaceColor,
            border: Border(
              top: BorderSide(color: dividerColor, width: 0.6),
              bottom: BorderSide(color: dividerColor, width: 0.9),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _PinnedTabButton(
                  label: 'Trending Articles',
                  active: selectedTab == 0,
                  titleColor: titleColor,
                  mutedColor: mutedColor,
                  primary: primary,
                  onTap: () => onSelectTab(0),
                ),
              ),
              Expanded(
                child: _PinnedTabButton(
                  label: 'Connections',
                  active: selectedTab == 1,
                  titleColor: titleColor,
                  mutedColor: mutedColor,
                  primary: primary,
                  onTap: () => onSelectTab(1),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant StickyHomeFeedTabBarDelegate oldDelegate) {
    return oldDelegate.selectedTab != selectedTab ||
        oldDelegate.isDark != isDark ||
        oldDelegate.primary != primary;
  }
}

class _PinnedTabButton extends StatelessWidget {
  const _PinnedTabButton({
    required this.label,
    required this.active,
    required this.titleColor,
    required this.mutedColor,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color titleColor;
  final Color mutedColor;
  final Color primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  color: active ? titleColor : mutedColor,
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                height: 3,
                width: active ? 84 : 0,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    colors: [primary, const Color(0xFF0EA5E9)],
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

/// Live indicator row + horizontal category chips shown below the pinned tabs on Trending.
class TrendingFilterSubBar extends ConsumerWidget {
  const TrendingFilterSubBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(socialFeedProvider);
    final notifier = ref.read(socialFeedProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFF0F172A).withValues(alpha: 0.08);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.transparent
            : Colors.white.withValues(alpha: 0.44),
        border: Border(bottom: BorderSide(color: dividerColor, width: 0.8)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                state.isRefreshing ? 'Syncing live feed...' : 'Live · Auto-refreshing',
                style: const TextStyle(
                  fontSize: 11.2,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF059669),
                ),
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => notifier.refreshFeed(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: [
                      Icon(Icons.refresh_rounded, size: 14, color: primary),
                      const SizedBox(width: 3),
                      Text(
                        'Refresh',
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kFeedFilterChips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final chip = kFeedFilterChips[i];
                final selected = state.selectedFilter == chip;
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => notifier.setFilter(chip),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? primary
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.78)),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected
                            ? primary
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.18)
                                : const Color(0xFF0F172A).withValues(alpha: 0.08)),
                      ),
                    ),
                    child: Text(
                      chip,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : titleColor,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Cursor-pagination sentinel footer rendered at the bottom of `SliverList.builder`.
class FeedPaginationFooter extends StatelessWidget {
  const FeedPaginationFooter({
    super.key,
    required this.isLoadingMore,
    required this.hasMore,
    required this.itemCount,
    required this.onLoadMore,
    required this.onRefreshAndTop,
  });

  final bool isLoadingMore;
  final bool hasMore;
  final int itemCount;
  final VoidCallback onLoadMore;
  final VoidCallback onRefreshAndTop;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    if (isLoadingMore) {
      return const Column(
        children: [
          ThreadPostSkeleton(),
          ThreadPostSkeleton(),
        ],
      );
    }

    if (hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        child: Center(
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onLoadMore,
            child: GlassContainer(
              borderRadius: 999,
              blurSigma: 18,
              boxShadow: const [],
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              tintColor: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.80),
              borderColor: isDark
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.94),
              child: Text(
                'Load more posts',
                style: TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      child: Column(
        children: [
          Text(
            "You're all caught up ✓",
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: titleColor),
          ),
          const SizedBox(height: 3),
          Text(
            '$itemCount posts loaded',
            style: TextStyle(fontSize: 11.5, color: subColor),
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onRefreshAndTop,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Refresh feed',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
