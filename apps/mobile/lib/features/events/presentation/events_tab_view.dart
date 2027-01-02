import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../domain/events_models.dart';
import 'event_detail_screen.dart';

/// Editorial Liquid Glass **Upcoming Events** showcase inspired by
/// full-bleed rounded photo cards with bottom frosted gradient fade scrims.
class EventsTabView extends ConsumerWidget {
  const EventsTabView({
    super.key,
    this.query = '',
    this.filter = 'All',
    this.sortMode = 'Upcoming',
    this.selectedDate,
  });

  final String query;
  final String filter;
  final String sortMode;
  final DateTime? selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(eventsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final q = query.trim().toLowerCase();

    final filtered = state.events.where((e) {
      final matchesFilter = switch (filter) {
        'Free' => e.isFree,
        'Paid' => !e.isFree,
        'Hyderabad' => e.city.toLowerCase() == 'hyderabad',
        'Bengaluru' => e.city.toLowerCase() == 'bengaluru',
        'Chennai' => e.city.toLowerCase() == 'chennai',
        _ => true,
      };
      final matchesQuery = q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q) ||
          e.city.toLowerCase().contains(q) ||
          e.tags.any((t) => t.toLowerCase().contains(q));
      final matchesDate = selectedDate == null ||
          (e.startsAt.toLocal().year == selectedDate!.year &&
              e.startsAt.toLocal().month == selectedDate!.month &&
              e.startsAt.toLocal().day == selectedDate!.day);
      return matchesFilter && matchesQuery && matchesDate;
    }).toList();

    if (sortMode == 'Free First') {
      filtered.sort((a, b) => a.priceInr.compareTo(b.priceInr));
    } else if (sortMode == 'Paid First') {
      filtered.sort((a, b) => b.priceInr.compareTo(a.priceInr));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Upcoming Events',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
            Text(
              '${filtered.length} event(s)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          GlassContainer(
            borderRadius: 22,
            blurSigma: 20,
            boxShadow: const [],
            padding: const EdgeInsets.all(24),
            child: const Center(child: Text('No events match this filter.')),
          )
        else
          for (final ev in filtered)
            _EditorialEventCard(
              event: ev,
              saved: state.savedIds.contains(ev.id),
              onToggleSave: () => ref.read(eventsProvider.notifier).toggleSaved(ev.id),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EventDetailScreen(eventId: ev.id),
                ),
              ),
            ),
        const SizedBox(height: 4),
        // Upgraded Invite your friends glass banner
        GlassContainer(
          borderRadius: 22,
          blurSigma: 22,
          boxShadow: const [],
          tintColor: const Color(0xFF06B6D4).withValues(alpha: isDark ? 0.16 : 0.12),
          borderColor: const Color(0xFF06B6D4).withValues(alpha: 0.34),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.card_giftcard_rounded, color: Color(0xFF7C3AED), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invite your friends',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: titleColor),
                    ),
                    Text(
                      'Share code DEMO15 for 15% off paid tickets!',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(78, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    Clipboard.setData(
                      const ClipboardData(
                        text: 'Join me at SprintX Events! Use DEMO15 for 15% OFF: https://sprintx.dev/events',
                      ),
                    );
                    showSprintXSnack(context, 'Invite link & DEMO15 copied!');
                  },
                  child: const Text('INVITE', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditorialEventCard extends StatelessWidget {
  const _EditorialEventCard({
    required this.event,
    required this.saved,
    required this.onToggleSave,
    required this.onTap,
  });

  final EventItem event;
  final bool saved;
  final VoidCallback onToggleSave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

    // Option 3: Luma / Airbnb Split Editorial Card
    // Top 158px untouched artwork + crisp adaptive Liquid Glass footer below.
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassContainer(
        borderRadius: 24,
        blurSigma: 10,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        tintColor: isDark
            ? const Color(0xFF100E1E).withValues(alpha: 0.74)
            : Colors.white.withValues(alpha: 0.80),
        borderColor: isDark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.94),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(23),
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top 158px: 100% untouched full-bleed banner artwork
                SizedBox(
                  height: 158,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      event.customCoverUrl != null && event.customCoverUrl!.trim().isNotEmpty
                          ? Image.network(
                              event.customCoverUrl!.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Image.asset(
                                event.bannerAsset,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Image.asset(
                              event.bannerAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [event.accentColor, const Color(0xFF0F172A)],
                                  ),
                                ),
                              ),
                            ),
                      // Whisper-light top edge tint only for date/bookmark clarity
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 56,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.18),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        right: 12,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    event.dayLabel,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      height: 1.0,
                                      color: event.accentColor,
                                    ),
                                  ),
                                  Text(
                                    event.monthLabel,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: event.accentColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: onToggleSave,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withValues(alpha: 0.40),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.42),
                                  ),
                                ),
                                child: Icon(
                                  saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom: Crisp adaptive Liquid Glass info footer (zero text over photo!)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 15.8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 13.5, color: subColor),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.venue,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: subColor, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          SizedBox(
                            width: 54,
                            height: 24,
                            child: Stack(
                              children: const [
                                Positioned(
                                  left: 0,
                                  child: SprintXAvatar(
                                    name: 'A',
                                    role: 'Founder',
                                    avatarKey: 'founder_m',
                                    radius: 11,
                                    borderColor: Colors.white,
                                    borderWidth: 1.2,
                                  ),
                                ),
                                Positioned(
                                  left: 14,
                                  child: SprintXAvatar(
                                    name: 'M',
                                    role: 'Investor',
                                    avatarKey: 'mentor_f',
                                    radius: 11,
                                    borderColor: Colors.white,
                                    borderWidth: 1.2,
                                  ),
                                ),
                                Positioned(
                                  left: 28,
                                  child: SprintXAvatar(
                                    name: 'R',
                                    role: 'Mentor',
                                    avatarKey: 'mentor_m',
                                    radius: 11,
                                    borderColor: Colors.white,
                                    borderWidth: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '+${event.attendeeCount} Registered',
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
                            decoration: BoxDecoration(
                              color: event.isCancelled
                                  ? const Color(0xFFDC2626)
                                  : (event.isClosed || event.isSoldOut
                                      ? const Color(0xFF64748B)
                                      : (event.isFree
                                          ? const Color(0xFF10B981)
                                          : Theme.of(context).colorScheme.primary)),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              event.isCancelled
                                  ? 'Cancelled'
                                  : (event.isClosed
                                      ? 'Closed'
                                      : (event.isSoldOut ? 'Sold Out' : event.formattedPrice)),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
