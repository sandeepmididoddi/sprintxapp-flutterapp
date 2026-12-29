import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_dialogs.dart';
import '../../../core/widgets/payment_provider_badges.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../membership/presentation/payment_result_screen.dart';
import '../domain/payment_methods_models.dart';
import 'add_new_card_screen.dart';
import 'billing_country_sheet.dart';

/// **THE ONE Unified Payment Methods & Billing Hub** for ALL SprintX purchases & card management!
/// - **Settings → Payment Methods & Billing** (`PaymentPurpose.manage`)
/// - **Memberships Upgrade** (`PaymentPurpose.membership` — AutoPay eligible!)
/// - **Mentor Bookings** (`PaymentPurpose.mentor` — One-Time ONLY!)
/// - **Events & Cohorts** (`PaymentPurpose.event` / `PaymentPurpose.cohort` — One-Time ONLY!)
///
/// Reference Image 2 Right: crisp stacked radio-select cards (`Google Pay`, `PhonePe`, `Paytm`,
/// `BHIM`, `Wallets`, saved tokenized cards `**** 7258`, **`+ Add New Card`**) + Step 2 Review & Pay sheet!
class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({
    super.key,
    required this.intent,
  });

  final PaymentIntent intent;

  @override
  ConsumerState<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> {
  // Selection key: 'UPI:GPAY' | 'UPI:PHONEPE' | 'UPI:PAYTM' | 'UPI:BHIM' | 'UPI:UPI_ID'
  //                | 'WALLET:AMAZON_PAY' | 'CARD:<id>'
  String _selectedKey = 'UPI:GPAY';
  final _upiIdCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  late final TextEditingController _invoiceEmailCtrl;
  PaymentPromo? _appliedPromo;
  bool _autoPayEnabled = false;
  PaymentOutcome _previewOutcome = PaymentOutcome.success;
  bool _completed = false;
  Duration? _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _autoPayEnabled = widget.intent.purpose.allowsAutoPay;
    _invoiceEmailCtrl = TextEditingController(text: widget.intent.defaultEmail);

    final defaultCard = ref.read(paymentMethodsProvider).defaultCard;
    if (defaultCard != null && !widget.intent.purpose.isCheckout) {
      _selectedKey = 'CARD:${defaultCard.id}';
    }

    if (widget.intent.holdExpiresAt != null) {
      _remaining = widget.intent.holdExpiresAt!.difference(DateTime.now());
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final left = widget.intent.holdExpiresAt!.difference(DateTime.now());
        if (left.isNegative || left.inSeconds == 0) {
          _timer?.cancel();
          if (!_completed) {
            widget.intent.onCancelOrExpire?.call();
            showSprintXAlertToast(
              context,
              type: SprintXAlertType.error,
              title: 'Seat Hold Expired',
              message: 'Your hold timer expired — seats were released safely.',
            );
            Navigator.of(context).pop();
          }
        } else {
          setState(() => _remaining = left);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (!_completed && widget.intent.holdExpiresAt != null) {
      Future.microtask(() => widget.intent.onCancelOrExpire?.call());
    }
    _upiIdCtrl.dispose();
    _promoCtrl.dispose();
    _invoiceEmailCtrl.dispose();
    super.dispose();
  }

  String _methodLabel(PaymentMethodsState st) {
    if (_selectedKey.startsWith('CARD:')) {
      final id = _selectedKey.substring(5);
      final c = st.savedCards.where((x) => x.id == id).firstOrNull;
      if (c != null) {
        return '${c.networkBrand} ${c.maskedIdentifier}'
            '${widget.intent.purpose.allowsAutoPay && _autoPayEnabled ? ' (e-Mandate)' : ' (One-Time)'}';
      }
      return 'Card (One-Time)';
    }
    if (_selectedKey.startsWith('WALLET:')) {
      return 'Wallet (${_selectedKey.substring(7)} · One-Time)';
    }
    final app = _selectedKey.startsWith('UPI:') ? _selectedKey.substring(4) : 'GPAY';
    if (app == 'UPI_ID' && _upiIdCtrl.text.trim().isNotEmpty) {
      return 'UPI (${_upiIdCtrl.text.trim()})';
    }
    return 'UPI ($app${widget.intent.purpose.allowsAutoPay && _autoPayEnabled ? ' · AutoPay' : ' · One-Time'})';
  }

  Future<void> _editCardLabel(SavedPaymentMethod card) async {
    final ctrl = TextEditingController(text: card.holderName);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final next = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.22),
      builder: (ctx) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassContainer(
            borderRadius: 24,
            blurSigma: 26,
            boxShadow: const [],
            padding: const EdgeInsets.all(18),
            tintColor: isDark
                ? const Color(0xFF0B0B16).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.88),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Edit Card Label',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                    'RBI CoFT permits editing nickname/holder label for ${card.networkBrand} ${card.maskedIdentifier}.',
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Holder Name / Label'),
                  ),
                  const SizedBox(height: 14),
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
                          child: const Text('Save'),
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
    if (next != null && next.isNotEmpty) {
      await ref.read(paymentMethodsProvider.notifier).editLabel(card.id, next);
      if (!mounted) return;
      showSprintXSnack(context, 'Card label updated.');
    }
  }

  void _deleteCard(SavedPaymentMethod card) {
    showGlassConfirmDialog(
      context,
      title: 'Delete Saved Card?',
      icon: Icons.delete_outline_rounded,
      accentColor: const Color(0xFFDC2626),
      body: Text(
        'Revoke RBI token for ${card.networkBrand} ${card.maskedIdentifier}? No full card digits are ever stored.',
      ),
      cancelLabel: 'Keep',
      confirmLabel: 'Delete Token',
      onConfirm: () {
        ref.read(paymentMethodsProvider.notifier).deleteMethod(card.id);
        if (_selectedKey == 'CARD:${card.id}') {
          setState(() => _selectedKey = 'UPI:GPAY');
        }
        showSprintXSnack(context, 'Token revoked & card removed.');
      },
    );
  }

  void _openStep2ReviewSheet() {
    if (_selectedKey == 'UPI:UPI_ID' && !_upiIdCtrl.text.trim().contains('@')) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'UPI ID Required',
        message: 'Enter a valid UPI ID (e.g. founder@okaxis) or pick GPay / PhonePe.',
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final st = ref.read(paymentMethodsProvider);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.50 : 0.24),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final baseInr = widget.intent.baseAmountInr;
          final discountInr = _appliedPromo?.discountFor(baseInr) ?? 0;
          final subtotal = (baseInr - discountInr).clamp(0, baseInr);
          final gstInr = subtotal > 0 ? (subtotal * 18 / 100).round() : 0;
          final totalInr = subtotal + gstInr;
          final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
          final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
          final primary = Theme.of(context).colorScheme.primary;
          final walletSelected = _selectedKey.startsWith('WALLET:');

          return Padding(
            padding: EdgeInsets.fromLTRB(
              10,
              30,
              10,
              MediaQuery.of(ctx).viewInsets.bottom + 12,
            ),
            child: GlassContainer(
              borderRadius: 28,
              blurSigma: 28,
              boxShadow: const [],
              padding: const EdgeInsets.all(18),
              tintColor: isDark
                  ? const Color(0xFF0B0B16).withValues(alpha: 0.80)
                  : Colors.white.withValues(alpha: 0.92),
              child: Material(
                type: MaterialType.transparency,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Step 2 · Review & Pay',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: Icon(Icons.close_rounded, color: titleColor),
                          ),
                        ],
                      ),
                      Text(
                        '${widget.intent.title} · ${_methodLabel(st)}',
                        style: TextStyle(fontSize: 12, color: subColor),
                      ),
                      const SizedBox(height: 12),

                      // Promo Code input (only when promos available!)
                      if (widget.intent.promos.isNotEmpty) ...[
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _promoCtrl,
                                textCapitalization: TextCapitalization.characters,
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText:
                                      'Promo (${widget.intent.promos.map((p) => p.code).join(' / ')})',
                                  prefixIcon: const Icon(Icons.local_offer_outlined, size: 18),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 82,
                              height: 48,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(minimumSize: const Size(82, 48)),
                                onPressed: () {
                                  final code = _promoCtrl.text.trim().toUpperCase();
                                  final match = widget.intent.promos
                                      .where((p) => p.code == code)
                                      .firstOrNull;
                                  if (match == null) {
                                    showSprintXSnack(context, 'Invalid promo code.');
                                    return;
                                  }
                                  setState(() => _appliedPromo = match);
                                  setSheetState(() {});
                                },
                                child: const Text('Apply'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Invoice email (auto-filled from profile)
                      TextField(
                        controller: _invoiceEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Email for Invoice & Receipt',
                          prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // AutoPay Mandate Toggle — STRICTLY shown ONLY for MEMBERSHIPS!
                      if (widget.intent.purpose.allowsAutoPay && !walletSelected) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF10B981).withValues(alpha: 0.40),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.autorenew_rounded,
                                  color: Color(0xFF059669), size: 19),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Enable AutoPay Mandate (24h pre-debit notice)',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ),
                              Switch(
                                value: _autoPayEnabled,
                                activeThumbColor: const Color(0xFF10B981),
                                onChanged: (v) {
                                  setState(() => _autoPayEnabled = v);
                                  setSheetState(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.verified_user_outlined,
                                  size: 16, color: Color(0xFF0284C7)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Strictly One-Time Payment · Zero AutoPay / Mandate',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Sandbox Outcome Tester
                      SegmentedButton<PaymentOutcome>(
                        segments: const [
                          ButtonSegment(value: PaymentOutcome.success, label: Text('Success')),
                          ButtonSegment(value: PaymentOutcome.pending, label: Text('Pending')),
                          ButtonSegment(value: PaymentOutcome.failed, label: Text('Failed')),
                        ],
                        selected: {_previewOutcome},
                        onSelectionChanged: (s) {
                          setState(() => _previewOutcome = s.first);
                          setSheetState(() {});
                        },
                      ),
                      const SizedBox(height: 12),

                      // GST Breakdown
                      _billRow('Base Amount (INR)', '₹$baseInr', subColor),
                      if (discountInr > 0)
                        _billRow('Promo (${_appliedPromo!.code})', '- ₹$discountInr',
                            const Color(0xFF16A34A)),
                      _billRow('GST (18%)', '₹$gstInr', subColor),
                      const Divider(height: 14),
                      _billRow('Total Payable', '₹$totalInr', titleColor, bold: true),
                      const SizedBox(height: 14),

                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () async {
                            _completed = _previewOutcome != PaymentOutcome.pending;
                            if (_completed) _timer?.cancel();
                            final result = PaymentCompletionResult(
                              outcome: _previewOutcome,
                              paymentMethodLabel: _methodLabel(st),
                              baseInr: baseInr,
                              discountInr: discountInr,
                              gstInr: gstInr,
                              totalInr: totalInr,
                              isAutoPay: widget.intent.purpose.allowsAutoPay &&
                                  _autoPayEnabled &&
                                  !walletSelected,
                              invoiceEmail: _invoiceEmailCtrl.text.trim(),
                              promoCode: _appliedPromo?.code,
                            );
                            Navigator.of(ctx).pop();
                            if (widget.intent.onConfirmCheckout != null) {
                              await widget.intent.onConfirmCheckout!(result);
                            }
                          },
                          child: Text(
                            'Pay ₹$totalInr · Confirm',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _billRow(String k, String v, Color color, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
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
              fontSize: bold ? 15.5 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final primary = Theme.of(context).colorScheme.primary;
    final st = ref.watch(paymentMethodsProvider);
    final isCheckout = widget.intent.purpose.isCheckout;

    final timerText = _remaining != null
        ? '${_remaining!.inMinutes.toString().padLeft(2, '0')}:${(_remaining!.inSeconds % 60).toString().padLeft(2, '0')}'
        : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Unified Liquid Glass Header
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
                        'Payments',
                        style: TextStyle(
                          fontSize: 19.5,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ),
                    if (timerText != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          timerText,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    // Billing Country/Currency pill button -> Reference Sheet 1!
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => showBillingCountryAndMethodsSheet(context),
                      child: GlassContainer(
                        borderRadius: 999,
                        blurSigma: 18,
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(st.billing.country.flag, style: const TextStyle(fontSize: 14)),
                            const SizedBox(width: 4),
                            Text(
                              st.billing.currencyCode,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    // Context Card (Checkout or Manage Vault)
                    GlassContainer(
                      borderRadius: 20,
                      blurSigma: 20,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(14),
                      tintColor: isDark
                          ? const Color(0xFF0B0B16).withValues(alpha: 0.50)
                          : Colors.white.withValues(alpha: 0.65),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: (widget.intent.purpose.allowsAutoPay
                                      ? const Color(0xFF10B981)
                                      : primary)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isCheckout ? Icons.shopping_bag_outlined : Icons.verified_user_rounded,
                              color: widget.intent.purpose.allowsAutoPay
                                  ? const Color(0xFF059669)
                                  : primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.intent.purpose.badgeLabel,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: widget.intent.purpose.allowsAutoPay
                                        ? const Color(0xFF059669)
                                        : const Color(0xFF0284C7),
                                  ),
                                ),
                                Text(
                                  widget.intent.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                  ),
                                ),
                                if (widget.intent.subtitle.isNotEmpty)
                                  Text(
                                    widget.intent.subtitle,
                                    style: TextStyle(fontSize: 11.5, color: subColor),
                                  ),
                              ],
                            ),
                          ),
                          if (isCheckout)
                            Text(
                              '₹${widget.intent.baseAmountInr}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      "Choose the payment method you'd like to use.",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: subColor,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // UPI Apps (Google Pay, PhonePe, Paytm, BHIM, UPI ID)
                    _RadioMethodCard(
                      selected: _selectedKey == 'UPI:GPAY',
                      leading: const PaymentProviderMark(providerId: 'GPAY', size: 30),
                      title: 'Google Pay',
                      subtitle: 'Instant UPI',
                      onTap: () => setState(() => _selectedKey = 'UPI:GPAY'),
                    ),
                    const SizedBox(height: 10),
                    _RadioMethodCard(
                      selected: _selectedKey == 'UPI:PHONEPE',
                      leading: const PaymentProviderMark(providerId: 'PHONEPE', size: 30),
                      title: 'PhonePe',
                      subtitle: 'Instant UPI',
                      onTap: () => setState(() => _selectedKey = 'UPI:PHONEPE'),
                    ),
                    const SizedBox(height: 10),
                    _RadioMethodCard(
                      selected: _selectedKey == 'UPI:PAYTM',
                      leading: const PaymentProviderMark(providerId: 'PAYTM', size: 30),
                      title: 'Paytm',
                      subtitle: 'UPI & Instant Pay',
                      onTap: () => setState(() => _selectedKey = 'UPI:PAYTM'),
                    ),
                    const SizedBox(height: 10),
                    _RadioMethodCard(
                      selected: _selectedKey == 'UPI:BHIM',
                      leading: const PaymentProviderMark(providerId: 'BHIM', size: 30),
                      title: 'BHIM UPI',
                      subtitle: 'NPCI Direct UPI',
                      onTap: () => setState(() => _selectedKey = 'UPI:BHIM'),
                    ),
                    const SizedBox(height: 10),
                    _RadioMethodCard(
                      selected: _selectedKey == 'UPI:UPI_ID',
                      leading: const PaymentProviderMark(providerId: 'UPI_ID', size: 30),
                      title: 'Enter UPI ID',
                      subtitle: 'Pay via any VPA (e.g. name@okaxis)',
                      onTap: () => setState(() => _selectedKey = 'UPI:UPI_ID'),
                      footer: _selectedKey == 'UPI:UPI_ID'
                          ? Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: TextField(
                                controller: _upiIdCtrl,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  labelText: 'UPI ID',
                                  hintText: 'founder@okaxis',
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 10),
                    _RadioMethodCard(
                      selected: _selectedKey == 'WALLET:AMAZON_PAY',
                      leading: const PaymentProviderMark(providerId: 'AMAZON_PAY', size: 30),
                      title: 'Amazon Pay Wallet',
                      subtitle: 'One-Time Only',
                      trailingBadge: const WalletBadgesRow(),
                      onTap: () => setState(() => _selectedKey = 'WALLET:AMAZON_PAY'),
                    ),
                    const SizedBox(height: 18),

                    // Saved RBI-Tokenized Cards Section
                    Row(
                      children: [
                        Text(
                          'Saved Cards (RBI Tokenized)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        const Spacer(),
                        const CardNetworkBadgesRow(),
                      ],
                    ),
                    const SizedBox(height: 10),

                    for (final card in st.savedCards) ...[
                      _RadioMethodCard(
                        selected: _selectedKey == 'CARD:${card.id}',
                        leading: CardBrandBadge(brand: card.networkBrand, height: 24),
                        title: '**** **** **** ${card.last4 ?? '0000'}',
                        subtitle: '${card.holderName.isNotEmpty ? '${card.holderName} · ' : ''}${card.expiryLabel}',
                        onTap: () => setState(() => _selectedKey = 'CARD:${card.id}'),
                        footer: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              if (card.isDefault)
                                Container(
                                  margin: const EdgeInsets.only(right: 10),
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981).withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'Default',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: GestureDetector(
                                    onTap: () =>
                                        ref.read(paymentMethodsProvider.notifier).setDefault(card.id),
                                    child: const Text(
                                      'Set as default',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF2563EB),
                                      ),
                                    ),
                                  ),
                                ),
                              GestureDetector(
                                onTap: () => _editCardLabel(card),
                                child: const Text(
                                  'Edit',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF7C3AED),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              GestureDetector(
                                onTap: () => _deleteCard(card),
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // + Add New Card Pill (matches Reference Image 2 Right!)
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        final added = await Navigator.of(context).push<SavedPaymentMethod>(
                          MaterialPageRoute<SavedPaymentMethod>(
                            builder: (_) => const AddNewCardScreen(),
                          ),
                        );
                        if (added != null && mounted) {
                          setState(() => _selectedKey = 'CARD:${added.id}');
                        }
                      },
                      child: GlassContainer(
                        borderRadius: 18,
                        blurSigma: 20,
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        tintColor: primary.withValues(alpha: isDark ? 0.14 : 0.10),
                        borderColor: primary.withValues(alpha: 0.34),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_rounded, color: primary, size: 20),
                            const SizedBox(width: 6),
                            Text(
                              'Add New Card',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Secured by RBI Card-on-File Tokenization (CoFT). Full card numbers & CVV are never stored on SprintX servers.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10.5, color: subColor, height: 1.35),
                    ),
                  ],
                ),
              ),

              // Sticky Bottom CTA (`Next` in Checkout Mode / `Done` in Settings Mode)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: isCheckout
                        ? _openStep2ReviewSheet
                        : () => Navigator.of(context).pop(),
                    child: Text(
                      isCheckout
                          ? 'Next · Review ₹${widget.intent.baseAmountInr}'
                          : 'Done · Back to Settings',
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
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
}

class _RadioMethodCard extends StatelessWidget {
  const _RadioMethodCard({
    required this.selected,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingBadge,
    this.footer,
  });

  final bool selected;
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailingBadge;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white60 : const Color(0xFF475569);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: GlassContainer(
          borderRadius: 18,
          blurSigma: 20,
          boxShadow: const [],
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          tintColor: selected
              ? primary.withValues(alpha: isDark ? 0.18 : 0.10)
              : (isDark
                  ? const Color(0xFF0B0B16).withValues(alpha: 0.44)
                  : Colors.white.withValues(alpha: 0.68)),
          borderColor: selected
              ? primary.withValues(alpha: 0.72)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.90)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(width: 44, child: Center(child: leading)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: subColor),
                        ),
                      ],
                    ),
                  ),
                  if (trailingBadge != null) ...[
                    trailingBadge!,
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    selected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                    color: selected ? primary : subColor.withValues(alpha: 0.55),
                    size: 22,
                  ),
                ],
              ),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

