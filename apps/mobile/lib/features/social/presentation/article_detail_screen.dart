import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/application/auth_providers.dart';
import '../application/social_providers.dart';
import 'user_profile_sheet.dart';

/// Screen ID: `SOC-MOB-002` — Article Detail with interactive likes, bookmarks, share & comments.
class ArticleDetailScreen extends ConsumerStatefulWidget {
  const ArticleDetailScreen({super.key, required this.articleId});

  final String articleId;

  @override
  ConsumerState<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _addComment() {
    if (_commentController.text.trim().isEmpty) return;
    final draft = ref.read(onboardingDraftProvider);
    final author = draft.firstName.isEmpty ? 'You' : draft.firstName;
    ref.read(socialFeedProvider.notifier).addComment(
          widget.articleId,
          author,
          _commentController.text,
        );
    _commentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(socialFeedProvider);
    final article = state.articles.firstWhere((a) => a.id == widget.articleId);
    final comments = state.commentsByArticle[article.id] ?? const [];
    final notifier = ref.read(socialFeedProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(article.category),
        actions: [
          IconButton(
            tooltip: 'Bookmark',
            onPressed: () {
              HapticFeedback.selectionClick();
              notifier.toggleBookmark(article.id);
            },
            icon: Icon(
              article.bookmarkedByMe ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: article.bookmarkedByMe ? AppColors.primaryBlue : null,
            ),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Article share link copied.')),
              );
            },
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(article.title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showUserProfileSheet(
                      context,
                      name: article.authorName,
                      role: article.authorRole,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.textPrimary,
                            child: Text(
                              article.authorName.substring(0, 1).toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  article.authorName,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  article.authorRole,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              notifier.toggleLike(article.id);
                            },
                            icon: Icon(
                              article.likedByMe
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: article.likedByMe
                                  ? const Color(0xFFEF4444)
                                  : AppColors.textSecondary,
                            ),
                            label: Text('${article.likesCount}'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 24),
                  Text(
                    article.body,
                    style: const TextStyle(
                      fontSize: 15.5,
                      height: 1.65,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Replies (${comments.length})',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  if (comments.isEmpty)
                    const Text(
                      'No replies yet — start the conversation!',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    )
                  else
                    ...comments.map(
                      (c) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(c, style: const TextStyle(fontSize: 13.5)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      onSubmitted: (_) => _addComment(),
                      decoration: const InputDecoration(
                        hintText: 'Reply to this thread...',
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.textPrimary),
                    onPressed: _addComment,
                    icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
