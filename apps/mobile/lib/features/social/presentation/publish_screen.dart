import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/application/auth_providers.dart';
import '../application/social_providers.dart';
import 'article_detail_screen.dart';

/// Screen ID: `SOC-MOB-004` — Threads-inspired Publish Composer with interactive attachments.
class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  String _category = 'Founders';
  bool _includeLocation = false;
  String? _attachmentHint;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _publish() {
    if (_bodyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write something to publish.')),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    final draft = ref.read(onboardingDraftProvider);
    final name =
        draft.firstName.isEmpty ? 'SprintX Member' : '${draft.firstName} ${draft.lastName}'.trim();
    final role = draft.primaryPersona ?? 'Entrepreneur';
    final loc = ref.read(socialFeedProvider).selectedLocation;
    final bodyText = _includeLocation ? '${_bodyController.text.trim()}\n\n📍 $loc' : _bodyController.text;

    ref.read(socialFeedProvider.notifier).publishPost(
          title: _titleController.text,
          body: bodyText,
          category: _category,
          authorName: name,
          authorRole: role,
        );
    _titleController.clear();
    _bodyController.clear();
    setState(() {
      _includeLocation = false;
      _attachmentHint = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Posted to your SprintX Home feed!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(socialFeedProvider);
    final feed = state.articles;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text('New Thread', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _titleController,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      decoration: const InputDecoration(
                        hintText: 'Headline (optional)',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const Divider(height: 16),
                    TextField(
                      controller: _bodyController,
                      minLines: 3,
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
                    if (_includeLocation || _attachmentHint != null) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (_includeLocation)
                            InputChip(
                              avatar: const Icon(Icons.location_on_outlined, size: 16),
                              label: Text(state.selectedLocation),
                              onDeleted: () => setState(() => _includeLocation = false),
                            ),
                          if (_attachmentHint != null)
                            InputChip(
                              avatar: const Icon(Icons.attachment_rounded, size: 16),
                              label: Text(_attachmentHint!),
                              onDeleted: () => setState(() => _attachmentHint = null),
                            ),
                        ],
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
                              selectedColor: AppColors.textPrimary,
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                color: _category == cat ? Colors.white : AppColors.textPrimary,
                              ),
                              onSelected: (_) => setState(() => _category = cat),
                            ),
                          )
                          .toList(),
                    ),
                    const Divider(height: 22),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Attach file (S3 upload next)',
                          onPressed: () {
                            setState(() => _attachmentHint = 'PitchDeck.pdf (pending S3)');
                          },
                          icon: const Icon(Icons.attach_file_rounded, size: 21),
                        ),
                        IconButton(
                          tooltip: 'Attach image',
                          onPressed: () {
                            setState(() => _attachmentHint = 'Image attached (preview)');
                          },
                          icon: const Icon(Icons.image_outlined, size: 21),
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
                            color: _includeLocation ? AppColors.primaryBlue : null,
                            size: 21,
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
                          onPressed: _publish,
                          child: const Text('Post'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'RECENT POSTS',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ...feed.take(4).map(
                  (post) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ArticleDetailScreen(articleId: post.id),
                        ),
                      ),
                      title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(post.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
