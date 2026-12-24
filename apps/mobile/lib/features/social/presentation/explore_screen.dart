import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/social_providers.dart';
import '../domain/social_models.dart';
import 'article_detail_screen.dart';
import 'user_profile_sheet.dart';

/// Explore Screen — now hosts BOTH:
///   - Tab 0: `Trending Articles` (moved cleanly from Home as requested!)
///   - Tab 1: `Connections` (preserves existing `RECOMMENDED` & `YOUR CONNECTIONS`!)
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(socialFeedProvider);
    final notifier = ref.read(socialFeedProvider.notifier);
    final query = state.searchQuery.trim().toLowerCase();
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final recommended = state.profiles
        .where(
          (p) =>
              !p.isConnection &&
              (query.isEmpty ||
                  p.name.toLowerCase().contains(query) ||
                  p.subtitle.toLowerCase().contains(query)),
        )
        .toList();
    final connections = state.profiles
        .where(
          (p) =>
              p.isConnection &&
              (query.isEmpty ||
                  p.name.toLowerCase().contains(query) ||
                  p.subtitle.toLowerCase().contains(query)),
        )
        .toList();

    final articles = state.articles.where((a) {
      if (state.selectedFilter != 'All' && a.category != state.selectedFilter) return false;
      if (query.isNotEmpty) {
        return a.title.toLowerCase().contains(query) ||
            a.authorName.toLowerCase().contains(query) ||
            a.body.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.transparent
          : null,
      body: SafeArea(
        child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Explore', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: notifier.setSearchQuery,
                      decoration: const InputDecoration(
                        hintText: 'Search articles, founders, startups, hubs...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Segmented tab bar: Trending Articles | Connections
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : Colors.white.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ExploreTabButton(
                              label: 'Trending Articles',
                              active: state.selectedHomeTab == 0,
                              activeColor: primary,
                              onTap: () => notifier.setHomeTab(0),
                            ),
                          ),
                          Expanded(
                            child: _ExploreTabButton(
                              label: 'Connections',
                              active: state.selectedHomeTab == 1,
                              activeColor: primary,
                              onTap: () => notifier.setHomeTab(1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.selectedHomeTab == 0) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: kFeedFilterChips.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final chip = kFeedFilterChips[i];
                            final selected = state.selectedFilter == chip;
                            return ChoiceChip(
                              label: Text(chip),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: primary,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                color: selected ? Colors.white : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => notifier.setFilter(chip),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: state.selectedHomeTab == 0
                    ? _TrendingArticlesList(articles: articles)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        children: [
                          Text(
                            'RECOMMENDED (${recommended.length})',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...recommended.map(
                            (p) => Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                onTap: () => showUserProfileSheet(
                                  context,
                                  name: p.name,
                                  role: p.subtitle,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.lavenderWash,
                                  child: Text(
                                    p.name.substring(0, 1).toUpperCase(),
                                    style: TextStyle(
                                      color: primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                title: Text(p.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text(p.subtitle, style: const TextStyle(fontSize: 12)),
                                trailing: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: p.isFollowing ? primary : null,
                                    foregroundColor: p.isFollowing ? Colors.white : null,
                                    minimumSize: const Size(86, 34),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    notifier.toggleFollowProfile(p.id);
                                  },
                                  child: Text(
                                    p.isFollowing ? 'Following' : 'Follow',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'YOUR CONNECTIONS (${connections.length})',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...connections.map(
                            (p) => Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                onTap: () => showUserProfileSheet(
                                  context,
                                  name: p.name,
                                  role: p.subtitle,
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFFECFDF5),
                                  child: Text(
                                    p.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      color: AppColors.accentGreen,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                title: Text(p.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text(p.subtitle, style: const TextStyle(fontSize: 12)),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
      ),
    );
  }
}

class _ExploreTabButton extends StatelessWidget {
  const _ExploreTabButton({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _TrendingArticlesList extends ConsumerWidget {
  const _TrendingArticlesList({required this.articles});

  final List<ArticleItem> articles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(socialFeedProvider.notifier);
    if (articles.isEmpty) {
      return const Center(child: Text('No articles match your filter.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: articles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final a = articles[i];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ArticleDetailScreen(articleId: a.id)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(a.title,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderWash,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          a.category,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(a.subtitle, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('${a.authorName} · ${a.authorRole}',
                          style: const TextStyle(fontSize: 11.5)),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => notifier.toggleLike(a.id),
                        icon: Icon(
                          a.likedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 18,
                          color: a.likedByMe ? Colors.red : AppColors.textSecondary,
                        ),
                      ),
                      Text('${a.likesCount}', style: const TextStyle(fontSize: 12)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => notifier.toggleBookmark(a.id),
                        icon: Icon(
                          a.bookmarkedByMe ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
