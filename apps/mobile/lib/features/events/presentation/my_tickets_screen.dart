import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_dialogs.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../domain/events_models.dart';
import 'ticket_confirmation_screen.dart';

/// Modern Dark/Light Liquid Glass **My Tickets & Passes** boarding-pass showcase:
/// - `Upcoming | Past | Cancelled` live filter tabs with counts
/// - Perforated ticket card with glow rim, crisp framed QR (`ticket.qrPayload` — scannable by ANY device!)
/// - BookMyShow-style cancellation dialog (`>24h`: 50% base refund, `≤24h`: ₹0, instant slot release)
class MyTicketsScreen extends ConsumerStatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  ConsumerState<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends ConsumerState<MyTicketsScreen> {
  int _selectedTab = 0; // 0: Upcoming, 1: Past, 2: Cancelled

  bool _isPastTicket(EventTicketRecord t, EventItem? ev, DateTime now) {
    final start = t.eventStartsAt ?? ev?.startsAt;
    if (start == null) return false;
    return start.isBefore(now);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final primaryText = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subText = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final eventsState = ref.watch(eventsProvider);
    final now = DateTime.now();

    final upcoming = <EventTicketRecord>[];
    final past = <EventTicketRecord>[];
    final cancelled = <EventTicketRecord>[];

    for (final t in eventsState.tickets) {
      final ev = eventsState.events.where((e) => e.id == t.eventId).firstOrNull;
      if (t.isCancelledOrRefunded) {
        cancelled.add(t);
      } else if (_isPastTicket(t, ev, now) || t.status == 'CHECKED_IN') {
        past.add(t);
      } else {
        upcoming.add(t);
      }
    }

    final visible = switch (_selectedTab) {
      1 => past,
      2 => cancelled,
      _ => upcoming,
    };

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Liquid Glass Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 18,
                      boxShadow: const [],
                      tintColor: isDark
                          ? Colors.white.withValues(alpha: 0.09)
                          : Colors.white.withValues(alpha: 0.62),
                      borderColor: isDark
                          ? Colors.white.withValues(alpha: 0.24)
                          : Colors.white.withValues(alpha: 0.92),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: BackButton(color: primaryText),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Tickets & Passes',
                            style: TextStyle(
                              fontSize: 20.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: primaryText,
                            ),
                          ),
                          Text(
                            '${eventsState.tickets.length} pass(es) · Any camera scanner supported',
                            style: TextStyle(fontSize: 11.8, color: subText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Upcoming | Past | Cancelled filter bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: GlassContainer(
                  borderRadius: 18,
                  blurSigma: 12,
                  boxShadow: const [],
                  tintColor: isDark
                      ? const Color(0xFF100E20).withValues(alpha: 0.68)
                      : Colors.white.withValues(alpha: 0.72),
                  borderColor: isDark
                      ? Colors.white.withValues(alpha: 0.16)
                      : Colors.white.withValues(alpha: 0.92),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'Upcoming',
                        count: upcoming.length,
                        selected: _selectedTab == 0,
                        accent: primary,
                        isDark: isDark,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                      _FilterPill(
                        label: 'Past',
                        count: past.length,
                        selected: _selectedTab == 1,
                        accent: const Color(0xFF0EA5E9),
                        isDark: isDark,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                      _FilterPill(
                        label: 'Cancelled',
                        count: cancelled.length,
                        selected: _selectedTab == 2,
                        accent: const Color(0xFFF59E0B),
                        isDark: isDark,
                        onTap: () => setState(() => _selectedTab = 2),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: GlassContainer(
                          margin: const EdgeInsets.all(24),
                          borderRadius: 26,
                          blurSigma: 18,
                          boxShadow: const [],
                          tintColor: isDark
                              ? const Color(0xFF100E20).withValues(alpha: 0.68)
                              : Colors.white.withValues(alpha: 0.78),
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: primary.withValues(alpha: 0.16),
                                ),
                                child: Icon(
                                  Icons.confirmation_number_outlined,
                                  size: 30,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _selectedTab == 0
                                    ? 'No Upcoming Passes'
                                    : (_selectedTab == 1
                                        ? 'No Past Passes'
                                        : 'No Cancelled Passes'),
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _selectedTab == 0
                                    ? 'Reserve a Free or Paid SprintX event — your scannable QR pass appears right here immediately.'
                                    : 'Your event history and refund statuses stay tracked here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: subText),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
                        itemCount: visible.length,
                        itemBuilder: (context, i) {
                          final t = visible[i];
                          final ev = eventsState.events
                              .where((e) => e.id == t.eventId)
                              .firstOrNull;
                          return _BoardingPassCard(ticket: t, event: ev);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.accent,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.36),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? Colors.white
                      : (isDark ? Colors.white70 : const Color(0xFF475569)),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.24)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.06)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? Colors.white
                        : (isDark ? Colors.white70 : const Color(0xFF334155)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardingPassCard extends ConsumerWidget {
  const _BoardingPassCard({required this.ticket, this.event});

  final EventTicketRecord ticket;
  final EventItem? event;

  String _countdownLabel() {
    final start = ticket.eventStartsAt ?? event?.startsAt;
    if (ticket.isCancelledOrRefunded) {
      if (ticket.refundAmountInr > 0) {
        return '₹${ticket.refundAmountInr} (${ticket.refundPct}%) refund';
      }
      return 'No refund';
    }
    if (ticket.status == 'CHECKED_IN') return 'Attended';
    if (start == null) return 'Scheduled';
    final diff = start.difference(DateTime.now());
    if (diff.isNegative) return 'Past event';
    if (diff.inMinutes <= 60) return 'Starts in ${diff.inMinutes}m!';
    if (diff.inHours < 24) return 'In ${diff.inHours}h';
    return 'In ${diff.inDays}d';
  }

  String _statusBadgeLabel() {
    return switch (ticket.status) {
      'VALID' => 'VALID',
      'CHECKED_IN' => 'ATTENDED',
      'REFUND_50' => '50% REFUND',
      'REFUND_100' => '100% REFUND',
      'REFUNDED' => 'REFUNDED',
      _ => 'CANCELLED',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final primaryText = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subText = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final isValid = ticket.status == 'VALID';
    final isCheckedIn = ticket.status == 'CHECKED_IN';
    final isRefund = ticket.status == 'REFUND_50' ||
        ticket.status == 'REFUND_100' ||
        ticket.status == 'REFUNDED';

    final statusColor = isValid
        ? const Color(0xFF10B981)
        : (isCheckedIn
            ? const Color(0xFF0EA5E9)
            : (isRefund ? const Color(0xFFF59E0B) : const Color(0xFFEF4444)));

    return GlassContainer(
      margin: const EdgeInsets.only(bottom: 18),
      borderRadius: 28,
      blurSigma: 14,
      boxShadow: [
        BoxShadow(
          color: statusColor.withValues(alpha: isDark ? 0.20 : 0.10),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
      tintColor: isDark
          ? const Color(0xFF100E20).withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.86),
      borderColor: statusColor.withValues(alpha: isDark ? 0.48 : 0.36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Cover Header
          SizedBox(
            height: 98,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
                  child: Image.asset(
                    ticket.bannerAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primary, const Color(0xFF0EA5E9)],
                        ),
                      ),
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.18),
                          Colors.black.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 14,
                  right: 14,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
                        ),
                        child: Text(
                          _countdownLabel(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: statusColor.withValues(alpha: 0.45),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Text(
                          _statusBadgeLabel(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Text(
                    ticket.eventTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Meta Info
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 13.5, color: primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ticket.dateLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primaryText),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 14.5, color: primary),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        ticket.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: subText),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${ticket.qty} Seat(s) · ${ticket.totalPaidInr == 0 ? "Free Pass" : "₹${ticket.totalPaidInr} Paid (One-Time)"}',
                  style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700, color: subText),
                ),
              ],
            ),
          ),

          // Perforated Boarding-Pass Divider
          const _TicketNotchDivider(),

          // Crisp Framed Scannable QR Code + Copy Code Pill + Single-Line Buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.40),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.14),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: ticket.qrPayload,
                    version: QrVersions.auto,
                    size: 144,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF0F172A),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: 'SprintX Pass: ${ticket.eventTitle} · ${ticket.ticketCode}\n${ticket.qrPayload}',
                      ),
                    );
                    showSprintXSnack(context, 'Pass code & verify link copied!');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.09)
                          : const Color(0xFF0F172A).withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ticket.ticketCode,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            letterSpacing: 1.0,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.copy_rounded, size: 13.5, color: subText),
                      ],
                    ),
                  ),
                ),
                if (ticket.cancellationReason != null && ticket.isCancelledOrRefunded) ...[
                  const SizedBox(height: 8),
                  Text(
                    ticket.cancellationReason!,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(80, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TicketConfirmationScreen(
                                ticket: ticket,
                                showMyTicketsShortcut: false,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.receipt_long_rounded, size: 16),
                          label: const Text(
                            'Map & Invoice',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    if (isValid) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(70, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              foregroundColor: const Color(0xFFEF4444),
                              side: BorderSide(
                                color: const Color(0xFFEF4444).withValues(alpha: 0.65),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              final preview = computeUserCancelPreview(ticket, event);
                              final accent = preview.refundPct > 0
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFEF4444);
                              showGlassConfirmDialog(
                                context,
                                title: preview.headline,
                                icon: preview.refundPct > 0
                                    ? Icons.percent_rounded
                                    : Icons.warning_amber_rounded,
                                accentColor: accent,
                                body: Text(
                                  preview.detail,
                                  style: const TextStyle(fontSize: 13, height: 1.4),
                                ),
                                cancelLabel: 'Keep Pass',
                                confirmLabel: preview.refundPct > 0
                                    ? 'Cancel · 50% Refund'
                                    : 'Cancel · Release',
                                onConfirm: () {
                                  final result = ref
                                      .read(eventsProvider.notifier)
                                      .cancelTicket(ticket.ticketCode);
                                  if (result == null) return;
                                  final msg = result.refundPct > 0
                                      ? 'Cancelled. ₹${result.refundAmountInr} (50% base) refund initiated & seats released!'
                                      : (result.isFree
                                          ? 'Free pass cancelled & seats released!'
                                          : 'Cancelled (≤24h: No refund). Seats released immediately!');
                                  showSprintXSnack(context, msg);
                                },
                              );
                            },
                            icon: const Icon(Icons.cancel_outlined, size: 15),
                            label: const Text(
                              'Cancel',
                              maxLines: 1,
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketNotchDivider extends StatelessWidget {
  const _TicketNotchDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dashColor = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : Colors.black.withValues(alpha: 0.14);
    final notchColor = isDark
        ? const Color(0xFF0A0918)
        : const Color(0xFFEDE9FE);

    return SizedBox(
      height: 22,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LayoutBuilder(
              builder: (_, box) {
                final count = (box.maxWidth / 10).floor();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    count,
                    (_) => Container(width: 5, height: 1.5, color: dashColor),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(shape: BoxShape.circle, color: notchColor),
            ),
          ),
          Positioned(
            right: -11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(shape: BoxShape.circle, color: notchColor),
            ),
          ),
        ],
      ),
    );
  }
}
