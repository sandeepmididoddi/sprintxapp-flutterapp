import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../application/comm_providers.dart';

/// Screen ID: `COM-MOB-001` — Notifications matching Figma `screen_04.png` (`Pro Max - 16..18`).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(commProvider);
    final notifier = ref.read(commProvider.notifier);
    final items = state.visibleNotifications;

    final tabs = [
      ('All', state.unreadCountFor(null)),
      ('Mentions', state.unreadCountFor('MENTION')),
      ('Replies', state.unreadCountFor('REPLY')),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: tabs.asMap().entries.map((entry) {
                final active = state.selectedTab == entry.key;
                final (label, count) = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$label ($count)'),
                    selected: active,
                    selectedColor: AppColors.darkNav,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => notifier.selectTab(entry.key),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'No notifications here.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final n = items[i];
                      return Dismissible(
                        key: ValueKey(n.id),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => notifier.archive(n.id),
                        background: Container(
                          color: const Color(0xFF1E293B),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.archive_outlined, color: Colors.white),
                              Text('Archive', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                        child: Container(
                          color: n.isRead ? Colors.white : const Color(0xFFEFF6FF),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: InkWell(
                            onTap: () => notifier.markRead(n.id),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.lavenderWash,
                                  child: Text(
                                    n.title.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      color: AppColors.primaryBlue,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 13.5,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: '${n.title} ',
                                              style: const TextStyle(fontWeight: FontWeight.w700),
                                            ),
                                            TextSpan(text: n.body),
                                          ],
                                        ),
                                      ),
                                      if (n.attachmentLabel != null) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: AppColors.border),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.picture_as_pdf_outlined, size: 16),
                                              const SizedBox(width: 6),
                                              Text(
                                                n.attachmentLabel!,
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      if (n.hasAcceptDecline) ...[
                                        const SizedBox(height: 10),
                                        if (n.actionResponse != null)
                                          Text(
                                            'Marked ${n.actionResponse}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryBlue,
                                            ),
                                          )
                                        else
                                          Row(
                                            children: [
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  minimumSize: const Size(84, 34),
                                                ),
                                                onPressed: () =>
                                                    notifier.respondToRequest(n.id, 'Accepted'),
                                                child: const Text(
                                                  'Accept',
                                                  style: TextStyle(fontSize: 12),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              OutlinedButton(
                                                style: OutlinedButton.styleFrom(
                                                  minimumSize: const Size(84, 34),
                                                ),
                                                onPressed: () =>
                                                    notifier.respondToRequest(n.id, 'Declined'),
                                                child: const Text(
                                                  'Decline',
                                                  style: TextStyle(fontSize: 12),
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                                Text(
                                  n.timeAgo,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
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
