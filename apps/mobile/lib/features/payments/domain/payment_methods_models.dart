import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';
import '../../membership/presentation/payment_result_screen.dart';

enum PaymentPurpose { manage, membership, mentor, event, cohort }

extension PaymentPurposeX on PaymentPurpose {
  bool get allowsAutoPay => this == PaymentPurpose.membership;
  bool get isCheckout => this != PaymentPurpose.manage;

  String get badgeLabel => switch (this) {
        PaymentPurpose.membership => 'AUTOPAY ELIGIBLE · MEMBERSHIP',
        PaymentPurpose.mentor => 'ONE-TIME ONLY · NO AUTOPAY',
        PaymentPurpose.event => 'ONE-TIME ONLY · NO AUTOPAY',
        PaymentPurpose.cohort => 'ONE-TIME ONLY · NO AUTOPAY',
        PaymentPurpose.manage => 'RBI CoFT TOKEN VAULT',
      };
}

class BillingCountryOption {
  const BillingCountryOption({
    required this.code,
    required this.name,
    required this.flag,
    required this.currencyCode,
    required this.currencyLabel,
  });

  final String code;
  final String name;
  final String flag;
  final String currencyCode;
  final String currencyLabel;
}

const List<BillingCountryOption> kBillingCountries = [
  BillingCountryOption(
    code: 'IN',
    name: 'India',
    flag: '🇮🇳',
    currencyCode: 'INR',
    currencyLabel: 'Indian Rupee (₹)',
  ),
  BillingCountryOption(
    code: 'US',
    name: 'United States',
    flag: '🇺🇸',
    currencyCode: 'USD',
    currencyLabel: 'US Dollar (\$)',
  ),
  BillingCountryOption(
    code: 'SG',
    name: 'Singapore',
    flag: '🇸🇬',
    currencyCode: 'SGD',
    currencyLabel: 'Singapore Dollar (S\$)',
  ),
  BillingCountryOption(
    code: 'AE',
    name: 'United Arab Emirates',
    flag: '🇦🇪',
    currencyCode: 'AED',
    currencyLabel: 'UAE Dirham (AED)',
  ),
  BillingCountryOption(
    code: 'GB',
    name: 'United Kingdom',
    flag: '🇬🇧',
    currencyCode: 'GBP',
    currencyLabel: 'British Pound (£)',
  ),
  BillingCountryOption(
    code: 'PH',
    name: 'Philippines',
    flag: '🇵🇭',
    currencyCode: 'PHP',
    currencyLabel: 'Philippine Peso (₱)',
  ),
  BillingCountryOption(
    code: 'AU',
    name: 'Australia',
    flag: '🇦🇺',
    currencyCode: 'AUD',
    currencyLabel: 'Australian Dollar (A\$)',
  ),
  BillingCountryOption(
    code: 'DE',
    name: 'Germany',
    flag: '🇩🇪',
    currencyCode: 'EUR',
    currencyLabel: 'Euro (€)',
  ),
  BillingCountryOption(
    code: 'CA',
    name: 'Canada',
    flag: '🇨🇦',
    currencyCode: 'CAD',
    currencyLabel: 'Canadian Dollar (C\$)',
  ),
];

class BillingProfile {
  const BillingProfile({
    this.countryCode = 'IN',
    this.countryName = 'India',
    this.currencyCode = 'INR',
    this.billingName = 'SprintX Guest',
    this.billingEmail = '',
    this.gstinOptional,
  });

  final String countryCode;
  final String countryName;
  final String currencyCode;
  final String billingName;
  final String billingEmail;
  final String? gstinOptional;

  BillingCountryOption get country => kBillingCountries.firstWhere(
        (c) => c.code == countryCode,
        orElse: () => kBillingCountries.first,
      );

  BillingProfile copyWith({
    String? countryCode,
    String? countryName,
    String? currencyCode,
    String? billingName,
    String? billingEmail,
    String? gstinOptional,
  }) {
    return BillingProfile(
      countryCode: countryCode ?? this.countryCode,
      countryName: countryName ?? this.countryName,
      currencyCode: currencyCode ?? this.currencyCode,
      billingName: billingName ?? this.billingName,
      billingEmail: billingEmail ?? this.billingEmail,
      gstinOptional: gstinOptional ?? this.gstinOptional,
    );
  }
}

