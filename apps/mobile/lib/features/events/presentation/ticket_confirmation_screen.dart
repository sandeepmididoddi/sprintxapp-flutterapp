import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../../core/widgets/sprintx_map_view.dart';
import '../application/ticket_invoice_pdf.dart';
import '../domain/events_models.dart';
import 'my_tickets_screen.dart';

/// Dedicated Pure Liquid Glass **Boarding-Pass QR Ticket + Live Venue Map + GST Invoice** screen.
/// Works dynamically for BOTH **`EVENT`** and **`COHORT`** bookings right after payment confirmation
/// (or when opening any pass from `My Tickets & Passes`).
///
/// Layout order matching user UX blueprint:
/// 1. High-contrast **Scannable QR Code** on top (`SPX-TKT-...`, zero PII encoded!)
/// 2. Perforated boarding-pass notch divider
/// 3. **Event / Cohort Title**, **Attendee Name & Email**, **Date & Time**, **Venue Details**
/// 4. **Embedded Live Map** (`SprintXMapView` — shared with `HubsScreen`, zero API key watermark!)
/// 5. **GST Invoice Summary** + **`Download PDF`** + **`Send Invoice Mail`** + **`Done`**
class TicketConfirmationScreen extends ConsumerStatefulWidget {
  const TicketConfirmationScreen({
    super.key,
    required this.ticket,
    this.showMyTicketsShortcut = true,
  });

  final EventTicketRecord ticket;
  final bool showMyTicketsShortcut;

  @override
  ConsumerState<TicketConfirmationScreen> createState() =>
      _TicketConfirmationScreenState();
}

