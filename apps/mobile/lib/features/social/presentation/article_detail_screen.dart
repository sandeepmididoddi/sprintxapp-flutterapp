import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/social_providers.dart';

/// Screen ID: `SOC-MOB-002` — Article Detail (`screen_04.png` / `screen_05.png`).
class ArticleDetailScreen extends ConsumerWidget {
  const ArticleDetailScreen({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(socialFeedProvider);
    final article = state.articles.firstWhere((a) => a.id == articleId);
    final notifier = ref.read(socialFeedProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            onPressed: () => notifier.toggleBookmark(article.id),
            icon: Icon(
              article.bookmarkedByMe ? Icons.bookmark : Icons.bookmark_border,
              color: article.bookmarkedByMe ? AppColors.primaryBlue : null,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 190,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), AppColors.accentViolet],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    article.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${article.category} · ★ ${article.rating.toStringAsFixed(1)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryBlue,
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text(
                article.authorName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(article.authorRole),
              trailing: TextButton.icon(
                onPressed: () => notifier.toggleLike(article.id),
                icon: Icon(
                  article.likedByMe ? Icons.favorite : Icons.favorite_border,
                  color: article.likedByMe ? Colors.red : AppColors.textSecondary,
                ),
                label: Text('${article.likesCount}'),
              ),
            ),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              article.body,
              style: const TextStyle(fontSize: 15, height: 1.6, color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