/// Tokenized Payment Method model — ZERO raw PAN or CVV ever stored!
class SavedPaymentMethod {
  const SavedPaymentMethod({
    required this.id,
    required this.methodType,
    required this.networkBrand,
    required this.maskedIdentifier,
    required this.tokenRef,
    this.cardType = 'DEBIT',
    this.last4,
    this.holderName = '',
    this.expiryMonth,
    this.expiryYear,
    this.isDefault = false,
    this.consentVersion = 'RBI-CoFT-v1',
  });

  final String id;
  final String methodType; // CARD | UPI | WALLET
  final String networkBrand; // VISA | MASTERCARD | RUPAY | AMEX | GPAY ...
  final String maskedIdentifier; // e.g. "**** 7258"
  final String tokenRef; // opaque gateway token
  final String? cardType; // DEBIT | CREDIT
  final String? last4;
  final String holderName;
  final int? expiryMonth;
  final int? expiryYear;
  final bool isDefault;
  final String consentVersion;

  String get expiryLabel {
    if (expiryMonth == null || expiryYear == null) return '';
    final mm = expiryMonth!.toString().padLeft(2, '0');
    final yy = (expiryYear! % 100).toString().padLeft(2, '0');
    return 'Expires $mm/$yy';
  }

  SavedPaymentMethod copyWith({
    String? holderName,
    bool? isDefault,
  }) {
    return SavedPaymentMethod(
      id: id,
      methodType: methodType,
      networkBrand: networkBrand,
      maskedIdentifier: maskedIdentifier,
      tokenRef: tokenRef,
      cardType: cardType,
      last4: last4,
      holderName: holderName ?? this.holderName,
      expiryMonth: expiryMonth,
      expiryYear: expiryYear,
      isDefault: isDefault ?? this.isDefault,
      consentVersion: consentVersion,
    );
  }
}

class PaymentPromo {
  const PaymentPromo({
    required this.code,
    required this.label,
    required this.isPercent,
    required this.value,
  });

  final String code;
  final String label;
  final bool isPercent;
  final int value;

  int discountFor(int baseInr) {
    if (baseInr <= 0) return 0;
    final raw = isPercent ? ((baseInr * value) / 100).round() : value;
    return math.min(baseInr, raw);
  }
}

/// Passed to `PaymentMethodsScreen` from ANY module (Memberships, Mentors, Events, Cohorts, Settings).
class PaymentIntent {
  const PaymentIntent({
    required this.purpose,
    required this.title,
    this.subtitle = '',
    this.referenceId = '',
    this.baseAmountInr = 0,
    this.promos = const [],
    this.defaultEmail = '',
    this.holdExpiresAt,
    this.onConfirmCheckout,
    this.onCancelOrExpire,
  });

  final PaymentPurpose purpose;
  final String title;
  final String subtitle;
  final String referenceId;
  final int baseAmountInr;
  final List<PaymentPromo> promos;
  final String defaultEmail;
  final DateTime? holdExpiresAt;
  final Future<void> Function(PaymentCompletionResult result)? onConfirmCheckout;
  final VoidCallback? onCancelOrExpire;
}

class PaymentCompletionResult {
  const PaymentCompletionResult({
    required this.outcome,
    required this.paymentMethodLabel,
    required this.baseInr,
    required this.discountInr,
    required this.gstInr,
    required this.totalInr,
    required this.isAutoPay,
    required this.invoiceEmail,
    this.promoCode,
    this.latencySeconds = 1.18,
  });

  final PaymentOutcome outcome;
  final String paymentMethodLabel;
  final int baseInr;
  final int discountInr;
  final int gstInr;
  final int totalInr;
  final bool isAutoPay;
  final String invoiceEmail;
  final String? promoCode;
  final double latencySeconds;
}

/// Luhn algorithm check — validates card numbers strictly in RAM before masking!
bool passesLuhnCheck(String rawDigits) {
  final digits = rawDigits.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 13 || digits.length > 19) return false;
  var sum = 0;
  var alt = false;
  for (var i = digits.length - 1; i >= 0; i--) {
    var n = int.parse(digits[i]);
    if (alt) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
    alt = !alt;
  }
  return sum % 10 == 0;
}

class PaymentMethodsState {
  const PaymentMethodsState({
    this.billing = const BillingProfile(),
    this.methods = const [],
    this.loading = false,
  });

  final BillingProfile billing;
  final List<SavedPaymentMethod> methods;
  final bool loading;

  List<SavedPaymentMethod> get savedCards =>
      methods.where((m) => m.methodType == 'CARD').toList();

