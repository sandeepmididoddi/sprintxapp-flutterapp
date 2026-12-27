import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../application/comm_providers.dart';

/// Screen ID: `COM-MOB-001` — Pure Liquid Glassmorphism Notifications
/// Supports Light & Dark themes, all SprintX presets/fonts, and realtime WS push
/// (drop-in ready for AWS API Gateway WebSocket / GCP Cloud Run WebSocket + FCM).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(commProvider);
    final notifier = ref.read(commProvider.notifier);
    final settings = ref.watch(appSettingsProvider);
    final items = state.visibleNotifications;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final secondaryText = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final canvasBase = isDark ? settings.preset.darkCanvas : const Color(0xFFF3F4FA);
    final glassTint = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.56);
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : scheme.primary.withValues(alpha: 0.18);

    final tabs = [
      ('All', state.unreadCountFor(null)),
      ('Mentions', state.unreadCountFor('MENTION')),
      ('Replies', state.unreadCountFor('REPLY')),
    ];

    return Scaffold(
      backgroundColor: canvasBase,
      body: Stack(
        children: [
          // Luminous ambient mesh backdrop for genuine frosted Liquid Glass refraction
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.85, -0.45),
                    radius: 1.05,
                    colors: [
                      scheme.primary.withValues(alpha: isDark ? 0.24 : 0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.92, 0.55),
                    radius: 1.0,
                    colors: [
                      scheme.secondary.withValues(alpha: isDark ? 0.20 : 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Header bar with Live WS status pill + Mark all read glass icon
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
                  child: Row(
                    children: [
                      GlassContainer(
                        borderRadius: 22,
                        blurSigma: 18,
                        boxShadow: const [],
                        tintColor: glassTint,
                        borderColor: glassBorder,
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                            color: primaryText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Notifications',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: primaryText,
                          ),
                        ),
                      ),
                      // Realtime Cloud Sync badge
                      GlassContainer(
                        borderRadius: 20,
                        blurSigma: 16,
                        boxShadow: const [],
                        tintColor: (state.realtimeConnected
                                ? const Color(0xFF16A34A)
                                : scheme.primary)
                            .withValues(alpha: isDark ? 0.20 : 0.12),
                        borderColor: (state.realtimeConnected
                                ? const Color(0xFF4ADE80)
                                : scheme.primary)
                            .withValues(alpha: 0.40),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: state.realtimeConnected
                                    ? const Color(0xFF22C55E)
                                    : scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              state.realtimeConnected ? 'Live' : 'Sync',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassContainer(
                        borderRadius: 22,
                        blurSigma: 18,
                        boxShadow: const [],
                        tintColor: glassTint,
                        borderColor: glassBorder,
                        child: IconButton(
                          tooltip: 'Mark all read',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            notifier.markAllRead();
                          },
                          icon: Icon(Icons.done_all_rounded, size: 19, color: primaryText),
                        ),
                      ),
                    ],
                  ),
                ),
                // Pure Liquid Glass Capsule Filter Tabs
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                  child: GlassContainer(
                    borderRadius: 26,
                    blurSigma: 22,
                    boxShadow: const [],
                    tintColor: glassTint,
                    borderColor: glassBorder,
                    padding: const EdgeInsets.all(5),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Row(
                        children: tabs.asMap().entries.map((entry) {
                          final active = state.selectedTab == entry.key;
                          final (label, count) = entry.value;
                          return Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.selectTab(entry.key);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: active ? scheme.primary : Colors.transparent,
                                ),
                                child: Text(
                                  '$label ($count)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: active ? Colors.white : primaryText,
                                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
                // Pure Liquid Glass Notifications List
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: GlassContainer(
                            borderRadius: 22,
                            blurSigma: 18,
                            boxShadow: const [],
                            tintColor: glassTint,
                            borderColor: glassBorder,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                            child: Text(
                              'No notifications here.',
                              style: TextStyle(color: secondaryText, fontWeight: FontWeight.w600),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                          itemCount: items.length,
                          itemBuilder: (context, i) {
                            final n = items[i];
                            final unreadTint = n.isRead
                                ? glassTint
                                : scheme.primary.withValues(alpha: isDark ? 0.16 : 0.10);
                            final unreadBorder = n.isRead
                                ? glassBorder
                                : scheme.primary.withValues(alpha: isDark ? 0.45 : 0.36);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Dismissible(
                                key: ValueKey(n.id),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) => notifier.archive(n.id),
                                background: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: Container(
                                    color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.symmetric(horizontal: 22),
                                    child: const Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.archive_outlined, color: Colors.white),
                                        SizedBox(height: 2),
                                        Text(
                                          'Archive',
                                          style: TextStyle(color: Colors.white, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                child: GlassContainer(
                                  borderRadius: 22,
                                  blurSigma: 22,
                                  boxShadow: const [],
                                  tintColor: unreadTint,
                                  borderColor: unreadBorder,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(22),
                                      onTap: () => notifier.markRead(n.id),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (n.isSystemIcon)
                                              Container(
                                                width: 42,
                                                height: 42,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: scheme.primary.withValues(alpha: 0.20),
                                                  border: Border.all(
                                                    color: scheme.primary.withValues(alpha: 0.40),
                                                  ),
                                                ),
                                                child: Icon(
                                                  Icons.bolt_rounded,
                                                  color: isDark ? Colors.white : scheme.primary,
                                                  size: 22,
                                                ),
                                              )
                                            else
                                              SprintXAvatar(
                                                name: n.title,
                                                role: n.category == 'REPLY' ? 'Mentor' : 'Founder',
                                                radius: 21,
                                                borderColor: n.isRead
                                                    ? Colors.white.withValues(alpha: 0.5)
                                                    : scheme.primary,
                                                borderWidth: 1.6,
                                              ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  RichText(
                                                    text: TextSpan(
                                                      style: TextStyle(
                                                        color: primaryText,
                                                        fontSize: 13.5,
                                                        height: 1.35,
                                                      ),
                                                      children: [
                                                        TextSpan(
                                                          text: '${n.title} ',
                                                          style: const TextStyle(
                                                            fontWeight: FontWeight.w800,
                                                          ),
                                                        ),
                                                        TextSpan(
                                                          text: n.body,
                                                          style: TextStyle(
                                                            color: isDark
                                                                ? Colors.white.withValues(
                                                                    alpha: 0.86)
                                                                : const Color(0xFF1E293B),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (n.attachmentLabel != null) ...[
                                                    const SizedBox(height: 8),
                                                    GlassContainer(
                                                      borderRadius: 12,
                                                      blurSigma: 12,
                                                      boxShadow: const [],
                                                      tintColor: isDark
                                                          ? Colors.white.withValues(alpha: 0.08)
                                                          : Colors.white.withValues(alpha: 0.65),
                                                      borderColor: glassBorder,
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 6,
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            Icons.picture_as_pdf_outlined,
                                                            size: 16,
                                                            color: scheme.primary,
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Text(
                                                            n.attachmentLabel!,
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight: FontWeight.w600,
                                                              color: primaryText,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                  if (n.hasAcceptDecline) ...[
                                                    const SizedBox(height: 10),
                                                    if (n.actionResponse != null)
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 4,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: const Color(0xFF16A34A)
                                                              .withValues(alpha: 0.16),
                                                          borderRadius: BorderRadius.circular(12),
                                                          border: Border.all(
                                                            color: const Color(0xFF22C55E)
                                                                .withValues(alpha: 0.45),
                                                          ),
                                                        ),
                                                        child: Text(
                                                          'Marked ${n.actionResponse}',
                                                          style: const TextStyle(
                                                            fontSize: 11.5,
                                                            fontWeight: FontWeight.w700,
                                                            color: Color(0xFF16A34A),
                                                          ),
                                                        ),
                                                      )
                                                    else
                                                      Row(
                                                        children: [
                                                          ElevatedButton(
                                                            style: ElevatedButton.styleFrom(
                                                              backgroundColor: scheme.primary,
                                                              foregroundColor: Colors.white,
                                                              minimumSize: const Size(86, 34),
                                                              shape: RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius.circular(18),
                                                              ),
                                                            ),
                                                            onPressed: () =>
                                                                notifier.respondToRequest(
                                                              n.id,
                                                              'Accepted',
                                                            ),
                                                            child: const Text(
                                                              'Accept',
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                fontWeight: FontWeight.w700,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 8),
                                                          OutlinedButton(
                                                            style: OutlinedButton.styleFrom(
                                                              foregroundColor: primaryText,
                                                              side: BorderSide(color: glassBorder),
                                                              minimumSize: const Size(86, 34),
                                                              shape: RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius.circular(18),
                                                              ),
                                                            ),
                                                            onPressed: () =>
                                                                notifier.respondToRequest(
                                                              n.id,
                                                              'Declined',
                                                            ),
                                                            child: const Text(
                                                              'Decline',
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                fontWeight: FontWeight.w600,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  n.timeAgo,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: secondaryText,
                                                  ),
                                                ),
                                                if (!n.isRead) ...[
                                                  const SizedBox(height: 6),
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: scheme.primary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
