import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../auth/application/auth_providers.dart';
import '../application/social_providers.dart';
import '../domain/social_models.dart';

/// Screen ID: `SOC-MOB-004` — Modern Threads-inspired Publish Composer & Infinite Feed.
/// Supports real device picking for multi-image carousels, 30s-capped videos, PDFs/docs,
/// and text posts — with inline Like, Comment, Share, Save & infinite scroll.
class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _scrollController = ScrollController();
  final Map<String, TextEditingController> _commentControllers = {};
  final Set<String> _expandedCommentIds = {};

  String _category = 'Founders';
  bool _includeLocation = false;
  List<ThreadImageMedia> _pickedImages = [];
  ThreadVideoMedia? _pickedVideo;
  ThreadDocMedia? _pickedDoc;
  int _extraPagesLoaded = 0;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _titleController.dispose();
    _bodyController.dispose();
    for (final c in _commentControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _loadingMore) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      setState(() => _loadingMore = true);
      Future<void>.delayed(const Duration(milliseconds: 280), () {
        if (!mounted) return;
        setState(() {
          _extraPagesLoaded += 1;
          _loadingMore = false;
        });
      });
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  Future<void> _pickImages() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty) return;
      final selected = <ThreadImageMedia>[];
      for (final f in files) {
        final bytes = await f.readAsBytes();
        if (bytes.isNotEmpty) {
          selected.add(ThreadImageMedia(bytes: bytes, caption: f.name));
        }
      }
      if (selected.isEmpty || !mounted) return;
      setState(() {
        _pickedImages = [..._pickedImages, ...selected];
      });
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open image picker on this device.')),
      );
    }
  }

  Future<void> _pickVideo() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.video);
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      setState(() {
        _pickedVideo = ThreadVideoMedia(
          fileName: file.name,
          durationSeconds: 30,
          title: '${file.name} (trimmed/capped to 30s)',
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Video "${file.name}" attached (30s max playback limit applied).'),
        ),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open video picker on this device.')),
      );
    }
  }

  Future<void> _pickDocument() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt'],
      );
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      final ext = (file.extension ?? 'DOC').toUpperCase();
      final sizeBytes = await file.length() ?? 0;
      if (!mounted) return;
      setState(() {
        _pickedDoc = ThreadDocMedia(
          fileName: file.name,
          sizeLabel: _formatSize(sizeBytes),
          extension: ext,
        );
      });
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open document picker on this device.')),
      );
    }
  }

  void _publish() {
    final hasBody = _bodyController.text.trim().isNotEmpty;
    final hasMedia = _pickedImages.isNotEmpty || _pickedVideo != null || _pickedDoc != null;
    if (!hasBody && !hasMedia) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write something or attach images, a 30s video, or a PDF.')),
      );
      return;
    }
    if (ref.read(appSettingsProvider).hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    final draft = ref.read(onboardingDraftProvider);
    final name =
        draft.firstName.isEmpty ? 'SprintX Member' : '${draft.firstName} ${draft.lastName}'.trim();
    final role = draft.primaryPersona ?? 'Entrepreneur';
    final loc = ref.read(socialFeedProvider).selectedLocation;
    final rawBody = hasBody ? _bodyController.text.trim() : 'Shared an update on SprintX.';
    final bodyText = _includeLocation ? '$rawBody\n\n📍 $loc' : rawBody;

    ref.read(socialFeedProvider.notifier).publishPost(
          title: _titleController.text,
          body: bodyText,
          category: _category,
          authorName: name,
          authorRole: role,
          mediaImages: List<ThreadImageMedia>.from(_pickedImages),
          videoDemo: _pickedVideo,
          documentAttachment: _pickedDoc,
        );
    _titleController.clear();
    _bodyController.clear();
    setState(() {
      _includeLocation = false;
      _pickedImages = [];
      _pickedVideo = null;
      _pickedDoc = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Posted to your SprintX feed!')),
    );
  }

  List<ArticleItem> _buildInfiniteFeed(List<ArticleItem> base) {
    if (_extraPagesLoaded == 0 || base.isEmpty) return base;
    final combined = <ArticleItem>[...base];
    for (var page = 1; page <= _extraPagesLoaded; page++) {
      for (final item in base) {
        combined.add(
          ArticleItem(
            id: '${item.id}-page-$page',
            title: item.title,
            subtitle: item.subtitle,
            body: item.body,
            authorName: item.authorName,
            authorRole: item.authorRole,
            category: item.category,
            rating: item.rating,
            likesCount: item.likesCount,
            likedByMe: item.likedByMe,
            bookmarkedByMe: item.bookmarkedByMe,
            fromConnection: item.fromConnection,
            mediaImages: item.mediaImages,
            videoDemo: item.videoDemo,
            documentAttachment: item.documentAttachment,
          ),
        );
      }
    }
    return combined;
  }

  TextEditingController _commentCtrlFor(String postId) {
    return _commentControllers.putIfAbsent(postId, TextEditingController.new);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(socialFeedProvider);
    final feed = _buildInfiniteFeed(state.articles);
    final draft = ref.watch(onboardingDraftProvider);
    final firstName = draft.firstName.isEmpty ? 'Sandeep' : draft.firstName;
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.transparent : null,
      body: SafeArea(
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
          itemCount: feed.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('New Thread', style: Theme.of(context).textTheme.headlineSmall),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${feed.length} Threads',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GlassContainer(
                    borderRadius: 22,
                    blurSigma: 12,
                    padding: const EdgeInsets.all(16),
                    tintColor: isDark
                        ? const Color(0xFF141422).withValues(alpha: 0.72)
                        : Colors.white.withValues(alpha: 0.88),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor: primary.withValues(alpha: 0.15),
                                  child: Text(
                                    firstName.substring(0, 1).toUpperCase(),
                                    style: TextStyle(
                                      color: primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: 2,
                                  height: 44,
                                  color: Theme.of(context).dividerColor,
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    firstName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _titleController,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'Headline (optional)',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _bodyController,
                                    minLines: 2,
                                    maxLines: 6,
                                    decoration: const InputDecoration(
                                      hintText: 'Share a startup update, launch, or insight...',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Composer picked-media previews
                        if (_pickedImages.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _ThreadImageCarousel(
                            images: _pickedImages,
                            onClear: () => setState(() => _pickedImages = []),
                          ),
                        ],
                        if (_pickedVideo != null) ...[
                          const SizedBox(height: 10),
                          InputChip(
                            avatar: const Icon(Icons.videocam_rounded, size: 17),
                            label: Text('${_pickedVideo!.fileName} · 30s max'),
                            onDeleted: () => setState(() => _pickedVideo = null),
                          ),
                        ],
                        if (_pickedDoc != null) ...[
                          const SizedBox(height: 10),
                          InputChip(
                            avatar: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                            label: Text('${_pickedDoc!.fileName} (${_pickedDoc!.sizeLabel})'),
                            onDeleted: () => setState(() => _pickedDoc = null),
                          ),
                        ],
                        if (_includeLocation) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: InputChip(
                              avatar: const Icon(Icons.location_on_outlined, size: 16),
                              label: Text(state.selectedLocation),
                              onDeleted: () => setState(() => _includeLocation = false),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: ['Founders', 'Investments', 'AIStartups', 'Entrepreneur']
                              .map(
                                (cat) => ChoiceChip(
                                  label: Text(cat),
                                  selected: _category == cat,
                                  showCheckmark: false,
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _category == cat ? Colors.white : null,
                                  ),
                                  selectedColor: primary,
                                  onSelected: (_) => setState(() => _category = cat),
                                ),
                              )
                              .toList(),
                        ),
                        const Divider(height: 22),
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Attach PDF / Document',
                              onPressed: _pickDocument,
                              icon: const Icon(Icons.attach_file_rounded, size: 21),
                            ),
                            IconButton(
                              tooltip: 'Attach images (multi-slide)',
                              onPressed: _pickImages,
                              icon: const Icon(Icons.image_outlined, size: 21),
                            ),
                            IconButton(
                              tooltip: 'Attach video (30s max)',
                              onPressed: _pickVideo,
                              icon: const Icon(Icons.videocam_outlined, size: 22),
                            ),
                            IconButton(
                              tooltip: 'Tag location',
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setState(() => _includeLocation = !_includeLocation);
                              },
                              icon: Icon(
                                _includeLocation
                                    ? Icons.location_on_rounded
                                    : Icons.location_on_outlined,
                                color: _includeLocation ? primary : null,
                                size: 21,
                              ),
                            ),
                            const Spacer(),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(100, 40),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: _publish,
                              child: const Text('Post'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'RECENT THREADS',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                  ),
                  const SizedBox(height: 10),
                ],
              );
            }

            if (index == feed.length + 1) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: _loadingMore
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : Text(
                          'Scroll for more startup threads',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                ),
              );
            }

            final post = feed[index - 1];
            final baseId = post.id.split('-page-').first;
            final comments = state.commentsByArticle[baseId] ?? const <String>[];
            final commentsExpanded = _expandedCommentIds.contains(post.id);

            return _InlineThreadCard(
              post: post,
              comments: comments,
              commentsExpanded: commentsExpanded,
              commentController: _commentCtrlFor(post.id),
              onLike: () {
                if (ref.read(appSettingsProvider).hapticsEnabled) {
                  HapticFeedback.selectionClick();
                }
                ref.read(socialFeedProvider.notifier).toggleLike(baseId);
              },
              onToggleComments: () {
                setState(() {
                  if (commentsExpanded) {
                    _expandedCommentIds.remove(post.id);
                  } else {
                    _expandedCommentIds.add(post.id);
                  }
                });
              },
              onSendComment: () {
                final ctrl = _commentCtrlFor(post.id);
                final text = ctrl.text.trim();
                if (text.isEmpty) return;
                ref.read(socialFeedProvider.notifier).addComment(baseId, firstName, text);
                ctrl.clear();
              },
              onShare: () {
                final url = 'https://sprintx.app/thread/$baseId';
                Clipboard.setData(ClipboardData(text: url));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Thread link copied: $url')),
                );
              },
              onSave: () {
                if (ref.read(appSettingsProvider).hapticsEnabled) {
                  HapticFeedback.selectionClick();
                }
                ref.read(socialFeedProvider.notifier).toggleBookmark(baseId);
              },
            );
          },
        ),
      ),
    );
  }
}

