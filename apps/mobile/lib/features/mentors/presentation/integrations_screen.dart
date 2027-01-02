import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../domain/mentor_models.dart';
import 'my_schedule_screen.dart';

/// Connected Apps List UI (Reference #1: Google Calendar, Google Meet, Notion)
/// styled with SprintX Pure Liquid Glassmorphism.
class IntegrationsScreen extends ConsumerWidget {
  const IntegrationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mentorsProvider);
    final notifier = ref.read(mentorsProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final gcal = state.apps.firstWhere((a) => a.id == 'google_calendar');
    final gmeet = state.apps.firstWhere((a) => a.id == 'google_meet');
    final notion = state.apps.firstWhere((a) => a.id == 'notion');
    final nextBooking = state.bookings.where((b) => b.statusLabel == 'CONFIRMED').firstOrNull;

    return Scaffold(
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Apps List',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          Text(
                            'Google Meet, Calendar & Notion',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Text(
                        'Preview Mode',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    // Bento row: large Google Calendar card (left) + Meet & Notion stacked (right)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: GlassContainer(
                            borderRadius: 24,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _AppIconBadge(
                                      icon: Icons.calendar_month_rounded,
                                      bgColor: const Color(0xFF3B82F6).withValues(alpha: 0.16),
                                      iconColor: const Color(0xFF2563EB),
                                      size: 46,
                                    ),
                                    Icon(
                                      gcal.status == IntegrationStatus.connected
                                          ? Icons.sync_rounded
                                          : Icons.link_off_rounded,
                                      size: 18,
                                      color: gcal.status == IntegrationStatus.connected
                                          ? const Color(0xFF10B981)
                                          : Colors.grey,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Google Calendar',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  gcal.lastSyncedLabel,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark ? Colors.white60 : Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Upcoming event',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white70 : Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.white.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.12)
                                          : Colors.black.withValues(alpha: 0.06),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nextBooking?.timeLabel ?? 'No upcoming slots',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isDark ? Colors.white60 : Colors.black54,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        nextBooking?.topic ?? 'Book a mentor session',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            nextBooking?.mentorName ?? 'SprintX',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const Icon(Icons.double_arrow_rounded, size: 16),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const MyScheduleScreen(),
                                      ),
                                    ),
                                    icon: const Icon(Icons.event_available_rounded, size: 16),
                                    label: const Text(
                                      'My Schedule',
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF4F6EF7),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 11),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: [
                              _CompactAppCard(
                                title: 'Google Meet',
                                app: gmeet,
                                icon: Icons.videocam_rounded,
                                iconBg: const Color(0xFF10B981).withValues(alpha: 0.16),
                                iconColor: const Color(0xFF059669),
                                primaryLabel: gmeet.status == IntegrationStatus.connected
                                    ? 'Connected'
                                    : 'Add',
                                isPrimarySolid: gmeet.status != IntegrationStatus.connected,
                                onTap: () => notifier.toggleAppConnection('google_meet'),
                              ),
                              const SizedBox(height: 12),
                              _CompactAppCard(
                                title: 'Notion',
                                app: notion,
                                icon: Icons.description_rounded,
                                iconBg: isDark
                                    ? Colors.white.withValues(alpha: 0.14)
                                    : Colors.black.withValues(alpha: 0.08),
                                iconColor: isDark ? Colors.white : Colors.black87,
                                primaryLabel: notion.status == IntegrationStatus.connected
                                    ? 'Review'
                                    : 'Connect',
                                isPrimarySolid: false,
                                onTap: () => notifier.toggleAppConnection('notion'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlassContainer(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.savings_outlined, color: Color(0xFF10B981), size: 20),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Pilot Free-Tier Cost Protection',
                                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  '₹0 Fixed',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF10B981),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Mentors connect their own Google accounts (1-on-1 Meet calls are free up to 24 hrs; group 3+ up to 60 min). Max 3 pilot bookings/user/day keeps Calendar & Notion within free quotas.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: isDark ? Colors.white70 : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactAppCard extends StatelessWidget {
  const _CompactAppCard({
    required this.title,
    required this.app,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.primaryLabel,
    required this.isPrimarySolid,
    required this.onTap,
  });

  final String title;
  final ConnectedAppState app;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String primaryLabel;
  final bool isPrimarySolid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final connected = app.status == IntegrationStatus.connected;

    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AppIconBadge(icon: icon, bgColor: iconBg, iconColor: iconColor, size: 42),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            connected ? 'Connected' : 'Not connected',
            style: TextStyle(
              fontSize: 11.5,
              color: connected
                  ? const Color(0xFF10B981)
                  : (isDark ? Colors.white60 : Colors.black54),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: isPrimarySolid
                ? ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F6EF7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      primaryLabel,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  )
                : OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      primaryLabel,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AppIconBadge extends StatelessWidget {
  const _AppIconBadge({
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.size,
  });

  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: iconColor, size: size * 0.52),
    );
  }
}
