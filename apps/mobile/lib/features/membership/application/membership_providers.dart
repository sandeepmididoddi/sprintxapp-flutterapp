import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/auth_header.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';
import '../domain/membership_models.dart';

const List<MembershipPlan> kDefaultMembershipPlans = [
  MembershipPlan(
    code: 'free',
    name: 'Free',
    tagline: 'Start your SprintX founder journey',
    priceMonthlyInr: 0,
    priceYearlyInr: 0,
    features: [
      'Ecosystem feed & community discovery',
      'Create up to 2 Innovation Sprints',
      'Browse Verified Mentors & Events',
      'Standard community support',
    ],
    mentorFeeDiscountPct: 0,
  ),
  MembershipPlan(
    code: 'pro',
    name: 'Pro',
    tagline: 'Built for active founders & builders',
    priceMonthlyInr: 299,
    priceYearlyInr: 2499,
    features: [
      'Verified Pro badge on profile & feed',
      '10% off platform fee on mentor slots',
      'Unlimited Innovation Sprints & pitch sheets',
      'Priority event RSVPs & investor connects',
      'All 4I Gem covers & future Pro avatars',
    ],
    mentorFeeDiscountPct: 10,
    badgeLabel: 'PRO',
    isFeatured: true,
  ),
  MembershipPlan(
    code: 'scale',
    name: 'Scale',
    tagline: 'For startups raising & mentoring at scale',
    priceMonthlyInr: 799,
    priceYearlyInr: 6999,
    features: [
      'Everything in SprintX Pro',
      '15% off platform fee on mentor slots',
      'Featured startup placement in Trending',
      'Dedicated investor intro requests',
      'Analytics exports & priority concierge',
    ],
    mentorFeeDiscountPct: 15,
    badgeLabel: 'SCALE',
  ),
];

/// Promo rules mirroring `OfferScope.MEMBERSHIP` in Admin Portal (`apps/admin`).
const Map<String, ({String label, bool isPercent, int value})> kLocalMembershipPromos = {
  'NYMEM25': (label: 'New Year Membership Pass (25% off)', isPercent: true, value: 25),
  'PRO500': (label: 'Founder Annual Upgrade (₹500 off)', isPercent: false, value: 500),
  'LAUNCH20': (label: 'Launch Special (20% off)', isPercent: true, value: 20),
};

class MembershipState {
  const MembershipState({
    this.plans = kDefaultMembershipPlans,
    this.activePlanCode = 'free',
    this.activeCycle = MembershipBillingCycle.monthly,
    this.autoRenew = false,
    this.renewalDate,
    this.invoices = const [],
    this.earnedBadgeCodes = const {'early_adopter', 'verified_email'},
  });

  final List<MembershipPlan> plans;
  final String activePlanCode;
  final MembershipBillingCycle activeCycle;
  final bool autoRenew;
  final DateTime? renewalDate;
  final List<MembershipInvoice> invoices;
  final Set<String> earnedBadgeCodes;

  MembershipPlan get activePlan =>
      plans.where((p) => p.code == activePlanCode).firstOrNull ?? plans.first;

  bool get isPaid => activePlanCode != 'free';

  List<SprintXBadgeItem> get allBadges => [
        SprintXBadgeItem(
          code: 'verified_email',
          title: 'Verified Member',
          subtitle: 'Confirmed SprintX identity',
          unlocked: earnedBadgeCodes.contains('verified_email'),
        ),
        SprintXBadgeItem(
          code: 'early_adopter',
          title: 'Early Founder',
          subtitle: 'Joined during SprintX Pilot',
          unlocked: earnedBadgeCodes.contains('early_adopter'),
        ),
        SprintXBadgeItem(
          code: 'plan_pro',
          title: 'SprintX Pro',
          subtitle: 'Active Pro membership tier',
          unlocked: earnedBadgeCodes.contains('plan_pro') || activePlanCode == 'pro',
        ),
        SprintXBadgeItem(
          code: 'plan_scale',
          title: 'SprintX Scale',
          subtitle: 'Active Scale membership tier',
          unlocked: earnedBadgeCodes.contains('plan_scale') || activePlanCode == 'scale',
        ),
        SprintXBadgeItem(
          code: 'gem_4i',
          title: '4I Path Explorer',
          subtitle: 'Completed Inspire → Impact onboarding',
          unlocked: earnedBadgeCodes.contains('gem_4i') || true,
        ),
      ];

