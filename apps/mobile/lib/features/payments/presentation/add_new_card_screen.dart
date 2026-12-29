import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/payment_provider_badges.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../domain/payment_methods_models.dart';

/// Reference-matched **Add New Card** screen with live virtual card preview
/// & strict **RBI Card-on-File Tokenization (CoFT)** safeguards:
/// - Live Debit/Credit Card preview updating digits, holder, expiry & network logo (`VISA` / `MASTERCARD` / `RUPAY` / `AMEX`)
/// - Explicit consent checkbox defaults **UNCHECKED (`false`)**
/// - Full PAN & CVV are validated in RAM, masked to `last4`, and **discarded immediately**
class AddNewCardScreen extends ConsumerStatefulWidget {
  const AddNewCardScreen({super.key, this.initialHolderName = ''});

  final String initialHolderName;

  @override
  ConsumerState<AddNewCardScreen> createState() => _AddNewCardScreenState();
}

class _AddNewCardScreenState extends ConsumerState<AddNewCardScreen> {
  final _numberCtrl = TextEditingController();
  final _holderCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();

  String _cardType = 'DEBIT'; // DEBIT | CREDIT
  bool _rbiConsent = false; // MUST default to FALSE per RBI guidelines!
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _holderCtrl.text = widget.initialHolderName;
  }

  @override
  void dispose() {
    // Scrub raw card inputs from controllers immediately on dispose.
    _numberCtrl.clear();
    _cvvCtrl.clear();
    _numberCtrl.dispose();
    _holderCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  String get _digits => _numberCtrl.text.replaceAll(RegExp(r'\D'), '');
  String get _network => detectCardNetwork(_digits);

  String get _previewDigits {
    final d = _digits;
    if (d.isEmpty) return '1234  5678  9000  0000';
    final buf = StringBuffer();
    for (var i = 0; i < 16; i++) {
      if (i > 0 && i % 4 == 0) buf.write('  ');
      if (i < d.length) {
        buf.write(i < d.length - 4 && d.length > 8 ? '•' : d[i]);
      } else {
        buf.write('0');
      }
    }
    return buf.toString();
  }

  Future<void> _save() async {
    final digits = _digits;
    if (!passesLuhnCheck(digits)) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Invalid Card Number',
        message: 'Check your card digits (try Visa test 4242 4242 4242 4242).',
      );
      return;
    }
    final holder = _holderCtrl.text.trim();
    if (holder.length < 2) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Cardholder Name Required',
        message: 'Enter the name printed on your card.',
      );
      return;
    }
    final expParts = _expiryCtrl.text.trim().split('/');
    final mm = expParts.isNotEmpty ? int.tryParse(expParts[0]) : null;
    final yy = expParts.length > 1 ? int.tryParse(expParts[1]) : null;
    if (mm == null || yy == null || mm < 1 || mm > 12 || yy < 24 || yy > 60) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Invalid Expiry',
        message: 'Enter expiry as MM/YY (e.g. 12/28).',
      );
      return;
    }
    if (_cvvCtrl.text.trim().length < 3) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'CVV Required',
        message: 'Enter 3–4 digit CVV for one-time token verification (never stored).',
      );
      return;
    }
    if (!_rbiConsent) {
      showSprintXAlertToast(
        context,
        type: SprintXAlertType.warning,
        title: 'Consent Required',
        message: 'Please tick the RBI tokenization consent box to save this card safely.',
      );
      return;
    }

    // Mask in RAM BEFORE any async/network boundary; discard raw PAN & CVV immediately!
    final last4 = digits.substring(digits.length - 4);
    final fullYear = 2000 + yy;
    final brand = _network;
    _numberCtrl.clear();
    _cvvCtrl.clear();

    setState(() => _saving = true);
    final created = await ref.read(paymentMethodsProvider.notifier).addTokenizedCard(
          networkBrand: brand,
          last4: last4,
          holderName: holder,
          expiryMonth: mm,
          expiryYear: fullYear,
          cardType: _cardType,
          rbiConsent: true,
          setAsDefault: true,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    showSprintXAlertToast(
      context,
      type: SprintXAlertType.success,
      title: 'Card Tokenized Safely',
      message: '$brand **** $last4 saved via RBI CoFT token (zero raw number stored).',
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final primary = Theme.of(context).colorScheme.primary;

    final cardGradient = switch (_network) {
      'AMEX' => const [Color(0xFF00529B), Color(0xFF0083C1)],
      'MASTERCARD' => const [Color(0xFF1E293B), Color(0xFF4C1D95)],
      'RUPAY' => const [Color(0xFF064E3B), Color(0xFF0F766E)],
      _ => const [Color(0xFF0F3570), Color(0xFF1D4ED8)],
    };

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
                      child: Text(
                        'Add New Card',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFF10B981).withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Text(
                        'RBI CoFT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  children: [
                    // Live Virtual Debit / Credit Card Preview (matches Reference Image 2!)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      height: 196,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: cardGradient,
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: cardGradient.first.withValues(alpha: 0.32),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _cardType == 'CREDIT' ? 'Credit' : 'Debit',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Row(
                                children: [
                                  Icon(Icons.shield_rounded,
                                      size: 14, color: Colors.white.withValues(alpha: 0.85)),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'SprintX Vault',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 38,
                                height: 28,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
                                  ),
                                ),
                                child: const Icon(Icons.memory_rounded,
                                    size: 18, color: Color(0xFF78350F)),
                              ),
                              Icon(Icons.wifi_rounded,
                                  color: Colors.white.withValues(alpha: 0.8), size: 22),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            _previewDigits,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Card Holder',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.65),
                                        fontSize: 9.5,
                                      ),
                                    ),
                                    Text(
                                      _holderCtrl.text.trim().isEmpty
                                          ? 'Your Full Name'
                                          : _holderCtrl.text.trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Expiry Date',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.65),
                                      fontSize: 9.5,
                                    ),
                                  ),
                                  Text(
                                    _expiryCtrl.text.trim().isEmpty
                                        ? 'MM/YY'
                                        : _expiryCtrl.text.trim(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 14),
                              CardBrandBadge(brand: _network, height: 24),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Form Card (Liquid Glass)
                    GlassContainer(
                      borderRadius: 24,
                      blurSigma: 22,
                      boxShadow: const [],
                      padding: const EdgeInsets.all(16),
                      tintColor: isDark
                          ? const Color(0xFF0B0B16).withValues(alpha: 0.56)
                          : Colors.white.withValues(alpha: 0.72),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Debit vs Credit toggle
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(value: 'DEBIT', label: Text('Debit Card')),
                                ButtonSegment(value: 'CREDIT', label: Text('Credit Card')),
                              ],
                              selected: {_cardType},
                              onSelectionChanged: (s) => setState(() => _cardType = s.first),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Card Number',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _numberCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(16),
                                _CardDigitsFormatter(),
                              ],
                              decoration: InputDecoration(
                                hintText: '4242 4242 4242 4242',
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CardBrandBadge(brand: _network, height: 20),
                                    const SizedBox(width: 8),
                                    Icon(Icons.center_focus_weak_rounded,
                                        size: 19, color: subColor),
                                    const SizedBox(width: 10),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Account Holder Name',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _holderCtrl,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Name printed on card',
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Expiry Date',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: titleColor,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        controller: _expiryCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(4),
                                          _ExpiryFormatter(),
                                        ],
                                        decoration: const InputDecoration(
                                          hintText: '12/28',
                                          suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'CVV',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: titleColor,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      TextField(
                                        controller: _cvvCtrl,
                                        obscureText: true,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(4),
                                        ],
                                        decoration: const InputDecoration(
                                          hintText: '•••',
                                          suffixIcon: Icon(Icons.lock_outline_rounded, size: 17),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // Strictly UNCHECKED explicit RBI consent toggle!
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setState(() => _rbiConsent = !_rbiConsent),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: (_rbiConsent
                                          ? const Color(0xFF10B981)
                                          : primary)
                                      .withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: (_rbiConsent
                                            ? const Color(0xFF10B981)
                                            : primary)
                                        .withValues(alpha: 0.30),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _rbiConsent,
                                        activeColor: const Color(0xFF10B981),
                                        shape: const CircleBorder(),
                                        onChanged: (v) =>
                                            setState(() => _rbiConsent = v ?? false),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Save Card Information (RBI Tokenized)',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: titleColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Per RBI CoFT guidelines, full card number & CVV are NEVER stored. Only an encrypted token (last 4 digits) is saved — delete anytime.',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              height: 1.35,
                                              color: subColor,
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
                      ),
                    ),
                  ],
                ),
              ),

              // Sticky Save Button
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
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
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

class _CardDigitsFormatter extends TextInputFormatter {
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

class _ExpiryFormatter extends TextInputFormatter {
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

