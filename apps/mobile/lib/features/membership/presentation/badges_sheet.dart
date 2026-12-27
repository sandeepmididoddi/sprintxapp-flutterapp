import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../application/membership_providers.dart';

Future<void> showBadgesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _BadgesSheet(),
  );
}

class _BadgesSheet extends ConsumerWidget {
  const _BadgesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(membershipProvider).allBadges;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: GlassContainer(
        borderRadius: 28,
        blurSigma: 24,
        boxShadow: const [],
        tintColor: isDark
            ? const Color(0xFF0C0C18).withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.94),
        borderColor: isDark
            ? Colors.white.withValues(alpha: 0.22)
            : const Color(0xFF7C3AED).withValues(alpha: 0.22),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'My Badges',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  ...badges.map(
                    (b) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: b.unlocked
                            ? const Color(0xFF7C3AED).withValues(alpha: 0.12)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.04)
                                : Colors.black.withValues(alpha: 0.03)),
                        border: Border.all(
                          color: b.unlocked
                              ? const Color(0xFF7C3AED).withValues(alpha: 0.45)
                              : Colors.grey.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            b.unlocked ? Icons.workspace_premium_rounded : Icons.lock_outline_rounded,
                            color: b.unlocked ? const Color(0xFF7C3AED) : Colors.grey,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: b.unlocked ? null : Colors.grey,
                                  ),
                                ),
                                Text(
                                  b.subtitle,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark ? Colors.white54 : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (b.unlocked)
                            const Icon(Icons.check_circle_rounded,
                                color: Color(0xFF16A34A), size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
