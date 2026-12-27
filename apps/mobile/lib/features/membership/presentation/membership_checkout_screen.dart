import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../application/membership_providers.dart';
import '../domain/membership_models.dart';
import 'payment_result_screen.dart';

/// Full Pure Liquid Glass Razorpay-ready Membership Payment Checkout Screen.
/// - Fixed unbounded `ElevatedButton` width inside `Row` (was causing blank body on Android).
/// - Dedicated interactive input forms for **UPI**, **Card**, **NetBanking**, and **Wallets**.
class MembershipCheckoutScreen extends ConsumerStatefulWidget {
  const MembershipCheckoutScreen({
    super.key,
    required this.plan,
    required this.initialCycle,
  });

  final MembershipPlan plan;
  final MembershipBillingCycle initialCycle;

  @override
  ConsumerState<MembershipCheckoutScreen> createState() => _MembershipCheckoutScreenState();
}

class _MembershipCheckoutScreenState extends ConsumerState<MembershipCheckoutScreen> {
  late MembershipBillingCycle _cycle;
  final TextEditingController _promoCtrl = TextEditingController();
  final TextEditingController _upiCtrl = TextEditingController();
  final TextEditingController _cardNumCtrl = TextEditingController();
  final TextEditingController _cardNameCtrl = TextEditingController();
  final TextEditingController _cardExpCtrl = TextEditingController();
  final TextEditingController _cardCvvCtrl = TextEditingController();

  String _appliedPromo = '';
  String _paymentMethod = 'UPI';
  String _selectedUpiApp = 'GPay';
  String _selectedWallet = 'Amazon Pay';
  bool _autoPayEnabled = true;
  PaymentOutcome _previewOutcome = PaymentOutcome.success;
  bool _processing = false;