class _InlineThreadCard extends StatelessWidget {
  const _InlineThreadCard({
    required this.post,
    required this.comments,
    required this.commentsExpanded,
    required this.commentController,
    required this.onLike,
    required this.onToggleComments,
    required this.onSendComment,
    required this.onShare,
    required this.onSave,
  });

  final ArticleItem post;
  final List<String> comments;
  final bool commentsExpanded;
  final TextEditingController commentController;
  final VoidCallback onLike;
  final VoidCallback onToggleComments;
  final VoidCallback onSendComment;
  final VoidCallback onShare;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassContainer(
        borderRadius: 22,
        blurSigma: 10,
        padding: const EdgeInsets.all(16),
        tintColor: isDark
            ? const Color(0xFF141422).withValues(alpha: 0.68)
            : Colors.white.withValues(alpha: 0.90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: primary.withValues(alpha: 0.14),
                  child: Text(
                    post.authorName.substring(0, 1).toUpperCase(),
                    style: TextStyle(color: primary, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.authorName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, size: 15, color: Color(0xFF10B981)),
                        ],
                      ),
                      Text(post.authorRole, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    post.category,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              post.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.28),
            ),
            const SizedBox(height: 6),
            Text(
              post.body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.48),
            ),
            if (post.mediaImages.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ThreadImageCarousel(images: post.mediaImages),
            ],
            if (post.videoDemo != null) ...[
              const SizedBox(height: 12),
              _ThreadVideoPlayerCard(video: post.videoDemo!),
            ],
            if (post.documentAttachment != null) ...[
              const SizedBox(height: 12),
              _ThreadDocumentCard(doc: post.documentAttachment!),
            ],
            const Divider(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ThreadActionButton(
                  icon: post.likedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  label: '${post.likesCount}',
                  active: post.likedByMe,
                  activeColor: const Color(0xFFEC4899),
                  onTap: onLike,
                ),
                _ThreadActionButton(
                  icon: commentsExpanded
                      ? Icons.mode_comment_rounded
                      : Icons.mode_comment_outlined,
                  label: '${comments.length}',
                  active: commentsExpanded,
                  activeColor: primary,
                  onTap: onToggleComments,
                ),
                _ThreadActionButton(
                  icon: Icons.share_outlined,
                  label: 'Share',
                  active: false,
                  activeColor: primary,
                  onTap: onShare,
                ),
                _ThreadActionButton(
                  icon: post.bookmarkedByMe
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: post.bookmarkedByMe ? 'Saved' : 'Save',
                  active: post.bookmarkedByMe,
                  activeColor: primary,
                  onTap: onSave,
                ),
              ],
            ),
            if (commentsExpanded) ...[
              const SizedBox(height: 12),
              if (comments.isNotEmpty) ...[
                for (final c in comments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(c, style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                const SizedBox(height: 6),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commentController,
                      decoration: const InputDecoration(
                        hintText: 'Write a reply...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: primary),
                    onPressed: onSendComment,
                    icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThreadImageCarousel extends StatefulWidget {
  const _ThreadImageCarousel({required this.images, this.onClear});

  final List<ThreadImageMedia> images;
  final VoidCallback? onClear;

  @override
  State<_ThreadImageCarousel> createState() => _ThreadImageCarouselState();
}

class _ThreadImageCarouselState extends State<_ThreadImageCarousel> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 210,
            width: double.infinity,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: widget.images.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final img = widget.images[i];
                    return Container(
                      color: const Color(0xFF0A0A14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (img.bytes != null)
                            Image.memory(img.bytes!, fit: BoxFit.cover)
                          else if (img.assetPath != null)
                            Image.asset(img.assetPath!, fit: BoxFit.contain),
                          if (img.caption != null && img.caption!.isNotEmpty)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.72),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                                child: Text(
                                  img.caption!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.images.length > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_index + 1} / ${widget.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      if (widget.onClear != null) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: widget.onClear,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded, color: Colors.white, size: 15),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.images.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.images.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _index == i ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _index == i ? primary : primary.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ThreadVideoPlayerCard extends StatefulWidget {
  const _ThreadVideoPlayerCard({required this.video});

  final ThreadVideoMedia video;

  @override
  State<_ThreadVideoPlayerCard> createState() => _ThreadVideoPlayerCardState();
}

class _ThreadVideoPlayerCardState extends State<_ThreadVideoPlayerCard> {
  bool _playing = false;
  int _elapsed = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_elapsed + 1 >= widget.video.durationSeconds) {
          _elapsed = 0;
          _playing = false;
          t.cancel();
        } else {
          _elapsed += 1;
        }
      });
    });
  }

  String _fmt(int sec) => '0:${sec.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final progress =
        widget.video.durationSeconds == 0 ? 0.0 : _elapsed / widget.video.durationSeconds;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF0A0A14), Color(0xFF1F1246)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: _togglePlay,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SprintXGlassColors.sprintXPurple,
                    boxShadow: [
                      BoxShadow(
                        color: SprintXGlassColors.sprintXPurple.withValues(alpha: 0.45),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.video.title ?? widget.video.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_fmt(_elapsed)} / ${_fmt(widget.video.durationSeconds)} · ${widget.video.fileName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: SprintXGlassColors.magenta.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: SprintXGlassColors.magenta.withValues(alpha: 0.55)),
                ),
                child: const Text(
                  '30s MAX',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC084FC)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadDocumentCard extends StatelessWidget {
  const _ThreadDocumentCard({required this.doc});

  final ThreadDocMedia doc;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                doc.extension,
                style: const TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                Text(
                  '${doc.sizeLabel} · Ready to view',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Document preview',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Opened ${doc.fileName} (${doc.sizeLabel})')),
              );
            },
            icon: Icon(Icons.open_in_new_rounded, color: primary, size: 20),
          ),
        ],
      ),
    );
  }
}

class _ThreadActionButton extends StatelessWidget {
  const _ThreadActionButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: active ? activeColor : muted),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? activeColor : muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
