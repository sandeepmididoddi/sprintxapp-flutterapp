import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/payment_provider_badges.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../auth/application/auth_providers.dart';
import '../../membership/presentation/payment_result_screen.dart';
import '../domain/events_models.dart';
import 'ticket_confirmation_screen.dart';

/// Unified **One-Time Payment Checkout** for Events (`isAutoPay = false` ALWAYS!).
/// Shares the exact visual DNA, UPI/Card/Wallet rails, GST math, and animated
/// `PaymentResultScreen` with Membership Checkout — while strictly enforcing:
/// - **NO AutoPay / NO Mandate**
/// - **10:00 Atomic Seat Hold countdown timer**
/// - **Instant Seat Release on Failed / Cancelled / Timeout**
/// - **Auto opaque QR Ticket generation on Success**
class EventCheckoutScreen extends ConsumerStatefulWidget {
  const EventCheckoutScreen({
    super.key,
    required this.event,
    required this.hold,
  });

  final EventItem event;
  final EventSeatHold hold;

  @override
  ConsumerState<EventCheckoutScreen> createState() => _EventCheckoutScreenState();
}

class _EventCheckoutScreenState extends ConsumerState<EventCheckoutScreen> {
  String _method = 'UPI'; // UPI | CARD | WALLET (NetBanking parked!)
  String _upiApp = 'GPAY';
  String _walletApp = 'AMAZON_PAY';
  final _upiIdCtrl = TextEditingController();
  final _cardNumberCtrl = TextEditingController();
  final _cardNameCtrl = TextEditingController();
  final _cardExpiryCtrl = TextEditingController();
  final _cardCvvCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  final _invoiceEmailCtrl = TextEditingController();

  EventPromoOffer? _appliedPromo;
  PaymentOutcome _previewOutcome = PaymentOutcome.success;
  bool _completed = false;
  late Duration _remaining;
  Timer? _timer;
  late final EventsNotifier _eventsNotifier;