  SavedPaymentMethod? get defaultCard =>
      savedCards.where((m) => m.isDefault).firstOrNull ?? savedCards.firstOrNull;

  PaymentMethodsState copyWith({
    BillingProfile? billing,
    List<SavedPaymentMethod>? methods,
    bool? loading,
  }) {
    return PaymentMethodsState(
      billing: billing ?? this.billing,
      methods: methods ?? this.methods,
      loading: loading ?? this.loading,
    );
  }
}

class PaymentMethodsNotifier extends Notifier<PaymentMethodsState> {
  StreamSubscription<LiveSyncEvent>? _liveSub;

  @override
  PaymentMethodsState build() {
    final live = ref.watch(liveSyncProvider);
    _liveSub?.cancel();
    _liveSub = live.events.listen((e) {
      if (e.type == 'payment_methods.updated') {
        _hydrate();
      }
    });
    ref.onDispose(() => _liveSub?.cancel());

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(_hydrate);
    }

    return const PaymentMethodsState(
      methods: [
        SavedPaymentMethod(
          id: 'demo-visa-7258',
          methodType: 'CARD',
          networkBrand: 'VISA',
          cardType: 'DEBIT',
          maskedIdentifier: '**** 7258',
          last4: '7258',
          holderName: 'SprintX Personal Card',
          expiryMonth: 1,
          expiryYear: 2032,
          isDefault: true,
          tokenRef: 'tok_prev_demo7258',
        ),
        SavedPaymentMethod(
          id: 'demo-mc-4895',
          methodType: 'CARD',
          networkBrand: 'MASTERCARD',
          cardType: 'CREDIT',
          maskedIdentifier: '**** 4895',
          last4: '4895',
          holderName: 'SprintX Business',
          expiryMonth: 1,
          expiryYear: 2029,
          isDefault: false,
          tokenRef: 'tok_prev_demo4895',
        ),
      ],
    );
  }

  Future<void> _hydrate() async {
    try {
      final dio = ref.read(dioProvider);
      final bpResp = await dio.get<Map<String, dynamic>>('/payments/billing-profile');
      final mResp = await dio.get<Map<String, dynamic>>('/payments/methods');

      BillingProfile nextBilling = state.billing;
      final bp = bpResp.data?['billing_profile'];
      if (bp is Map<String, dynamic>) {
        nextBilling = BillingProfile(
          countryCode: bp['country_code']?.toString() ?? 'IN',
          countryName: bp['country_name']?.toString() ?? 'India',
          currencyCode: bp['currency_code']?.toString() ?? 'INR',
          billingName: bp['billing_name']?.toString() ?? 'SprintX Guest',
          billingEmail: bp['billing_email']?.toString() ?? '',
          gstinOptional: bp['gstin_optional']?.toString(),
        );
      }

      List<SavedPaymentMethod> nextMethods = state.methods;
      final list = mResp.data?['methods'];
      if (list is List && list.isNotEmpty) {
        nextMethods = list.whereType<Map<String, dynamic>>().map((j) {
          return SavedPaymentMethod(
            id: j['id'].toString(),
            methodType: j['method_type']?.toString() ?? 'CARD',
            networkBrand: j['network_brand']?.toString() ?? 'VISA',
            cardType: j['card_type']?.toString(),
            maskedIdentifier: j['masked_identifier']?.toString() ?? '**** 0000',
            last4: j['last4']?.toString(),
            holderName: j['holder_name']?.toString() ?? '',
            expiryMonth: (j['expiry_month'] as num?)?.toInt(),
            expiryYear: (j['expiry_year'] as num?)?.toInt(),
            isDefault: j['is_default'] as bool? ?? false,
            tokenRef: j['token_ref']?.toString() ?? '',
            consentVersion: j['consent_version']?.toString() ?? 'RBI-CoFT-v1',
          );
        }).toList();
      }
      state = state.copyWith(billing: nextBilling, methods: nextMethods);
    } catch (_) {
      // Safe offline fallback: retain preview tokens.
    }
  }

  /// Adds an RBI-compliant tokenized card.
  /// CRITICAL: Callers MUST pass ONLY `last4` + `networkBrand` + `expiry` — NEVER full PAN or CVV!
  Future<SavedPaymentMethod> addTokenizedCard({
    required String networkBrand,
    required String last4,
    required String holderName,
    required int expiryMonth,
    required int expiryYear,
    required String cardType,
    required bool rbiConsent,
    bool setAsDefault = true,
  }) async {
    assert(rbiConsent, 'Explicit RBI tokenization consent is required.');
    final rand = math.Random().nextInt(999999).toString().padLeft(6, '0');
    final tok = 'tok_prev_$rand';
    var created = SavedPaymentMethod(
      id: 'local-$rand',
      methodType: 'CARD',
      networkBrand: networkBrand.toUpperCase(),
      cardType: cardType.toUpperCase(),
      maskedIdentifier: '**** $last4',
      last4: last4,
      holderName: holderName.trim(),
      expiryMonth: expiryMonth,
      expiryYear: expiryYear,
      isDefault: setAsDefault,
      tokenRef: tok,
    );

    final updated = [
      created,
      ...state.methods.map((m) => setAsDefault ? m.copyWith(isDefault: false) : m),
    ];
    state = state.copyWith(methods: updated);

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      try {
        final resp = await ref.read(dioProvider).post<Map<String, dynamic>>(
          '/payments/methods',
          data: {
            'method_type': 'CARD',
            'network_brand': created.networkBrand,
            'card_type': created.cardType,
            'last4': last4,
            'holder_name': created.holderName,
            'expiry_month': expiryMonth,
            'expiry_year': expiryYear,
            'token_ref': tok,
            'rbi_consent': true,
            'set_as_default': setAsDefault,
          },
        );
        final j = resp.data?['method'];
        if (j is Map<String, dynamic>) {
          final real = created = SavedPaymentMethod(
            id: j['id'].toString(),
            methodType: 'CARD',
            networkBrand: j['network_brand']?.toString() ?? created.networkBrand,
            cardType: j['card_type']?.toString() ?? created.cardType,
            maskedIdentifier: j['masked_identifier']?.toString() ?? created.maskedIdentifier,
            last4: j['last4']?.toString() ?? last4,
            holderName: j['holder_name']?.toString() ?? created.holderName,
            expiryMonth: expiryMonth,
            expiryYear: expiryYear,
            isDefault: j['is_default'] as bool? ?? setAsDefault,
            tokenRef: j['token_ref']?.toString() ?? tok,
          );
          state = state.copyWith(
            methods: [
              real,
              ...state.methods.where((m) => m.id != 'local-$rand'),
            ],
          );
        }
      } catch (_) {
        // Offline safe: retain local preview token.
      }
    }
    return created;
  }

  Future<void> setDefault(String id) async {
    state = state.copyWith(
      methods: state.methods.map((m) => m.copyWith(isDefault: m.id == id)).toList(),
    );
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest && !id.startsWith('demo-') && !id.startsWith('local-')) {
      unawaited(
        ref
            .read(dioProvider)
            .post<dynamic>('/payments/methods/$id/default')
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  Future<void> editLabel(String id, String newLabel) async {
    final trimmed = newLabel.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(
      methods: state.methods.map((m) => m.id == id ? m.copyWith(holderName: trimmed) : m).toList(),
    );
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest && !id.startsWith('demo-') && !id.startsWith('local-')) {
      unawaited(
        ref
            .read(dioProvider)
            .patch<dynamic>('/payments/methods/$id', data: {'holder_name': trimmed})
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  Future<void> deleteMethod(String id) async {
    final remaining = state.methods.where((m) => m.id != id).toList();
    if (remaining.isNotEmpty && !remaining.any((m) => m.isDefault)) {
      remaining[0] = remaining[0].copyWith(isDefault: true);
    }
    state = state.copyWith(methods: remaining);
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest && !id.startsWith('demo-') && !id.startsWith('local-')) {
      unawaited(
        ref
            .read(dioProvider)
            .delete<dynamic>('/payments/methods/$id')
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  Future<void> updateBillingProfile(BillingProfile next) async {
    state = state.copyWith(billing: next);
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      unawaited(
        ref.read(dioProvider).put<dynamic>(
          '/payments/billing-profile',
          data: {
            'country_code': next.countryCode,
            'country_name': next.countryName,
            'currency_code': next.currencyCode,
            'billing_name': next.billingName,
            'billing_email': next.billingEmail,
            'gstin_optional': next.gstinOptional,
          },
        ).then((_) {}, onError: (_) {}),
      );
    }
  }
}

final paymentMethodsProvider =
    NotifierProvider<PaymentMethodsNotifier, PaymentMethodsState>(
  PaymentMethodsNotifier.new,
);

