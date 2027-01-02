import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../auth/application/auth_providers.dart';
import '../../membership/presentation/payment_result_screen.dart';
import '../../payments/domain/payment_methods_models.dart';
import '../../payments/presentation/payment_methods_screen.dart';
import '../domain/events_models.dart';
import 'ticket_confirmation_screen.dart';

/// Modern Editorial Glass **Event Details** screen featuring:
/// - Full-bleed rounded hero banner with bottom **blurred gradient fade scrim**
/// - Floating frosted Back, Bookmark & Share buttons
/// - Attendee avatar stack (`+N Going`) + `Invite` (opens Share with Friends glass sheet)
/// - Live seat counter + Quantity stepper (`1–5 tickets`)
/// - Sticky bottom Pure Liquid Glass `BUY TICKET` / `RESERVE FREE PASS` bar
class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  int _qty = 1;

  void _openShareSheet(EventItem ev) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.42 : 0.16),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: GlassContainer(
          borderRadius: 30,
          blurSigma: 26,
          boxShadow: const [],
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.56)
              : Colors.white.withValues(alpha: 0.62),
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.90),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Share with Friends',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Invite your founder circle — share code DEMO15 for 15% OFF!',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _ShareOption(
                          icon: Icons.link_rounded,
                          label: 'Copy Link',
                          color: const Color(0xFF7C3AED),
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: '${ev.title} · ${ev.venue} — https://sprintx.dev/events/${ev.id}',
                              ),
                            );
                            Navigator.of(ctx).pop();
                            showSprintXSnack(context, 'Event invite link copied!');
                          },
                        ),
                        _ShareOption(
                          icon: Icons.chat_rounded,
                          label: 'WhatsApp',
                          color: const Color(0xFF16A34A),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            showSprintXSnack(context, 'WhatsApp invite link ready to share!');
                          },
                        ),
                        _ShareOption(
                          icon: Icons.alternate_email_rounded,
                          label: 'Message',
                          color: const Color(0xFF2563EB),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            showSprintXSnack(context, 'Invite copied for direct message!');
                          },
                        ),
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
  }

  void _handleProceed(EventItem ev) {
    final notifier = ref.read(eventsProvider.notifier);
    final hold = notifier.holdSeats(ev.id, _qty);
    if (hold == null) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.error,
        title: 'Insufficient Seats',
        message: 'Only ${ev.availableSeats} seat(s) left for this event.',
      );
      return;
    }

    if (ev.isFree) {
      final tkt = notifier.confirmTicket(
        hold: hold,
        totalPaidInr: 0,
        discountInr: 0,
        gstInr: 0,
        paymentMethod: 'Free RSVP',
      );
      showSprintXSnack(context, 'Free pass confirmed! QR: ${tkt.ticketCode}');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TicketConfirmationScreen(ticket: tkt),
        ),
      );
    } else {
      final draftEmail = ref.read(onboardingDraftProvider).email;
      final isCohort = ev.bookingKind.toUpperCase() == 'COHORT';
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (payCtx) => PaymentMethodsScreen(
            intent: PaymentIntent(
              purpose: isCohort ? PaymentPurpose.cohort : PaymentPurpose.event,
              title: ev.title,
              subtitle: '$_qty Ticket(s) · ${ev.city}',
              referenceId: hold.holdId,
              baseAmountInr: ev.priceInr * _qty,
              defaultEmail: draftEmail,
              holdExpiresAt: hold.expiresAt,
              promos: const [
                PaymentPromo(code: 'DEMO15', label: '15% OFF Demo Day', isPercent: true, value: 15),
                PaymentPromo(code: 'FEST200', label: '₹200 OFF Festive', isPercent: false, value: 200),
              ],
              onCancelOrExpire: () => notifier.releaseHold(hold.holdId),
              onConfirmCheckout: (res) async {
                final nav = Navigator.of(payCtx);
                if (res.outcome == PaymentOutcome.success) {
                  final created = notifier.confirmTicket(
                    hold: hold,
                    totalPaidInr: res.totalInr,
                    discountInr: res.discountInr,
                    gstInr: res.gstInr,
                    paymentMethod: res.paymentMethodLabel,
                    attendeeEmail: res.invoiceEmail,
                    promoCode: res.promoCode,
                  );
                  await nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => PaymentResultScreen(
                        outcome: PaymentOutcome.success,
                        planName: '${ev.title} (${hold.qty} Ticket)',
                        amountInr: res.totalInr,
                        paymentMethod: res.paymentMethodLabel,
                        isAutoPay: false,
                        latencySeconds: res.latencySeconds,
                      ),
                    ),
                  );
                  nav.pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => TicketConfirmationScreen(ticket: created),
                    ),
                  );
                } else if (res.outcome == PaymentOutcome.pending) {
                  await nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => PaymentResultScreen(
                        outcome: PaymentOutcome.pending,
                        planName: '${ev.title} (${hold.qty} Ticket)',
                        amountInr: res.totalInr,
                        paymentMethod: res.paymentMethodLabel,
                        isAutoPay: false,
                      ),
                    ),
                  );
                } else {
                  notifier.releaseHold(hold.holdId);
                  await nav.pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => PaymentResultScreen(
                        outcome: PaymentOutcome.failed,
                        planName: '${ev.title} (${hold.qty} Ticket)',
                        amountInr: res.totalInr,
                        paymentMethod: res.paymentMethodLabel,
                        isAutoPay: false,
                        failureReason:
                            'Payment declined — held seats have been released safely.',
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(eventsProvider);
    final ev = state.events.firstWhere(
      (e) => e.id == widget.eventId,
      orElse: () => state.events.first,
    );
    final saved = state.savedIds.contains(ev.id);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final totalPreview = ev.priceInr * _qty;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                // Full-bleed Editorial Hero Image with bottom fade scrim
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 310,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          ev.bannerAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [ev.accentColor, const Color(0xFF1E1B4B)],
                              ),
                            ),
                          ),
                        ),
                        // Editorial bottom blurred fade scrim
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.30),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.55),
                                (isDark ? const Color(0xFF0A0A14) : const Color(0xFFECEBFF))
                                    .withValues(alpha: 0.96),
                              ],
                              stops: const [0.0, 0.32, 0.72, 1.0],
                            ),
                          ),
                        ),
                        // Floating glass Back / Bookmark / Share
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Row(
                                children: [
                                  _CircleGlassAction(
                                    child: const BackButton(color: Colors.white),
                                  ),
                                  const Spacer(),
                                  _CircleGlassAction(
                                    child: IconButton(
                                      tooltip: saved ? 'Remove bookmark' : 'Save event',
                                      icon: Icon(
                                        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          ref.read(eventsProvider.notifier).toggleSaved(ev.id),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _CircleGlassAction(
                                    child: IconButton(
                                      tooltip: 'Share event',
                                      icon: const Icon(Icons.share_rounded, color: Colors.white, size: 19),
                                      onPressed: () => _openShareSheet(ev),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Floating Title + Tags over scrim
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 18,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: ev.accentColor,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      ev.isFree ? 'FREE PASS' : '₹${ev.priceInr} · ONE-TIME',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  for (final tag in ev.tags.take(2))
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.24),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        tag,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ev.title,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  height: 1.18,
                                  color: titleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Attendee Avatar Stack + Invite pill
                        GlassContainer(
                          borderRadius: 22,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 66,
                                height: 30,
                                child: Stack(
                                  children: const [
                                    Positioned(
                                      left: 0,
                                      child: SprintXAvatar(
                                        name: 'Arjun',
                                        role: 'Founder',
                                        avatarKey: 'founder_m',
                                        radius: 14,
                                        borderColor: Colors.white,
                                        borderWidth: 1.5,
                                      ),
                                    ),
                                    Positioned(
                                      left: 18,
                                      child: SprintXAvatar(
                                        name: 'Meera',
                                        role: 'Investor',
                                        avatarKey: 'mentor_f',
                                        radius: 14,
                                        borderColor: Colors.white,
                                        borderWidth: 1.5,
                                      ),
                                    ),
                                    Positioned(
                                      left: 36,
                                      child: SprintXAvatar(
                                        name: 'Rohan',
                                        role: 'Mentor',
                                        avatarKey: 'mentor_m',
                                        radius: 14,
                                        borderColor: Colors.white,
                                        borderWidth: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '+${ev.attendeeCount} Going',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: ev.accentColor,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 34,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ev.accentColor,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(74, 34),
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: () => _openShareSheet(ev),
                                  child: const Text('Invite', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Date, Venue & Organizer info
                        GlassContainer(
                          borderRadius: 22,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              _InfoLine(
                                icon: Icons.calendar_month_rounded,
                                color: ev.accentColor,
                                title: ev.dateLine,
                                subtitle: 'Doors open 30 mins early · QR check-in',
                              ),
                              const Divider(height: 20),
                              _InfoLine(
                                icon: Icons.location_on_rounded,
                                color: const Color(0xFF0EA5E9),
                                title: ev.venue,
                                subtitle: '${ev.city} · Tap to copy venue address',
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: ev.venue));
                                  showSprintXSnack(context, 'Venue address copied!');
                                },
                              ),
                              const Divider(height: 20),
                              _InfoLine(
                                icon: Icons.verified_rounded,
                                color: const Color(0xFF10B981),
                                title: ev.organizer,
                                subtitle: ev.organizerRole,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Ticket Quantity & Live Seats Counter
                        GlassContainer(
                          borderRadius: 22,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Select Tickets',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: titleColor,
                                      ),
                                    ),
                                    Text(
                                      '${ev.availableSeats} of ${ev.totalSeats} seats left · Max 5',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: ev.availableSeats < 15
                                            ? const Color(0xFFDC2626)
                                            : const Color(0xFF059669),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                                icon: const Icon(Icons.remove_circle_outline_rounded),
                              ),
                              Text(
                                '$_qty',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                              IconButton(
                                onPressed: _qty < 5 && _qty < ev.availableSeats
                                    ? () => setState(() => _qty++)
                                    : null,
                                icon: const Icon(Icons.add_circle_outline_rounded),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // About Event
                        GlassContainer(
                          borderRadius: 22,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'About Event',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ev.about,
                                style: TextStyle(fontSize: 13.5, height: 1.48, color: subColor),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                '• Instant opaque QR ticket generated upon confirmation.\n'
                                '• If payment fails or times out (10 min), held seats auto-release.\n'
                                '• One-time payment only — NO AutoPay.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.45,
                                  color: Color(0xFF059669),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Sticky Pure Liquid Glass bottom CTA
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: GlassContainer(
                  borderRadius: 24,
                  blurSigma: 26,
                  boxShadow: const [],
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  tintColor: isDark
                      ? const Color(0xFF0B0B16).withValues(alpha: 0.72)
                      : Colors.white.withValues(alpha: 0.80),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ev.isFree ? 'Free Entry' : '₹$totalPreview',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                            ),
                          ),
                          Text(
                            ev.isFree ? '$_qty Free Pass(es)' : '$_qty Ticket(s) + GST · One-Time',
                            style: TextStyle(fontSize: 10.5, color: subColor),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ev.accentColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(120, 48),
                            ),
                            onPressed: ev.canBook ? () => _handleProceed(ev) : null,
                            child: Text(
                              ev.isCancelled
                                  ? 'Event Cancelled'
                                  : (ev.isClosed
                                      ? 'Bookings Closed'
                                      : (ev.availableSeats == 0
                                          ? 'Sold Out'
                                          : (ev.isFree ? 'RESERVE FREE PASS →' : 'BUY TICKET →'))),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleGlassAction extends StatelessWidget {
  const _CircleGlassAction({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      blurSigma: 18,
      boxShadow: const [],
      tintColor: Colors.black.withValues(alpha: 0.34),
      borderColor: Colors.white.withValues(alpha: 0.38),
      child: SizedBox(width: 42, height: 42, child: child),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareOption extends StatelessWidget {
  const _ShareOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