  MembershipState copyWith({
    List<MembershipPlan>? plans,
    String? activePlanCode,
    MembershipBillingCycle? activeCycle,
    bool? autoRenew,
    DateTime? renewalDate,
    List<MembershipInvoice>? invoices,
    Set<String>? earnedBadgeCodes,
  }) {
    return MembershipState(
      plans: plans ?? this.plans,
      activePlanCode: activePlanCode ?? this.activePlanCode,
      activeCycle: activeCycle ?? this.activeCycle,
      autoRenew: autoRenew ?? this.autoRenew,
      renewalDate: renewalDate ?? this.renewalDate,
      invoices: invoices ?? this.invoices,
      earnedBadgeCodes: earnedBadgeCodes ?? this.earnedBadgeCodes,
    );
  }
}

class MembershipNotifier extends Notifier<MembershipState> {
  StreamSubscription<LiveSyncEvent>? _wsSub;

  @override
  MembershipState build() {
    final live = ref.watch(liveSyncProvider);
    _wsSub?.cancel();
    _wsSub = live.events.listen(_handleLiveEvent);
    ref.onDispose(() => _wsSub?.cancel());

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(_hydrateFromApi);
    }
    return const MembershipState();
  }

  Future<void> _hydrateFromApi() async {
    try {
      final dio = ref.read(dioProvider);
      final plansResp = await dio.get<dynamic>('/memberships/plans');
      final rawPlans = plansResp.data is List
          ? plansResp.data as List
          : (plansResp.data is Map ? (plansResp.data['plans'] as List?) : null);
      if (rawPlans != null && rawPlans.isNotEmpty) {
        final next = state.plans.map((local) {
          final match = rawPlans
              .whereType<Map<String, dynamic>>()
              .where((r) => r['code']?.toString() == local.code)
              .firstOrNull;
          if (match == null) return local;
          return local.copyWith(
            name: match['name']?.toString(),
            priceMonthlyInr: (match['price_monthly_inr'] as num?)?.toInt(),
            priceYearlyInr: (match['price_yearly_inr'] as num?)?.toInt(),
            mentorFeeDiscountPct: (match['mentor_fee_discount_pct'] as num?)?.toInt(),
            isActive: match['is_active'] as bool?,
          );
        }).toList();
        state = state.copyWith(plans: next);
      }

      final auth = await getFirebaseAuthOptions();
      if (auth == null) return;
      final meResp = await dio.get<Map<String, dynamic>>('/me/membership', options: auth);
      final data = meResp.data;
      if (data == null) return;
      final activeCode = data['active_plan'] is Map
          ? data['active_plan']['code']?.toString()
          : data['plan_code']?.toString();
      if (activeCode != null && activeCode.isNotEmpty) {
        state = state.copyWith(
          activePlanCode: activeCode,
          autoRenew: data['auto_renew'] as bool? ?? state.autoRenew,
        );
      }
    } catch (_) {
      // Safe offline fallback: retain default INR tiers.
    }
  }

  void _handleLiveEvent(LiveSyncEvent event) {
    if (event.type == 'membership.plans_updated') {
      final p = event.payload;
      final code = p['code']?.toString();
      if (code == null) return;
      final updated = state.plans.map((plan) {
        if (plan.code != code) return plan;
        return plan.copyWith(
          name: p['name']?.toString(),
          priceMonthlyInr: (p['price_monthly_inr'] as num?)?.toInt(),
          priceYearlyInr: (p['price_yearly_inr'] as num?)?.toInt(),
          mentorFeeDiscountPct: (p['mentor_fee_discount_pct'] as num?)?.toInt(),
          isActive: p['is_active'] as bool?,
        );
      }).toList();
      state = state.copyWith(plans: updated);
    }
  }

  MembershipPriceQuote quotePrice({
    required MembershipPlan plan,
    required MembershipBillingCycle cycle,
    String? promoCode,
  }) {
    final base = plan.priceFor(cycle);
    int discount = 0;
    String? applied;
    String? note;

    final raw = (promoCode ?? '').trim().toUpperCase();
    if (raw.isNotEmpty && base > 0) {
      final rule = kLocalMembershipPromos[raw];
      if (rule == null) {
        note = 'Invalid membership promo code';
      } else {
        discount = rule.isPercent ? (base * rule.value / 100).round() : rule.value;
        if (discount > base) discount = base;
        applied = raw;
        note = rule.label;
      }
    }
    final subtotal = (base - discount).clamp(0, base);
    final gst = subtotal > 0 ? (subtotal * 18 / 100).round() : 0;
    return MembershipPriceQuote(
      plan: plan,
      cycle: cycle,
      baseAmountInr: base,
      discountInr: discount,
      subtotalInr: subtotal,
      gstInr: gst,
      totalInr: subtotal + gst,
      appliedPromo: applied,
      promoMessage: note,
    );
  }

  MembershipInvoice activatePlan({
    required MembershipPriceQuote quote,
    required String paymentMethod,
  }) {
    final now = DateTime.now();
    final days = quote.cycle == MembershipBillingCycle.yearly ? 365 : 30;
    final inv = MembershipInvoice(
      invoiceNumber: 'SX-${now.year}-${(now.millisecondsSinceEpoch % 900000) + 100000}',
      planName: quote.plan.name,
      cycleLabel: quote.cycle.label,
      baseAmountInr: quote.baseAmountInr,
      discountInr: quote.discountInr,
      gstInr: quote.gstInr,
      totalInr: quote.totalInr,
      paymentMethod: paymentMethod,
      provider: 'PREVIEW',
      createdAt: now,
      promoCode: quote.appliedPromo,
    );
    final nextBadges = {...state.earnedBadgeCodes};
    if (quote.plan.code == 'pro') nextBadges.add('plan_pro');
    if (quote.plan.code == 'scale') {
      nextBadges.add('plan_pro');
      nextBadges.add('plan_scale');
    }
    state = state.copyWith(
      activePlanCode: quote.plan.code,
      activeCycle: quote.cycle,
      autoRenew: quote.plan.code != 'free',
      renewalDate: quote.plan.code == 'free' ? null : now.add(Duration(days: days)),
      invoices: [inv, ...state.invoices],
      earnedBadgeCodes: nextBadges,
    );

    unawaited(() async {
      try {
        final auth = await getFirebaseAuthOptions();
        if (auth == null) return;
        await ref.read(dioProvider).post<dynamic>(
              '/me/membership/checkout',
              data: {
                'plan_code': quote.plan.code,
                'billing_cycle':
                    quote.cycle == MembershipBillingCycle.yearly ? 'YEARLY' : 'MONTHLY',
                if (quote.appliedPromo != null) 'promo_code': quote.appliedPromo,
              },
              options: auth,
            );
      } catch (_) {
        // Offline safe fallback.
      }
    }());
    return inv;
  }

  void disableAutoRenew() {
    state = state.copyWith(autoRenew: false);
    unawaited(() async {
      try {
        final auth = await getFirebaseAuthOptions();
        if (auth == null) return;
        await ref.read(dioProvider).post<dynamic>('/me/membership/cancel', options: auth);
      } catch (_) {
        // Offline safe fallback.
      }
    }());
  }
}

final membershipProvider = NotifierProvider<MembershipNotifier, MembershipState>(
  MembershipNotifier.new,
);
