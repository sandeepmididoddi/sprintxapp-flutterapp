import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../auth/application/auth_providers.dart';
import '../../payments/domain/payment_methods_models.dart';
import '../../payments/presentation/payment_methods_screen.dart';
import '../application/membership_providers.dart';
import '../domain/membership_models.dart';
import 'payment_result_screen.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

Future<void> showMembershipPlansSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _MembershipPlansSheet(),
  );
}

class _MembershipPlansSheet extends ConsumerStatefulWidget {
  const _MembershipPlansSheet();

  @override
  ConsumerState<_MembershipPlansSheet> createState() => _MembershipPlansSheetState();
}

class _MembershipPlansSheetState extends ConsumerState<_MembershipPlansSheet> {
  MembershipBillingCycle _cycle = MembershipBillingCycle.monthly;

  @override
  Widget build(BuildContext context) {
    final mem = ref.watch(membershipProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activePlans = mem.plans.where((p) => p.isActive).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: GlassContainer(
            borderRadius: 28,
            blurSigma: 26,
            boxShadow: const [],
            tintColor: isDark
                ? const Color(0xFF0A0A16).withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.95),
            borderColor: isDark
                ? Colors.white.withValues(alpha: 0.22)
                : const Color(0xFF7C3AED).withValues(alpha: 0.22),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Column(
                      children: [
                        const Text(
                          'SprintX Membership',
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Unlock mentor fee discounts, badges & priority connects',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Monthly / Yearly toggle
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: MembershipBillingCycle.values.map((c) {
                              final selected = _cycle == c;
                              return InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => setState(() => _cycle = c),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: selected
                                        ? const Color(0xFF7C3AED)
                                        : Colors.transparent,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        c.label,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? Colors.white
                                              : (isDark ? Colors.white70 : Colors.black87),
                                        ),
                                      ),
                                      if (c == MembershipBillingCycle.yearly) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF16A34A),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Text(
                                            'SAVE 30%',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                      itemCount: activePlans.length + (mem.invoices.isEmpty ? 0 : 1),
                      itemBuilder: (ctx, idx) {
                        if (idx == activePlans.length) {
                          return _RecentInvoicesCard(invoices: mem.invoices);
                        }
                        final plan = activePlans[idx];
                        final isCurrent = mem.activePlanCode == plan.code;
                        final price = plan.priceFor(_cycle);
                        final perLabel =
                            _cycle == MembershipBillingCycle.yearly ? '/yr' : '/mo';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: plan.isFeatured
                                ? const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [Color(0xFF1E1B4B), Color(0xFF4C1D95)],
                                  )
                                : null,
                            color: plan.isFeatured
                                ? null
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : const Color(0xFFF8FAFC)),
                            border: Border.all(
                              color: plan.isFeatured
                                  ? const Color(0xFFA78BFA)
                                  : (isCurrent
                                      ? const Color(0xFF16A34A)
                                      : (isDark
                                          ? Colors.white.withValues(alpha: 0.14)
                                          : const Color(0xFFE2E8F0))),
                              width: plan.isFeatured || isCurrent ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        plan.name,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: plan.isFeatured
                                              ? Colors.white
                                              : (isDark ? Colors.white : Colors.black87),
                                        ),
                                      ),
                                      if (plan.isFeatured) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF7C3AED),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Text(
                                            'MOST POPULAR',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    price == 0 ? '₹0' : '₹$price$perLabel',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: plan.isFeatured
                                          ? const Color(0xFFE9D5FF)
                                          : (isDark ? Colors.white : const Color(0xFF4C1D95)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                plan.tagline,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: plan.isFeatured
                                      ? Colors.white70
                                      : (isDark ? Colors.white60 : Colors.black54),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...plan.features.map(
                                (f) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 15,
                                        color: plan.isFeatured
                                            ? const Color(0xFF4ADE80)
                                            : const Color(0xFF16A34A),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          f,
                                          style: TextStyle(
                                            fontSize: 12.2,
                                            color: plan.isFeatured
                                                ? Colors.white.withValues(alpha: 0.92)
                                                : (isDark ? Colors.white70 : Colors.black87),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: isCurrent
                                    ? OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: plan.isFeatured
                                              ? Colors.white
                                              : const Color(0xFF16A34A),
                                          side: BorderSide(
                                            color: plan.isFeatured
                                                ? Colors.white54
                                                : const Color(0xFF16A34A),
                                          ),
                                        ),
                                        onPressed: mem.isPaid && mem.autoRenew
                                            ? () {
                                                ref
                                                    .read(membershipProvider.notifier)
                                                    .disableAutoRenew();
                                                showSprintXSnack(context, 'Auto-renew disabled. Access continues until period end.');
                                              }
                                            : null,
                                        child: Text(
                                          mem.isPaid
                                              ? (mem.autoRenew
                                                  ? 'Current Plan · Cancel Auto-Renew'
                                                  : 'Active (Auto-Renew Off)')
                                              : 'Current Plan',
                                        ),
                                      )
                                    : ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: plan.isFeatured
                                              ? Colors.white
                                              : const Color(0xFF7C3AED),
                                          foregroundColor: plan.isFeatured
                                              ? const Color(0xFF3B0764)
                                              : Colors.white,
                                        ),
                                        onPressed: () {
                                          final rootNav = Navigator.of(context);
                                          final memNotifier = ref.read(membershipProvider.notifier);
                                          final draftEmail = ref.read(onboardingDraftProvider).email;
                                          rootNav.pop();
                                          if (price == 0) {
                                            final quote = memNotifier.quotePrice(
                                              plan: plan,
                                              cycle: _cycle,
                                              promoCode: '',
                                            );
                                            memNotifier.activatePlan(
                                              quote: quote,
                                              paymentMethod: 'Free Tier',
                                            );
                                            showSprintXSnack(context, 'Switched to Free plan.');
                                            return;
                                          }
                                          rootNav.push(
                                            MaterialPageRoute<void>(
                                              builder: (payCtx) => PaymentMethodsScreen(
                                                intent: PaymentIntent(
                                                  purpose: PaymentPurpose.membership,
                                                  title: '${plan.name} Membership',
                                                  subtitle: '${_cycle.label} · AutoPay eligible',
                                                  referenceId: plan.code,
                                                  baseAmountInr: price,
                                                  defaultEmail: draftEmail,
                                                  promos: const [
                                                    PaymentPromo(
                                                        code: 'NYMEM25',
                                                        label: '25% OFF Launch',
                                                        isPercent: true,
                                                        value: 25),
                                                    PaymentPromo(
                                                        code: 'PRO500',
                                                        label: '₹500 OFF Pro',
                                                        isPercent: false,
                                                        value: 500),
                                                  ],
                                                  onConfirmCheckout: (res) async {
                                                    final nav = Navigator.of(payCtx);
                                                    MembershipInvoice? inv;
                                                    if (res.outcome == PaymentOutcome.success) {
                                                      final q = memNotifier.quotePrice(
                                                        plan: plan,
                                                        cycle: _cycle,
                                                        promoCode: res.promoCode ?? '',
                                                      );
                                                      inv = memNotifier.activatePlan(
                                                        quote: q,
                                                        paymentMethod: res.paymentMethodLabel,
                                                      );
                                                    }
                                                    await nav.push(
                                                      MaterialPageRoute<void>(
                                                        builder: (_) => PaymentResultScreen(
                                                          outcome: res.outcome,
                                                          planName: plan.name,
                                                          amountInr: res.totalInr,
                                                          paymentMethod: res.paymentMethodLabel,
                                                          isAutoPay: res.isAutoPay,
                                                          invoice: inv,
                                                          latencySeconds: res.latencySeconds,
                                                        ),
                                                      ),
                                                    );
                                                    if (res.outcome == PaymentOutcome.success) {
                                                      nav.pop();
                                                    }
                                                  },
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          price == 0
                                              ? 'Switch to Free'
                                              : 'Upgrade to ${plan.name}',
                                          style: const TextStyle(fontWeight: FontWeight.w800),
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecentInvoicesCard extends StatelessWidget {
  const _RecentInvoicesCard({required this.invoices});

  final List<MembershipInvoice> invoices;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Billing History',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...invoices.take(5).map(
                (inv) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${inv.planName} (${inv.cycleLabel})',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${inv.invoiceNumber} · ${inv.paymentMethod}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '₹${inv.totalInr}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
