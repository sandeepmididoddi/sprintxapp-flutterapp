import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/application/auth_providers.dart';
import '../application/social_providers.dart';

/// Screen ID: `SOC-MOB-004` — Publish Composer (`screen_06.png`).
class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  String _category = 'Founders';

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
    final draft = ref.read(onboardingDraftProvider);
    final name = draft.firstName.isEmpty ? 'SprintX Member' : '${draft.firstName} ${draft.lastName}';
    final role = draft.primaryPersona ?? 'Entrepreneur';
    ref.read(socialFeedProvider.notifier).publishPost(
          title: _titleController.text,
          body: _bodyController.text,
          category: _category,
          authorName: name.trim(),
          authorRole: role,
        );
    _titleController.clear();
    _bodyController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Published to your Home feed!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(socialFeedProvider).articles;

    return Scaffold(
      backgroundColor: const Color(0xFFEDE9FE),
      appBar: AppBar(title: const Text('Publish')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(hintText: 'Headline (optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bodyController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(hintText: "What's new? Publish here..."),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['Founders', 'Investments', 'AIStartups', 'Entrepreneur']
                        .map(
                          (cat) => ChoiceChip(
                            label: Text(cat),
                            selected: _category == cat,
                            selectedColor: AppColors.primaryBlue,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: _category == cat ? Colors.white : AppColors.textPrimary,
                            ),
                            onSelected: (_) => setState(() => _category = cat),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.attach_file, size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      const Icon(Icons.image_outlined, size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      const Icon(Icons.location_on_outlined, size: 20, color: AppColors.textSecondary),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
                        onPressed: _publish,
                        child: const Text('Publish'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Recent Updates', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 8),
          ...feed.take(3).map(
                (post) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(post.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Text(post.category, style: const TextStyle(fontSize: 11)),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