class _TicketConfirmationScreenState
    extends ConsumerState<TicketConfirmationScreen> {
  late final TextEditingController _emailCtrl;
  bool _sendingMail = false;
  bool _downloadingPdf = false;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.ticket.attendeeEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _downloadPdf(EventTicketRecord ticket) async {
    if (_downloadingPdf) return;
    setState(() => _downloadingPdf = true);
    try {
      await TicketInvoicePdfService.shareOrDownload(ticket);
      if (!mounted) return;
      showSprintXSnack(context, 'PDF Invoice ready: ${ticket.ticketCode}');
    } catch (_) {
      if (!mounted) return;
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'PDF Preview Unavailable',
        message: 'Could not open PDF share sheet on this device.',
      );
    } finally {
      if (mounted) setState(() => _downloadingPdf = false);
    }
  }

  Future<void> _sendInvoiceMail(EventTicketRecord ticket) async {
    var target = _emailCtrl.text.trim();
    if (target.isEmpty || !target.contains('@')) {
      final entered = await _promptInvoiceEmail(context, target);
      if (entered == null || !entered.contains('@')) return;
      target = entered;
      _emailCtrl.text = entered;
    }

    setState(() => _sendingMail = true);
    final ok = await ref.read(eventsProvider.notifier).sendInvoiceEmail(
          ticketCode: ticket.ticketCode,
          email: target,
          attendeeName: ticket.attendeeName,
        );
    if (!mounted) return;
    setState(() => _sendingMail = false);

    if (ok) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.success,
        title: 'Invoice Emailed',
        message: 'Sent to $target (also logged in Admin Email Outbox).',
      );
    } else {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Queued Locally',
        message: 'Core API offline — retry Send Mail once connected.',
      );
    }
  }

  Future<String?> _promptInvoiceEmail(BuildContext context, String initial) {
    final ctrl = TextEditingController(text: initial);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.22),
      builder: (ctx) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassContainer(
            borderRadius: 26,
            blurSigma: 26,
            boxShadow: const [],
            padding: const EdgeInsets.all(20),
            tintColor: isDark
                ? const Color(0xFF0B0B16).withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.85),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Send Invoice to Email',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Enter the email address where you want your GST Invoice & QR pass sent.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'you@company.com',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                          child: const Text('Send'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final primary = Theme.of(context).colorScheme.primary;

    // Live-subscribe so WS status updates (e.g. Admin CHECKED_IN / REFUNDED) reflect instantaneously!
    final liveTicket = ref
            .watch(eventsProvider)
            .tickets
            .where((t) => t.ticketCode == widget.ticket.ticketCode)
            .firstOrNull ??
        widget.ticket;

    final isCohort = liveTicket.bookingKind.toUpperCase() == 'COHORT';
    final kindLabel = isCohort ? 'COHORT PASS' : 'EVENT PASS';
    final isValid = liveTicket.status == 'VALID';
    final isCheckedIn = liveTicket.status == 'CHECKED_IN';
    final isRefund = liveTicket.status == 'REFUND_50' ||
        liveTicket.status == 'REFUND_100' ||
        liveTicket.status == 'REFUNDED';
    final statusColor = isValid
        ? const Color(0xFF10B981)
        : (isCheckedIn
            ? const Color(0xFF0284C7)
            : (isRefund ? const Color(0xFFF59E0B) : const Color(0xFFDC2626)));

    final invNo = liveTicket.invoiceNumber.isNotEmpty
        ? liveTicket.invoiceNumber
        : 'INV-${isCohort ? 'CHT' : 'EVT'}-${liveTicket.bookedAt.year}-${liveTicket.ticketCode.split('-').last}';
    final baseInr = liveTicket.baseInr > 0
        ? liveTicket.baseInr
        : (liveTicket.totalPaidInr - liveTicket.gstInr + liveTicket.discountInr)
            .clamp(0, liveTicket.totalPaidInr + liveTicket.discountInr);
    final coords = LatLng(liveTicket.latitude, liveTicket.longitude);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Liquid Glass Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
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
                        child: BackButton(color: titleColor),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ticket & Invoice',
                            style: TextStyle(
                              fontSize: 18.5,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                            ),
                          ),
                          Text(
                            isCohort ? 'Confirmed Cohort Pass' : 'Confirmed Event Pass',
                            style: TextStyle(fontSize: 11.5, color: subColor),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: statusColor.withValues(alpha: 0.55)),
                      ),
                      child: Text(
                        liveTicket.status,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                  children: [
                    // Main Boarding-Pass Glass Card
                    GlassContainer(
                      borderRadius: 28,
                      blurSigma: 26,
                      boxShadow: const [],
                      tintColor: isDark
                          ? const Color(0xFF0B0B16).withValues(alpha: 0.58)
                          : Colors.white.withValues(alpha: 0.72),
                      borderColor: isDark
                          ? Colors.white.withValues(alpha: 0.28)
                          : Colors.white.withValues(alpha: 0.92),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. TOP QR HERO SECTION (High contrast white quiet-zone)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                            child: Column(
                              children: [
                                Wrap(
                                  spacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: primary.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        kindLabel,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: primary,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0EA5E9).withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'ONE-TIME · NO AUTOPAY',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0284C7),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.black.withValues(alpha: 0.08),
                                    ),
                                  ),
                                  child: QrImageView(
                                    data: liveTicket.qrPayload,
                                    version: QrVersions.auto,
                                    size: 184,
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
                                const SizedBox(height: 12),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: liveTicket.ticketCode),
                                    );
                                    showSprintXSnack(context, 'QR pass code copied!');
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.10)
                                          : const Color(0xFF0F172A).withValues(alpha: 0.06),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          liveTicket.ticketCode,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                            letterSpacing: 1.1,
                                            color: titleColor,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(Icons.copy_rounded, size: 14, color: subColor),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.verified_user_outlined,
                                      size: 13,
                                      color: Color(0xFF10B981),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Zero PII or payment data encoded inside QR',
                                      style: TextStyle(fontSize: 10.5, color: subColor),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // 2. PERFORATED BOARDING-PASS DIVIDER
                          const _PerforatedDivider(),

                          // 3. DYNAMIC EVENT / COHORT & ATTENDEE DETAILS
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  liveTicket.eventTitle,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                    color: titleColor,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _DetailGridRow(
                                  leftIcon: Icons.person_outline_rounded,
                                  leftLabel: 'Attendee',
                                  leftValue: liveTicket.attendeeName,
                                  rightIcon: Icons.confirmation_number_outlined,
                                  rightLabel: 'Seats',
                                  rightValue: '${liveTicket.qty} Pass(es)',
                                  titleColor: titleColor,
                                  subColor: subColor,
                                ),
                                const SizedBox(height: 12),
                                _DetailLine(
                                  icon: Icons.calendar_today_rounded,
                                  color: primary,
                                  label: 'Date & Time',
                                  value: liveTicket.dateLine,
                                  titleColor: titleColor,
                                  subColor: subColor,
                                ),
                                const SizedBox(height: 10),
                                _DetailLine(
                                  icon: Icons.location_on_rounded,
                                  color: const Color(0xFF0EA5E9),
                                  label: 'Venue',
                                  value: '${liveTicket.venue} (${liveTicket.city})',
                                  titleColor: titleColor,
                                  subColor: subColor,
                                ),
                                if (liveTicket.attendeeEmail.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  _DetailLine(
                                    icon: Icons.mail_outline_rounded,
                                    color: const Color(0xFF10B981),
                                    label: 'Invoice Email',
                                    value: liveTicket.attendeeEmail,
                                    titleColor: titleColor,
                                    subColor: subColor,
                                  ),
                                ],
                                const SizedBox(height: 14),

                                // 4. EMBEDDED LIVE VENUE MAP (Same shared SprintXMapView as Hubs!)
                                Row(
                                  children: [
                                    Icon(Icons.map_rounded, size: 16, color: primary),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Event Location Map',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: titleColor,
                                      ),
                                    ),
                                    const Spacer(),
                                    InkWell(
                                      onTap: () {
                                        final url =
                                            'https://maps.google.com/?q=${liveTicket.latitude},${liveTicket.longitude}';
                                        Clipboard.setData(ClipboardData(text: url));
                                        showSprintXSnack(context, 'Directions link copied!');
                                      },
                                      child: Row(
                                        children: [
                                          Icon(Icons.directions_rounded, size: 14, color: primary),
                                          const SizedBox(width: 3),
                                          Text(
                                            'Directions',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SprintXMapView(
                                  center: coords,
                                  zoom: 14.2,
                                  height: 158,
                                  borderRadius: 18,
                                  fallbackLabel: liveTicket.venue,
                                  markers: [
                                    Marker(
                                      point: coords,
                                      width: 150,
                                      height: 46,
                                      child: Center(
                                        child: SprintXMapPinTag(
                                          label: liveTicket.venue.split(',').first,
                                          accentColor: primary,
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
                    const SizedBox(height: 14),

                    // 5. GST INVOICE CARD
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 22,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(16),
                      tintColor: isDark
                          ? const Color(0xFF0B0B16).withValues(alpha: 0.56)
                          : Colors.white.withValues(alpha: 0.68),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.receipt_long_rounded,
                                  size: 18, color: Color(0xFF7C3AED)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'GST Tax Invoice',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                              Text(
                                invNo,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 18),
                          _invRow('Base (${liveTicket.qty} seat)', '₹$baseInr', subColor),
                          if (liveTicket.discountInr > 0)
                            _invRow('Promo Discount', '- ₹${liveTicket.discountInr}',
                                const Color(0xFF16A34A)),
                          _invRow('GST (18%)', '₹${liveTicket.gstInr}', subColor),
                          const Divider(height: 14),
                          _invRow(
                            'Total Paid (${liveTicket.paymentMethod})',
                            liveTicket.totalPaidInr == 0 ? 'Free' : '₹${liveTicket.totalPaidInr}',
                            titleColor,
                            bold: true,
                          ),
                          const SizedBox(height: 10),
                          if (liveTicket.invoiceEmailedAt != null)
                            Row(
                              children: [
                                const Icon(Icons.mark_email_read_rounded,
                                    size: 15, color: Color(0xFF10B981)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Invoice emailed to ${liveTicket.attendeeEmail.isNotEmpty ? liveTicket.attendeeEmail : 'your inbox'}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // PDF + Send Mail Actions
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(120, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed:
                                  _downloadingPdf ? null : () => _downloadPdf(liveTicket),
                              icon: _downloadingPdf
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                              label: const Text(
                                'Download PDF',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(120, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed:
                                  _sendingMail ? null : () => _sendInvoiceMail(liveTicket),
                              icon: _sendingMail
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.send_rounded, size: 17),
                              label: const Text(
                                'Email Invoice',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Sticky Done / View All Tickets Button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: () {
                      if (widget.showMyTicketsShortcut) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(builder: (_) => const MyTicketsScreen()),
                        );
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Text(
                      widget.showMyTicketsShortcut ? 'Done · View My Tickets' : 'Done',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _invRow(String k, String v, Color color, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              k,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? 13 : 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PerforatedDivider extends StatelessWidget {
  const _PerforatedDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dashColor = isDark
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.black.withValues(alpha: 0.14);
    final notchColor = isDark
        ? const Color(0xFF0A0A14).withValues(alpha: 0.72)
        : const Color(0xFFECEBFF).withValues(alpha: 0.90);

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
            left: -10,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(shape: BoxShape.circle, color: notchColor),
            ),
          ),
          Positioned(
            right: -10,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(shape: BoxShape.circle, color: notchColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailGridRow extends StatelessWidget {
  const _DetailGridRow({
    required this.leftIcon,
    required this.leftLabel,
    required this.leftValue,
    required this.rightIcon,
    required this.rightLabel,
    required this.rightValue,
    required this.titleColor,
    required this.subColor,
  });

  final IconData leftIcon;
  final String leftLabel;
  final String leftValue;
  final IconData rightIcon;
  final String rightLabel;
  final String rightValue;
  final Color titleColor;
  final Color subColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(leftIcon, size: 16, color: const Color(0xFF7C3AED)),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(leftLabel, style: TextStyle(fontSize: 10.5, color: subColor)),
                    Text(
                      leftValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Row(
          children: [
            Icon(rightIcon, size: 16, color: const Color(0xFF059669)),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rightLabel, style: TextStyle(fontSize: 10.5, color: subColor)),
                Text(
                  rightValue,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.titleColor,
    required this.subColor,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final Color titleColor;
  final Color subColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 10.5, color: subColor)),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
