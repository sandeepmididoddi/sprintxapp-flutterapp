import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../comm/presentation/chat_screen.dart';
import 'community_placeholder_screen.dart';

/// 4th bottom-nav tab renamed to `NC` (moved Communities completely here from Hubs tab!).
class NcScreen extends ConsumerWidget {
  const NcScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ecosystemProvider);
    final notifier = ref.read(ecosystemProvider.notifier);
    final q = state.query.trim().toLowerCase();
    final primary = Theme.of(context).colorScheme.primary;

    final communities = state.communities
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.transparent
          : null,
      appBar: AppBar(
        title: const Text('NC · Communities'),
        actions: [
          IconButton(
            tooltip: 'Messages',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ChatScreen()),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          TextField(
            onChanged: notifier.setQuery,
            decoration: const InputDecoration(
              hintText: 'Search communities...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          ...communities.map(
            (c) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: primary,
                  child: const Icon(Icons.groups_rounded, color: Colors.white),
                ),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(c.subtitle),
                trailing: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        c.requested ? AppColors.textSecondary : AppColors.accentGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(112, 36),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: c.requested ? null : () => notifier.requestJoin(c.id),
                  child: Text(
                    c.requested ? 'Requested' : '+ Request Join',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