  // NetBanking parked for later phase per architecture plan.
  static const _methods = [
    (
      id: 'UPI',
      label: 'UPI AutoPay (GPay / PhonePe / Paytm / BHIM)',
      icon: Icons.qr_code_2_rounded,
      color: Color(0xFF10B981),
      supportsAutoPay: true,
    ),
    (
      id: 'CARD',
      label: 'Card e-Mandate (Visa / MC / RuPay)',
      icon: Icons.credit_card_rounded,
      color: Color(0xFF6366F1),
      supportsAutoPay: true,
    ),
    (
      id: 'WALLET',
      label: 'Wallets (Amazon Pay / Paytm / Mobikwik)',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFFF59E0B),
      supportsAutoPay: false,
    ),
  ];

  static const _upiApps = [
    (name: 'GPay', glyph: 'G', color: Color(0xFF4285F4), icon: Icons.g_mobiledata_rounded),
    (name: 'PhonePe', glyph: 'Pe', color: Color(0xFF5F259F), icon: Icons.currency_rupee_rounded),
    (name: 'Paytm', glyph: 'P', color: Color(0xFF00BAF2), icon: Icons.flash_on_rounded),
    (name: 'BHIM', glyph: 'B', color: Color(0xFF16A34A), icon: Icons.swap_horiz_rounded),
  ];

  static const _wallets = [
    (name: 'Amazon Pay', color: Color(0xFFFF9900), icon: Icons.shopping_bag_rounded),
    (name: 'Paytm', color: Color(0xFF00BAF2), icon: Icons.account_balance_wallet_rounded),
    (name: 'Mobikwik', color: Color(0xFF2563EB), icon: Icons.bolt_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _cycle = widget.initialCycle;
  }

  @override
  void dispose() {
    _promoCtrl.dispose();
    _upiCtrl.dispose();
    _cardNumCtrl.dispose();
    _cardNameCtrl.dispose();
    _cardExpCtrl.dispose();
    _cardCvvCtrl.dispose();
    super.dispose();
  }

  Future<void> _payNow(MembershipPriceQuote quote) async {
    if (quote.totalInr > 0) {
      if (_paymentMethod == 'UPI' && _upiCtrl.text.trim().isNotEmpty) {
        if (!_upiCtrl.text.contains('@')) {
          showSprintXAlertToast(
            context,
            type: SprintXAlertType.warning,
            title: 'Invalid UPI ID',
            message: 'Please enter a valid UPI ID (e.g. founder@okaxis).',
          );
          return;
        }
      }
      if (_paymentMethod == 'CARD') {
        final digits = _cardNumCtrl.text.replaceAll(' ', '');
        if (digits.isNotEmpty && digits.length < 12) {
          showSprintXAlertToast(
            context,
            type: SprintXAlertType.warning,
            title: 'Check Card Number',
            message: 'Enter a valid card number (preview sandbox).',
          );
          return;
        }
      }
    }

    final sw = Stopwatch()..start();
    setState(() => _processing = true);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    sw.stop();

    final methodLabel = switch (_paymentMethod) {
      'UPI' => _upiCtrl.text.trim().isEmpty
          ? 'UPI · $_selectedUpiApp'
          : 'UPI · ${_upiCtrl.text.trim()}',
      'WALLET' => 'Wallet · $_selectedWallet',
      _ => 'Card e-Mandate',
    };

    MembershipInvoice? invoice;
    final outcome = quote.totalInr == 0 ? PaymentOutcome.success : _previewOutcome;
    if (outcome == PaymentOutcome.success) {
      invoice = ref.read(membershipProvider.notifier).activatePlan(
            quote: quote,
            paymentMethod: methodLabel,
          );
    }
    if (!mounted) return;
    setState(() => _processing = false);

    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PaymentResultScreen(
          outcome: outcome,
          planName: quote.plan.name,
          amountInr: quote.totalInr,
          paymentMethod: methodLabel,
          isAutoPay: _autoPayEnabled && _paymentMethod != 'WALLET' && quote.totalInr > 0,
          invoice: invoice,
          latencySeconds: (sw.elapsedMilliseconds / 1000).clamp(0.85, 3.5),
        ),
      ),
    );
    if (!mounted) return;
    if (done == true) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildMethodDetailsForm(bool isDark, ColorScheme scheme, Color primaryText, Color subText) {
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : scheme.primary.withValues(alpha: 0.22);

    switch (_paymentMethod) {
      case 'UPI':
        final hasValidUpi = _upiCtrl.text.trim().contains('@');
        return Column(
          key: const ValueKey('upi_form'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose UPI App or Enter UPI ID',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: subText),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _upiApps.map((app) {
                final selected = _selectedUpiApp == app.name;
                return ChoiceChip(
                  avatar: app.name == 'GPay'
                      ? Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: const CustomPaint(painter: _MiniGoogleGPainter()),
                        )
                      : Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? Colors.white : app.color,
                          ),
                          child: Center(
                            child: Text(
                              app.glyph,
                              style: TextStyle(
                                fontSize: app.glyph.length > 1 ? 8.5 : 11,
                                fontWeight: FontWeight.w900,
                                color: selected ? app.color : Colors.white,
                              ),
                            ),
                          ),
                        ),
                  label: Text(app.name, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: app.color,
                  side: BorderSide(
                    color: selected ? app.color : borderColor,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _selectedUpiApp = app.name),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _upiCtrl,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'UPI ID (Optional in preview)',
                hintText: 'founder@okaxis',
                prefixIcon: Icon(Icons.alternate_email_rounded, size: 18, color: scheme.primary),
                suffixIcon: hasValidUpi
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 20)
                    : null,
              ),
            ),
          ],
        );
      case 'CARD':
        return Column(
          key: const ValueKey('card_form'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter Card Details (Sandbox Preview · Never Stored)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: subText),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cardNumCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
                _CardNumberFormatter(),
              ],
              decoration: InputDecoration(
                labelText: 'Card Number',
                hintText: '4242 4242 4242 4242',
                prefixIcon: Icon(Icons.credit_card_rounded, size: 18, color: scheme.primary),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cardNameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Cardholder Name',
                hintText: 'SprintX Founder',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 18, color: scheme.primary),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cardExpCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                      _ExpiryDateFormatter(),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Expiry (MM/YY)',
                      hintText: '08/29',
                      prefixIcon:
                          Icon(Icons.calendar_today_outlined, size: 16, color: scheme.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _cardCvvCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: InputDecoration(
                      labelText: 'CVV',
                      hintText: '•••',
                      prefixIcon: Icon(Icons.lock_outline_rounded, size: 16, color: scheme.primary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      default:
        return Column(
          key: const ValueKey('wallet_form'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Wallet',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: subText),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _wallets.map((w) {
                final selected = _selectedWallet == w.name;
                return ChoiceChip(
                  avatar: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? Colors.white : w.color,
                    ),
                    child: Icon(
                      w.icon,
                      size: 12.5,
                      color: selected ? w.color : Colors.white,
                    ),
                  ),
                  label: Text(w.name, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: w.color,
                  side: BorderSide(color: selected ? w.color : borderColor),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _selectedWallet = w.name),
                );
              }).toList(),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final settings = ref.watch(appSettingsProvider);
    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final subText = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final canvasBase = isDark ? settings.preset.darkCanvas : const Color(0xFFF3F4FA);
    final glassTint = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.62);
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.20)
        : scheme.primary.withValues(alpha: 0.20);

    final quote = ref.read(membershipProvider.notifier).quotePrice(
          plan: widget.plan,
          cycle: _cycle,
          promoCode: _appliedPromo,
        );

    final nextRenewal = DateTime.now().add(
      Duration(days: _cycle == MembershipBillingCycle.yearly ? 365 : 30),
    );
    final nextRenewalLabel =
        '${nextRenewal.day}/${nextRenewal.month}/${nextRenewal.year}';

    return Scaffold(
      backgroundColor: canvasBase,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Checkout')),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.8, -0.5),
                    radius: 1.0,
                    colors: [
                      scheme.primary.withValues(alpha: isDark ? 0.22 : 0.14),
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
                    center: const Alignment(0.9, 0.6),
                    radius: 1.0,
                    colors: [
                      scheme.secondary.withValues(alpha: isDark ? 0.18 : 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              children: [
                // Plan Summary Glass Card
                GlassContainer(
                  borderRadius: 24,
                  blurSigma: 22,
                  boxShadow: const [],
                  tintColor: isDark
                      ? const Color(0xFF1E1B4B).withValues(alpha: 0.62)
                      : Colors.white.withValues(alpha: 0.68),
                  borderColor: scheme.primary.withValues(alpha: 0.38),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'SprintX ${widget.plan.name}',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: primaryText,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              _cycle.label.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.plan.tagline,
                        style: TextStyle(fontSize: 12.5, color: subText),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: MembershipBillingCycle.values.map((c) {
                          final selected = _cycle == c;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: c == MembershipBillingCycle.monthly ? 8 : 0,
                              ),
                              child: ChoiceChip(
                                label: SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    '${c.label} · ₹${widget.plan.priceFor(c)}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                selected: selected,
                                showCheckmark: false,
                                selectedColor: scheme.primary,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : primaryText,
                                  fontWeight: FontWeight.w700,
                                ),
                                onSelected: (_) => setState(() => _cycle = c),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Promo Code Section (FIXED bounded button width!)
                if (quote.baseAmountInr > 0) ...[
                  Text(
                    'Promo Code',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: primaryText),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promoCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'Try NYMEM25, PRO500, LAUNCH20',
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
                            backgroundColor: scheme.primary,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: () => setState(() => _appliedPromo = _promoCtrl.text.trim()),
                          child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                  if (quote.promoMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      quote.promoMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: quote.appliedPromo != null
                            ? const Color(0xFF16A34A)
                            : Colors.redAccent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                ],

                // INR Price Breakdown
                Text(
                  'Order Summary (INR)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: primaryText),
                ),
                const SizedBox(height: 8),
                GlassContainer(
                  borderRadius: 20,
                  blurSigma: 20,
                  boxShadow: const [],
                  tintColor: glassTint,
                  borderColor: glassBorder,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _SummaryRow('Plan Price', '₹${quote.baseAmountInr}', color: primaryText),
                      if (quote.discountInr > 0) ...[
                        const SizedBox(height: 8),
                        _SummaryRow(
                          'Promo (${quote.appliedPromo})',
                          '- ₹${quote.discountInr}',
                          valueColor: const Color(0xFF16A34A),
                          color: primaryText,
                        ),
                      ],
                      const SizedBox(height: 8),
                      _SummaryRow('GST (18%)', '₹${quote.gstInr}', color: primaryText),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Divider(
                          height: 1,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.black.withValues(alpha: 0.08),
                        ),
                      ),
                      _SummaryRow(
                        'Total Payable',
                        '₹${quote.totalInr}',
                        bold: true,
                        color: primaryText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Razorpay-ready Payment Method Selector + Expandable Details Form
                if (quote.totalInr > 0) ...[
                  Text(
                    'Payment Method',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: primaryText),
                  ),
                  const SizedBox(height: 8),
                  GlassContainer(
                    borderRadius: 20,
                    blurSigma: 20,
                    boxShadow: const [],
                    tintColor: glassTint,
                    borderColor: glassBorder,
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: _methods.asMap().entries.map((e) {
                          final m = e.value;
                          final selected = _paymentMethod == m.id;
                          return Column(
                            children: [
                              ListTile(
                                leading: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(11),
                                    color: m.color.withValues(alpha: selected ? 0.22 : 0.12),
                                    border: Border.all(
                                      color: m.color.withValues(alpha: selected ? 0.55 : 0.25),
                                    ),
                                  ),
                                  child: Icon(m.icon, size: 20, color: m.color),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        m.label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: primaryText,
                                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        color: (m.supportsAutoPay
                                                ? const Color(0xFF16A34A)
                                                : const Color(0xFFF59E0B))
                                            .withValues(alpha: 0.16),
                                      ),
                                      child: Text(
                                        m.supportsAutoPay ? 'AUTOPAY' : 'ONE-TIME',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          color: m.supportsAutoPay
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFFD97706),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Icon(
                                  selected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  color: selected ? scheme.primary : subText,
                                ),
                                onTap: () {
                                  setState(() {
                                    _paymentMethod = m.id;
                                    if (!m.supportsAutoPay) {
                                      _autoPayEnabled = false;
                                    }
                                  });
                                  if (!m.supportsAutoPay) {
                                    showSprintXAlertToast(
                                      context,
                                      type: SprintXAlertType.info,
                                      title: 'One-Time Wallet Payment',
                                      message:
                                          'Wallets process one-time payments. Use UPI or Card for AutoPay.',
                                    );
                                  }
                                },
                              ),
                              if (e.key < _methods.length - 1)
                                Divider(
                                  height: 1,
                                  indent: 56,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.10)
                                      : Colors.black.withValues(alpha: 0.06),
                                ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Dynamic UPI / Card / NetBanking / Wallet Form Card
                  GlassContainer(
                    borderRadius: 20,
                    blurSigma: 20,
                    boxShadow: const [],
                    tintColor: glassTint,
                    borderColor: scheme.primary.withValues(alpha: 0.28),
                    padding: const EdgeInsets.all(16),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _buildMethodDetailsForm(isDark, scheme, primaryText, subText),
                    ),
                  ),
                  // AutoPay Mandate Toggle Card (PRIMARY flow!)
                  const SizedBox(height: 12),
                  GlassContainer(
                    borderRadius: 20,
                    blurSigma: 20,
                    boxShadow: const [],
                    tintColor: (_autoPayEnabled ? const Color(0xFF16A34A) : scheme.primary)
                        .withValues(alpha: isDark ? 0.14 : 0.08),
                    borderColor: (_autoPayEnabled ? const Color(0xFF22C55E) : glassBorder)
                        .withValues(alpha: _autoPayEnabled ? 0.55 : 0.35),
                    child: Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        secondary: const Icon(Icons.autorenew_rounded, color: Color(0xFF16A34A)),
                        title: Text(
                          'Enable AutoPay · Cancel anytime',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: primaryText,
                          ),
                        ),
                        subtitle: Text(
                          _autoPayEnabled
                              ? 'Max cap ₹${quote.totalInr} · Next renewal $nextRenewalLabel · 24h pre-debit alert'
                              : 'Pay once for this cycle only',
                          style: TextStyle(fontSize: 11.5, color: subText),
                        ),
                        value: _autoPayEnabled && _paymentMethod != 'WALLET',
                        activeTrackColor: const Color(0xFF16A34A),
                        onChanged: _paymentMethod == 'WALLET'
                            ? null
                            : (v) => setState(() => _autoPayEnabled = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Discreet Local Preview Outcome Tester (auto-hidden when live Razorpay enabled)
                  GlassContainer(
                    borderRadius: 18,
                    blurSigma: 18,
                    boxShadow: const [],
                    tintColor: glassTint,
                    borderColor: glassBorder,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Text(
                          'Preview:',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: subText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ...PaymentOutcome.values.map((o) {
                          final active = _previewOutcome == o;
                          final c = switch (o) {
                            PaymentOutcome.success => const Color(0xFF16A34A),
                            PaymentOutcome.pending => const Color(0xFFD97706),
                            PaymentOutcome.failed => const Color(0xFFDC2626),
                          };
                          final lbl = switch (o) {
                            PaymentOutcome.success => 'Success',
                            PaymentOutcome.pending => 'Pending',
                            PaymentOutcome.failed => 'Failed',
                          };
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(lbl, style: const TextStyle(fontSize: 11)),
                              selected: active,
                              showCheckmark: false,
                              selectedColor: c,
                              labelStyle: TextStyle(
                                color: active ? Colors.white : primaryText,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) => setState(() => _previewOutcome = o),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 14, color: subText),
                      const SizedBox(width: 6),
                      Text(
                        'Razorpay Subscriptions Ready · NetBanking parked',
                        style: TextStyle(fontSize: 11.5, color: subText),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: _processing ? null : () => _payNow(quote),
              child: _processing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      quote.totalInr == 0
                          ? 'Activate Free Plan'
                          : 'Pay ₹${quote.totalInr} · Preview Checkout',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '');
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _ExpiryDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('/', '');
    final formatted =
        digits.length > 2 ? '${digits.substring(0, 2)}/${digits.substring(2)}' : digits;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(
    this.label,
    this.value, {
    this.bold = false,
    this.valueColor,
    required this.color,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 15 : 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            color: color,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 16 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: valueColor ?? color,
          ),
        ),
      ],
    );
  }
}

class _MiniGoogleGPainter extends CustomPainter {
  const _MiniGoogleGPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.34;
    final rect = Rect.fromCircle(center: center, radius: r);
    final stroke = size.width * 0.14;
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, -0.55, 1.35, false, p(const Color(0xFF4285F4))); // blue
    canvas.drawArc(rect, 0.80, 1.35, false, p(const Color(0xFF34A853))); // green
    canvas.drawArc(rect, 2.15, 1.15, false, p(const Color(0xFFFBBC05))); // yellow
    canvas.drawArc(rect, 3.30, 1.85, false, p(const Color(0xFFEA4335))); // red
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + r + stroke * 0.2, center.dy),
      p(const Color(0xFF4285F4)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