  @override
  void initState() {
    super.initState();
    _eventsNotifier = ref.read(eventsProvider.notifier);
    final draftEmail = ref.read(onboardingDraftProvider).email;
    if (draftEmail.isNotEmpty) {
      _invoiceEmailCtrl.text = draftEmail;
    }
    _remaining = widget.hold.expiresAt.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final left = widget.hold.expiresAt.difference(DateTime.now());
      if (left.isNegative || left.inSeconds == 0) {
        _timer?.cancel();
        if (!_completed) {
          ref.read(eventsProvider.notifier).releaseHold(widget.hold.holdId);
          showSprintXAlertToast(
            context,
            type: SprintXAlertType.error,
            title: 'Seat Hold Expired',
            message: 'Your 10-minute seat hold expired and seats were released.',
          );
          Navigator.of(context).pop();
        }
      } else {
        setState(() => _remaining = left);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Critical safety rule: ALWAYS release held seats if user leaves without paying!
    if (!_completed) {
      Future.microtask(
        () => _eventsNotifier.releaseHold(widget.hold.holdId),
      );
    }
    _upiIdCtrl.dispose();
    _cardNumberCtrl.dispose();
    _cardNameCtrl.dispose();
    _cardExpiryCtrl.dispose();
    _cardCvvCtrl.dispose();
    _promoCtrl.dispose();
    _invoiceEmailCtrl.dispose();
    super.dispose();
  }

  void _applyPromo() {
    final code = _promoCtrl.text.trim().toUpperCase();
    final match = kEventPromos.where((p) => p.code == code).firstOrNull;
    if (match == null) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Invalid Code',
        message: 'Try DEMO15 (15% OFF) or FEST200 (₹200 OFF).',
      );
      return;
    }
    setState(() => _appliedPromo = match);
    showSprintXSnack(context, 'Applied ${match.code}: ${match.label}!');
  }

  Future<void> _pay() async {
    final baseInr = widget.event.priceInr * widget.hold.qty;
    final discountInr = _appliedPromo?.computeDiscount(baseInr) ?? 0;
    final subtotal = (baseInr - discountInr).clamp(0, baseInr);
    final gstInr = subtotal > 0 ? (subtotal * 18 / 100).round() : 0;
    final totalInr = subtotal + gstInr;

    if (_method == 'UPI' && _upiApp == 'UPI_ID' && !_upiIdCtrl.text.contains('@')) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'UPI ID Required',
        message: 'Enter a valid UPI ID (e.g. name@okaxis) or pick GPay / PhonePe.',
      );
      return;
    }
    if (_method == 'CARD' && _cardNumberCtrl.text.replaceAll(' ', '').length < 12) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Card Details Required',
        message: 'Enter a valid card number to continue preview checkout.',
      );
      return;
    }

    final paymentLabel = _method == 'UPI'
        ? 'UPI ($_upiApp · One-Time)'
        : _method == 'CARD'
            ? 'Card (One-Time)'
            : 'Wallet ($_walletApp · One-Time)';

    if (_previewOutcome == PaymentOutcome.success) {
      _completed = true;
      _timer?.cancel();
      final createdTicket = ref.read(eventsProvider.notifier).confirmTicket(
            hold: widget.hold,
            totalPaidInr: totalInr,
            discountInr: discountInr,
            gstInr: gstInr,
            paymentMethod: paymentLabel,
            attendeeEmail: _invoiceEmailCtrl.text.trim(),
            promoCode: _appliedPromo?.code,
          );
      if (!mounted) return;
      final nav = Navigator.of(context);
      await nav.push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentResultScreen(
            outcome: PaymentOutcome.success,
            planName: '${widget.event.title} (${widget.hold.qty} Ticket)',
            amountInr: totalInr,
            paymentMethod: paymentLabel,
            isAutoPay: false,
            latencySeconds: 1.24,
          ),
        ),
      );
      if (!mounted) return;
      nav.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TicketConfirmationScreen(ticket: createdTicket),
        ),
      );
    } else if (_previewOutcome == PaymentOutcome.pending) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentResultScreen(
            outcome: PaymentOutcome.pending,
            planName: '${widget.event.title} (${widget.hold.qty} Ticket)',
            amountInr: totalInr,
            paymentMethod: paymentLabel,
            isAutoPay: false,
          ),
        ),
      );
    } else {
      // FAILED → release seats immediately back to inventory!
      _completed = true;
      _timer?.cancel();
      ref.read(eventsProvider.notifier).releaseHold(widget.hold.holdId);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PaymentResultScreen(
            outcome: PaymentOutcome.failed,
            planName: '${widget.event.title} (${widget.hold.qty} Ticket)',
            amountInr: totalInr,
            paymentMethod: paymentLabel,
            isAutoPay: false,
            failureReason: 'Payment declined — held seats have been released safely.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);

    final baseInr = widget.event.priceInr * widget.hold.qty;
    final discountInr = _appliedPromo?.computeDiscount(baseInr) ?? 0;
    final subtotal = (baseInr - discountInr).clamp(0, baseInr);
    final gstInr = subtotal > 0 ? (subtotal * 18 / 100).round() : 0;
    final totalInr = subtotal + gstInr;

    final mm = _remaining.inMinutes.toString().padLeft(2, '0');
    final ss = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Header + Hold Countdown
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
                      child: Text(
                        'One-Time Checkout',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.timer_outlined, size: 14, color: Color(0xFFD97706)),
                          const SizedBox(width: 4),
                          Text(
                            '$mm:$ss',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFD97706),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    // Strict NO AUTOPAY badge + event summary
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 22,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(14),
                      tintColor: isDark
                          ? const Color(0xFF0B0B16).withValues(alpha: 0.52)
                          : Colors.white.withValues(alpha: 0.58),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              widget.event.bannerAsset,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 60,
                                height: 60,
                                color: primary.withValues(alpha: 0.2),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'ONE-TIME PAYMENT · NO AUTOPAY',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0284C7),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.event.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: titleColor,
                                  ),
                                ),
                                Text(
                                  '${widget.hold.qty} Ticket(s) · ${widget.event.city}',
                                  style: TextStyle(fontSize: 12, color: subColor),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Promo code row (bounded Apply button!)
                    GlassContainer(
                      borderRadius: 20,
                      blurSigma: 20,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _promoCtrl,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                isDense: true,
                                labelText: 'Promo Code (DEMO15 / FEST200)',
                                prefixIcon: Icon(Icons.local_offer_outlined, size: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 88,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(88, 50),
                              ),
                              onPressed: _applyPromo,
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Payment method selector (UPI / Card / Wallet — NetBanking parked!)
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 22,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(14),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Method (One-Time)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _methodTile('UPI', 'UPI Apps / UPI ID', 'GPay · PhonePe · Paytm · BHIM',
                                Icons.qr_code_rounded, const Color(0xFF16A34A)),
                            if (_method == 'UPI') ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final app in const [
                                    (id: 'GPAY', label: 'GPay', color: Color(0xFF4285F4)),
                                    (id: 'PHONEPE', label: 'PhonePe', color: Color(0xFF5F259F)),
                                    (id: 'PAYTM', label: 'Paytm', color: Color(0xFF00BAF2)),
                                    (id: 'BHIM', label: 'BHIM', color: Color(0xFF008938)),
                                    (id: 'UPI_ID', label: 'UPI ID', color: Color(0xFF0F766E)),
                                  ])
                                    PaymentOptionChip(
                                      providerId: app.id,
                                      label: app.label,
                                      accentColor: app.color,
                                      selected: _upiApp == app.id,
                                      onTap: () => setState(() => _upiApp = app.id),
                                    ),
                                ],
                              ),
                              if (_upiApp == 'UPI_ID') ...[
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _upiIdCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Enter UPI ID',
                                    hintText: 'founder@okaxis',
                                    prefixIcon: Icon(Icons.alternate_email_rounded),
                                  ),
                                ),
                              ],
                            ],
                            const Divider(height: 18),
                            _methodTile(
                              'CARD',
                              'Credit / Debit Card',
                              'Visa · Mastercard · RuPay',
                              Icons.credit_card_rounded,
                              const Color(0xFF2563EB),
                              trailingBadges: const CardNetworkBadgesRow(),
                            ),
                            if (_method == 'CARD') ...[
                              const SizedBox(height: 8),
                              TextField(
                                controller: _cardNumberCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Card Number',
                                  hintText: 'XXXX XXXX XXXX XXXX',
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _cardExpiryCtrl,
                                      decoration: const InputDecoration(labelText: 'MM/YY'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _cardCvvCtrl,
                                      obscureText: true,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(labelText: 'CVV'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const Divider(height: 18),
                            _methodTile(
                              'WALLET',
                              'Wallets',
                              'Amazon Pay · Paytm · MobiKwik',
                              Icons.account_balance_wallet_rounded,
                              const Color(0xFFF59E0B),
                              trailingBadges: const WalletBadgesRow(),
                            ),
                            if (_method == 'WALLET') ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final w in const [
                                    (id: 'AMAZON_PAY', label: 'Amazon Pay', color: Color(0xFFFF9900)),
                                    (id: 'PAYTM', label: 'Paytm', color: Color(0xFF00BAF2)),
                                    (id: 'MOBIKWIK', label: 'MobiKwik', color: Color(0xFF1D4ED8)),
                                  ])
                                    PaymentOptionChip(
                                      providerId: w.id,
                                      label: w.label,
                                      accentColor: w.color,
                                      selected: _walletApp == w.id,
                                      onTap: () => setState(() => _walletApp = w.id),
                                    ),
                                ],
                              ),
                            ],
                            const Divider(height: 18),
                            TextField(
                              controller: _invoiceEmailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                isDense: true,
                                labelText: 'Email for PDF Invoice & QR Pass',
                                hintText: 'founder@sprintx.dev',
                                prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Preview outcome switcher (testing Success / Pending / Failed seat release!)
                    GlassContainer(
                      borderRadius: 18,
                      blurSigma: 20,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preview Outcome (Sandbox Tester)',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: subColor),
                          ),
                          const SizedBox(height: 6),
                          SegmentedButton<PaymentOutcome>(
                            segments: const [
                              ButtonSegment(value: PaymentOutcome.success, label: Text('Success')),
                              ButtonSegment(value: PaymentOutcome.pending, label: Text('Pending')),
                              ButtonSegment(value: PaymentOutcome.failed, label: Text('Failed')),
                            ],
                            selected: {_previewOutcome},
                            onSelectionChanged: (s) => setState(() => _previewOutcome = s.first),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Bill Breakdown
                    GlassContainer(
                      borderRadius: 20,
                      blurSigma: 20,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _billRow('Tickets (${widget.hold.qty} × ₹${widget.event.priceInr})', '₹$baseInr'),
                          if (discountInr > 0)
                            _billRow('Promo (${_appliedPromo!.code})', '- ₹$discountInr',
                                color: const Color(0xFF16A34A)),
                          _billRow('GST (18%)', '₹$gstInr'),
                          const Divider(height: 14),
                          _billRow('Total One-Time', '₹$totalInr', bold: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Sticky Pay button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _pay,
                    child: Text('Pay ₹$totalInr · Get QR Ticket'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _methodTile(
    String id,
    String title,
    String sub,
    IconData icon,
    Color color, {
    Widget? trailingBadges,
  }) {
    final active = _method == id;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _method = id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text(sub, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                ],
              ),
            ),
            if (trailingBadges != null) ...[
              trailingBadges,
              const SizedBox(width: 6),
            ],
            Icon(
              active ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: active ? const Color(0xFF7C3AED) : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _billRow(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(
              fontSize: bold ? 14 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: color,
            ),
          ),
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
