import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/glass_widgets.dart';
import '../../../../core/widgets/sprintx_alert_toast.dart';
import '../../../../core/widgets/sprintx_avatar.dart';
import '../../domain/social_models.dart';
import 'in_app_media_viewer.dart';

/// Threads + X style editorial post row styled natively with SprintX Pure Liquid Glass tokens.
///
/// Performance note: Uses clean hairline dividers & translucent tint inside repeating scroll rows
/// (avoiding nested `BackdropFilter` per row) so 60fps scrolling stays silky on Android & iOS.
class ThreadPostRow extends StatelessWidget {
  const ThreadPostRow({
    super.key,
    required this.article,
    required this.commentCount,
    required this.isAuthorConnected,
    required this.onOpenDetail,
    required this.onOpenAuthor,
    required this.onLike,
    required this.onRepost,
    required this.onBookmark,
    required this.onQuickFollow,
  });

  final ArticleItem article;
  final int commentCount;
  final bool isAuthorConnected;
  final VoidCallback onOpenDetail;
  final VoidCallback onOpenAuthor;
  final VoidCallback onLike;
  final VoidCallback onRepost;
  final VoidCallback onBookmark;
  final VoidCallback onQuickFollow;

  void _showPostOptions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassContainer(
            borderRadius: 26,
            blurSigma: 26,
            boxShadow: const [],
            padding: const EdgeInsets.symmetric(vertical: 10),
            tintColor: isDark
                ? const Color(0xFF100F1E).withValues(alpha: 0.90)
                : Colors.white.withValues(alpha: 0.92),
            borderColor: isDark
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.96),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: titleColor.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    article.bookmarkedByMe
                        ? Icons.bookmark_remove_rounded
                        : Icons.bookmark_add_outlined,
                    color: titleColor,
                  ),
                  title: Text(
                    article.bookmarkedByMe ? 'Remove Bookmark' : 'Save to Bookmarks',
                    style: TextStyle(fontWeight: FontWeight.w700, color: titleColor),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onBookmark();
                  },
                ),
                ListTile(
                  leading: Icon(Icons.person_outline_rounded, color: titleColor),
                  title: Text(
                    'View ${article.authorName}’s profile',
                    style: TextStyle(fontWeight: FontWeight.w700, color: titleColor),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    onOpenAuthor();
                  },
                ),
                ListTile(
                  leading: Icon(Icons.link_rounded, color: titleColor),
                  title: Text(
                    'Copy post link',
                    style: TextStyle(fontWeight: FontWeight.w700, color: titleColor),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    Clipboard.setData(
                      ClipboardData(text: 'https://sprintx.app/posts/${article.id}'),
                    );
                    showSprintXSnack(context, 'Post link copied.');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.shield_outlined, color: Color(0xFFEF4444)),
                  title: const Text(
                    'Report (Community Guidelines)',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFEF4444)),
                  ),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    showSprintXSnack(
                      context,
                      'Report queued for SprintX Trust & Safety review.',
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final bodyColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFF0F172A).withValues(alpha: 0.08);
    final threadLineColor = primary.withValues(alpha: isDark ? 0.36 : 0.26);
    final hasThread = (article.replyPreview != null && article.replyPreview!.isNotEmpty) ||
        commentCount > 0;
    final showReadMore = article.body.length > 210;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onOpenDetail,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 14, 12),
          decoration: BoxDecoration(
            // Keep Dark Glass rows transparent so the deep violet/magenta/sky mesh shines through!
            color: isDark
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.62),
            border: Border(
              bottom: BorderSide(color: dividerColor, width: 0.8),
            ),
          ),
          child: Stack(
            children: [
              // Threads-style vertical connector rail (zero IntrinsicHeight overhead!)
              if (hasThread)
                Positioned(
                  left: 21,
                  top: 48,
                  bottom: 6,
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      color: threadLineColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Gutter: 3D Avatar + optional '+' Follow badge
                  SizedBox(
                    width: 44,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: onOpenAuthor,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            SprintXAvatar(
                              name: article.authorName,
                              role: article.authorRole,
                              radius: 20,
                              borderColor: isDark
                                  ? Colors.white.withValues(alpha: 0.26)
                                  : Colors.white.withValues(alpha: 0.90),
                              borderWidth: 1.5,
                            ),
                            if (!isAuthorConnected)
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onQuickFollow();
                                  },
                                  child: Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isDark ? const Color(0xFF0B0B16) : Colors.white,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.add_rounded,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),

                // Right Content Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Author Header Row
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: onOpenAuthor,
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      article.authorName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: titleColor,
                                      ),
                                    ),
                                  ),
                                  if (article.isVerifiedAuthor) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 14,
                                      color: Color(0xFF10B981),
                                    ),
                                  ],
                                  const SizedBox(width: 5),
                                  Text(
                                    '· ${article.relativeTimeLabel}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: subColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 28,
                            height: 24,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Post options',
                              onPressed: () => _showPostOptions(context),
                              icon: Icon(Icons.more_horiz_rounded, size: 19, color: subColor),
                            ),
                          ),
                        ],
                      ),

                      // Role & Category micro-row
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              article.authorRole,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: subColor),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: isDark ? 0.30 : 0.11),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              article.category,
                              style: TextStyle(
                                fontSize: 10.2,
                                fontWeight: FontWeight.w700,
                                color: isDark ? const Color(0xFFDDD6FE) : primary,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Optional Article Headline (short X-style takes skip headline cleanly)
                      if (article.title.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          article.title,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            height: 1.28,
                            color: titleColor,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),

                      // Body copy
                      Text(
                        article.body,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          height: 1.42,
                          color: bodyColor,
                        ),
                      ),
                      if (showReadMore)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            'Read more',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),

                      // Rich Inline Media Attachments (Full-bleed + In-App Preview!)
                      if (article.mediaImages.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SprintXMediaCarousel(images: article.mediaImages, height: 224),
                      ],
                      if (article.videoDemo != null) ...[
                        const SizedBox(height: 10),
                        SprintXInlineVideoPlayer(
                          video: article.videoDemo!,
                          maxHeight: 340,
                          borderRadius: 18,
                          autoPlay: true,
                          initialMuted: true,
                        ),
                      ],
                      if (article.documentAttachment != null) ...[
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => openInAppFilePreview(context, article.documentAttachment!),
                          child: _DocumentAttachment(
                            doc: article.documentAttachment!,
                            primary: primary,
                          ),
                        ),
                      ],

                      // X / Threads 5-Action Footer Row
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _ActionButton(
                            icon: article.likedByMe
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            label: '${article.likesCount}',
                            active: article.likedByMe,
                            activeColor: const Color(0xFFEC4899),
                            inactiveColor: subColor,
                            tooltip: 'Like',
                            onTap: () {
                              HapticFeedback.lightImpact();
                              onLike();
                            },
                          ),
                          _ActionButton(
                            icon: Icons.mode_comment_outlined,
                            label: '$commentCount',
                            active: false,
                            activeColor: primary,
                            inactiveColor: subColor,
                            tooltip: 'Replies',
                            onTap: onOpenDetail,
                          ),
                          _ActionButton(
                            icon: Icons.repeat_rounded,
                            label: '${article.repostsCount}',
                            active: article.repostedByMe,
                            activeColor: const Color(0xFF10B981),
                            inactiveColor: subColor,
                            tooltip: 'Repost',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onRepost();
                              showSprintXSnack(
                                context,
                                article.repostedByMe
                                    ? 'Removed repost.'
                                    : 'Reposted to your followers!',
                              );
                            },
                          ),
                          _ActionButton(
                            icon: article.bookmarkedByMe
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            active: article.bookmarkedByMe,
                            activeColor: primary,
                            inactiveColor: subColor,
                            tooltip: 'Bookmark',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onBookmark();
                            },
                          ),
                          _ActionButton(
                            icon: Icons.ios_share_rounded,
                            active: false,
                            activeColor: primary,
                            inactiveColor: subColor,
                            tooltip: 'Share',
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: 'https://sprintx.app/posts/${article.id}'),
                              );
                              showSprintXSnack(context, 'Share link copied.');
                            },
                          ),
                        ],
                      ),

                      // Threads-style Reply Preview
                      if (hasThread) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            SizedBox(
                              width: 28,
                              height: 16,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 0,
                                    child: CircleAvatar(
                                      radius: 7.5,
                                      backgroundColor: primary,
                                      child: const Icon(Icons.person, size: 9, color: Colors.white),
                                    ),
                                  ),
                                  const Positioned(
                                    left: 11,
                                    child: CircleAvatar(
                                      radius: 7.5,
                                      backgroundColor: Color(0xFF0EA5E9),
                                      child: Icon(Icons.person, size: 9, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                (article.replyPreview ??
                                        '$commentCount ${commentCount == 1 ? 'reply' : 'replies'} · View thread')
                                    .replaceFirst('1 replies', '1 reply'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: subColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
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
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
    required this.tooltip,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final String? label;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? activeColor : inactiveColor;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: active ? 1.15 : 1.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: Icon(icon, size: 17.5, color: color),
              ),
              if (label != null) ...[
                const SizedBox(width: 4),
                Text(
                  label!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentAttachment extends StatelessWidget {
  const _DocumentAttachment({required this.doc, required this.primary});

  final ThreadDocMedia doc;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFF0F172A).withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFF0F172A).withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              doc.extension,
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: titleColor),
                ),
                Text(doc.sizeLabel, style: TextStyle(fontSize: 11, color: subColor)),
              ],
            ),
          ),
          Text(
            'View',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: primary),
          ),
        ],
      ),
    );
  }
}

/// Lightweight frosted skeleton placeholder row for infinite pagination footer.
class ThreadPostSkeleton extends StatelessWidget {
  const ThreadPostSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bar = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFF0F172A).withValues(alpha: 0.08);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(shape: BoxShape.circle, color: bar),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 11,
                  width: 150,
                  decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(999)),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 10,
                  width: double.infinity,
                  decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(999)),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  width: 220,
                  decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(999)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
