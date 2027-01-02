import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../auth/application/auth_providers.dart';
import '../application/social_providers.dart';
import 'user_profile_sheet.dart';
import 'widgets/in_app_media_viewer.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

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

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final bodyColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFF0F172A).withValues(alpha: 0.08);

    return Scaffold(
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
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
              color: article.bookmarkedByMe ? primary : null,
            ),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: () {
              showSprintXSnack(context, 'Article share link copied.');
            },
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: MeshGradientBackdrop(
        child: Column(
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
                            backgroundColor: primary,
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
                                  style: TextStyle(fontWeight: FontWeight.w700, color: titleColor),
                                ),
                                Text(
                                  article.authorRole,
                                  style: TextStyle(fontSize: 12, color: subColor),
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
                                  ? const Color(0xFFEC4899)
                                  : subColor,
                            ),
                            label: Text(
                              '${article.likesCount}',
                              style: TextStyle(color: titleColor, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Divider(height: 24, color: dividerColor),
                  if (article.body.trim().isNotEmpty)
                    Text(
                      article.body,
                      style: TextStyle(
                        fontSize: 15.0,
                        height: 1.65,
                        color: bodyColor,
                      ),
                    ),
                  if (article.mediaImages.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SprintXMediaCarousel(
                      images: article.mediaImages,
                      height: 264,
                      borderRadius: 20,
                    ),
                  ],
                  if (article.videoDemo != null) ...[
                    const SizedBox(height: 14),
                    SprintXInlineVideoPlayer(
                      video: article.videoDemo!,
                      maxHeight: 420,
                      borderRadius: 20,
                      autoPlay: true,
                      initialMuted: false,
                      isForegroundDetail: true,
                    ),
                  ],
                  if (article.documentAttachment != null) ...[
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => openInAppFilePreview(context, article.documentAttachment!),
                      child: GlassContainer(
                        borderRadius: 18,
                        blurSigma: 20,
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                article.documentAttachment!.extension.toUpperCase(),
                                style: const TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    article.documentAttachment!.fileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: titleColor,
                                    ),
                                  ),
                                  Text(
                                    '${article.documentAttachment!.sizeLabel} · Tap to preview in app',
                                    style: TextStyle(fontSize: 11.5, color: subColor),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Open',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Text(
                    'Replies (${comments.length})',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: titleColor),
                  ),
                  const SizedBox(height: 10),
                  if (comments.isEmpty)
                    Text(
                      'No replies yet — start the conversation!',
                      style: TextStyle(color: subColor, fontSize: 13),
                    )
                  else
                    ...comments.map(
                      (c) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF121122).withValues(alpha: 0.62)
                              : Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.16)
                                : Colors.white.withValues(alpha: 0.90),
                          ),
                        ),
                        child: Text(c, style: TextStyle(fontSize: 13.5, color: titleColor)),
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
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0E0D1C).withValues(alpha: 0.86)
                    : Colors.white.withValues(alpha: 0.86),
                border: Border(top: BorderSide(color: dividerColor)),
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
                    style: IconButton.styleFrom(backgroundColor: primary),
                    onPressed: _addComment,
                    icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
