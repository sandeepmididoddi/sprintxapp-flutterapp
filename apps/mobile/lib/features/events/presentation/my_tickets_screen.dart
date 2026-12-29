import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_dialogs.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../domain/events_models.dart';
import 'ticket_confirmation_screen.dart';

/// Displays all confirmed & past Event QR Ticket Passes with real camera-scannable
/// opaque QR tokens (`SPX-TKT-...`, zero PII encoded).
class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final subText = isDark ? Colors.white70 : const Color(0xFF475569);
    final tickets = ref.watch(eventsProvider).tickets;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 22,
                      boxShadow: const [],
                      tintColor: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.34),
                      borderColor: isDark
                          ? Colors.white.withValues(alpha: 0.30)
                          : Colors.white.withValues(alpha: 0.85),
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
                              color: primaryText,
                            ),
                          ),
                          Text(
                            '${tickets.length} event pass(es) · Scan QR at check-in',
                            style: TextStyle(fontSize: 12, color: subText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: tickets.isEmpty
                    ? Center(
                        child: GlassContainer(
                          margin: const EdgeInsets.all(24),
                          borderRadius: 26,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.confirmation_number_outlined,
                                size: 46,
                                color: Color(0xFF7C3AED),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Tickets Yet',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Reserve a Free or Paid SprintX event pass — your opaque scannable QR ticket appears right here immediately!',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: subText),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        itemCount: tickets.length,
                        itemBuilder: (context, i) => _TicketPassCard(ticket: tickets[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketPassCard extends ConsumerWidget {
  const _TicketPassCard({required this.ticket});

  final EventTicketRecord ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final subText = isDark ? Colors.white70 : const Color(0xFF475569);
    final isValid = ticket.status == 'VALID';
    final statusColor = isValid ? const Color(0xFF10B981) : const Color(0xFFDC2626);

    return GlassContainer(
      margin: const EdgeInsets.only(bottom: 16),
      borderRadius: 26,
      blurSigma: 24,
      boxShadow: const [],
      tintColor: isDark
          ? const Color(0xFF0B0B16).withValues(alpha: 0.56)
          : Colors.white.withValues(alpha: 0.62),
      borderColor: statusColor.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top editorial cover slice
          SizedBox(
            height: 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                  child: Image.asset(
                    ticket.bannerAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF4C1D95), Color(0xFF0EA5E9)],
                        ),
                      ),
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.16),
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          ticket.eventTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          ticket.status,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Scannable QR Code + opaque ticket metadata
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                  ),
                  child: QrImageView(
                    data: ticket.ticketCode,
                    version: QrVersions.auto,
                    size: 164,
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
                Text(
                  ticket.ticketCode,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    letterSpacing: 1.1,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${ticket.qty} Seat(s) · ${ticket.totalPaidInr == 0 ? "Free Pass" : "₹${ticket.totalPaidInr} Paid (One-Time)"}',
                  style: TextStyle(fontSize: 12, color: subText, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF7C3AED)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(ticket.dateLine, style: TextStyle(fontSize: 12, color: subText)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 15, color: Color(0xFF7C3AED)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(ticket.venue, style: TextStyle(fontSize: 12, color: subText)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(80, 42),
                            backgroundColor: const Color(0xFF7C3AED),
                            foregroundColor: Colors.white,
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
                          label: const Text('Map & Invoice'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 42,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(44, 42)),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: 'SprintX Pass: ${ticket.eventTitle} · ${ticket.ticketCode}',
                            ),
                          );
                          showSprintXSnack(context, 'QR pass code copied!');
                        },
                        child: const Icon(Icons.copy_rounded, size: 16),
                      ),
                    ),
                    if (isValid) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(80, 42),
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFDC2626)),
                            ),
                            onPressed: () {
                              showGlassConfirmDialog(
                                context,
                                title: 'Cancel Pass?',
                                icon: Icons.priority_high_rounded,
                                accentColor: const Color(0xFFDC2626),
                                body: Text(
                                  ticket.totalPaidInr > 0
                                      ? 'Cancelling >24h before event start initiates a ₹${ticket.totalPaidInr} refund and releases ${ticket.qty} seat(s).'
                                      : 'Cancelling releases your ${ticket.qty} free seat(s) for other founders.',
                                ),
                                cancelLabel: 'Keep Pass',
                                confirmLabel: 'Cancel & Release',
                                onConfirm: () {
                                  ref.read(eventsProvider.notifier).cancelTicket(ticket.ticketCode);
                                  showSprintXSnack(
                                    context,
                                    ticket.totalPaidInr > 0
                                        ? 'Ticket cancelled. Refund initiated & seats released!'
                                        : 'Free pass cancelled & seats released!',
                                  );
                                },
                              );
                            },
                            icon: const Icon(Icons.cancel_outlined, size: 16),
                            label: const Text('Cancel'),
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
