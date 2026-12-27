enum MembershipBillingCycle {
  monthly('MONTHLY', 'Monthly'),
  yearly('YEARLY', 'Yearly');

  const MembershipBillingCycle(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class MembershipPlan {
  const MembershipPlan({
    required this.code,
    required this.name,
    required this.tagline,
    required this.priceMonthlyInr,
    required this.priceYearlyInr,
    required this.features,
    required this.mentorFeeDiscountPct,
    this.badgeLabel,
    this.isActive = true,
    this.isFeatured = false,
  });

  final String code;
  final String name;
  final String tagline;
  final int priceMonthlyInr;
  final int priceYearlyInr;
  final List<String> features;
  final int mentorFeeDiscountPct;
  final String? badgeLabel;
  final bool isActive;
  final bool isFeatured;

  int priceFor(MembershipBillingCycle cycle) =>
      cycle == MembershipBillingCycle.yearly ? priceYearlyInr : priceMonthlyInr;

  int get yearlySavingsPct {
    if (priceMonthlyInr <= 0) return 0;
    final full = priceMonthlyInr * 12;
    if (full <= priceYearlyInr) return 0;
    return ((full - priceYearlyInr) * 100 / full).round();
  }

  MembershipPlan copyWith({
    String? name,
    String? tagline,
    int? priceMonthlyInr,
    int? priceYearlyInr,
    List<String>? features,
    int? mentorFeeDiscountPct,
    String? badgeLabel,
    bool? isActive,
    bool? isFeatured,
  }) {
    return MembershipPlan(
      code: code,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      priceMonthlyInr: priceMonthlyInr ?? this.priceMonthlyInr,
      priceYearlyInr: priceYearlyInr ?? this.priceYearlyInr,
      features: features ?? this.features,
      mentorFeeDiscountPct: mentorFeeDiscountPct ?? this.mentorFeeDiscountPct,
      badgeLabel: badgeLabel ?? this.badgeLabel,
      isActive: isActive ?? this.isActive,
      isFeatured: isFeatured ?? this.isFeatured,
    );
  }
}

class MembershipPriceQuote {
  const MembershipPriceQuote({
    required this.plan,
    required this.cycle,
    required this.baseAmountInr,
    required this.discountInr,
    required this.subtotalInr,
    required this.gstInr,
    required this.totalInr,
    this.appliedPromo,
    this.promoMessage,
  });

  final MembershipPlan plan;
  final MembershipBillingCycle cycle;
  final int baseAmountInr;
  final int discountInr;
  final int subtotalInr;
  final int gstInr;
  final int totalInr;
  final String? appliedPromo;
  final String? promoMessage;
}

class MembershipInvoice {
  const MembershipInvoice({
    required this.invoiceNumber,
    required this.planName,
    required this.cycleLabel,
    required this.baseAmountInr,
    required this.discountInr,
    required this.gstInr,
    required this.totalInr,
    required this.paymentMethod,
    required this.provider,
    required this.createdAt,
    this.promoCode,
  });

  final String invoiceNumber;
  final String planName;
  final String cycleLabel;
  final int baseAmountInr;
  final int discountInr;
  final int gstInr;
  final int totalInr;
  final String paymentMethod;
  final String provider;
  final DateTime createdAt;
  final String? promoCode;
}

class SprintXBadgeItem {
  const SprintXBadgeItem({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.unlocked,
  });

  final String code;
  final String title;
  final String subtitle;
  final bool unlocked;
}
