import 'package:flutter/material.dart';

import 'glass_dialogs.dart';

/// Centralized SprintX Trust, Safety, Privacy Policy & Terms helpers.
/// Single source of truth used by both Settings (`Privacy Policy`, `Terms & Conditions`)
/// and each module's 3-dots `⋮` menu (`Investors`, `Hubs`, `Events`, `Mentors`).
abstract final class SprintXPolicies {
  static void showPrivacyPolicy(BuildContext context) {
    showGlassGuidelinesDialog(
      context,
      categoryTag: 'Legal · v1.2',
      title: 'Privacy Policy',
      headerIcon: Icons.privacy_tip_rounded,
      accentColor: const Color(0xFF2563EB),
      rules: const [
        GlassRuleItem(
          icon: Icons.badge_outlined,
          color: Color(0xFF10B981),
          title: 'Minimal KYC & Masking',
          description:
              'Only masked last-4 Govt ID digits are persisted. Uploaded proofs stay encrypted in private storage for Admin verification only.',
        ),
        GlassRuleItem(
          icon: Icons.lock_outline_rounded,
          color: Color(0xFF7C3AED),
          title: 'Payments & OAuth Security',
          description:
              'Card numbers/CVV are never stored by SprintX. Google Calendar, Meet & Notion tokens stay encrypted server-side.',
        ),
        GlassRuleItem(
          icon: Icons.archive_outlined,
          color: Color(0xFFF59E0B),
          title: '90-Day Audit Retention',
          description:
              'Removed or terminated accounts keep an encrypted private audit snapshot for 90 days strictly for legal & safety compliance.',
        ),
      ],
      showEscalationCaution: false,
      confirmLabel: 'I Understand & Continue',
    );
  }

  static void showTermsAndConditions(BuildContext context) {
    showGlassGuidelinesDialog(
      context,
      categoryTag: 'Legal · v1.1',
      title: 'Terms & Conditions',
      headerIcon: Icons.gavel_rounded,
      accentColor: const Color(0xFF7C3AED),
      rules: const [
        GlassRuleItem(
          icon: Icons.verified_user_outlined,
          color: Color(0xFF10B981),
          title: 'Authentic Identity',
          description:
              'Founders, mentors, and investors must represent truthful credentials. Impersonation leads to immediate action.',
        ),
        GlassRuleItem(
          icon: Icons.currency_rupee_rounded,
          color: Color(0xFF0EA5E9),
          title: 'Refund & Fee Rules (INR)',
          description:
              'Events (BookMyShow policy): user cancel >24h ahead = 50% base refund (excl. GST); ≤24h = no refund; host cancel = 100% refund. Top mentors carry 15% fee; standard 10%.',
        ),
        GlassRuleItem(
          icon: Icons.handshake_outlined,
          color: Color(0xFFEC4899),
          title: 'Respectful Ecosystem Conduct',
          description:
              'Zero harassment, hate speech, unsolicited spam, or misleading fundraising claims across all SprintX spaces.',
        ),
      ],
      showEscalationCaution: true,
      confirmLabel: 'I Understand & Continue',
    );
  }

  static void showInvestorGuidelines(BuildContext context) {
    showGlassGuidelinesDialog(
      context,
      categoryTag: 'Investors · Guidelines',
      title: 'Investor Connect Guidelines',
      headerIcon: Icons.account_balance_rounded,
      accentColor: const Color(0xFF7C3AED),
      rules: const [
        GlassRuleItem(
          icon: Icons.verified_rounded,
          color: Color(0xFF10B981),
          title: 'Verified Investor Badges',
          description: 'Emerald check marks KYC-reviewed angels, syndicates & VC funds.',
        ),
        GlassRuleItem(
          icon: Icons.description_outlined,
          color: Color(0xFF0EA5E9),
          title: 'Crisp Pitch Etiquette',
          description: 'Include a clear 1-line traction summary & deck link when reaching out.',
        ),
        GlassRuleItem(
          icon: Icons.do_not_disturb_on_outlined,
          color: Color(0xFFEC4899),
          title: 'Zero Spam Policy',
          description: 'Respect reply windows and never send duplicate or irrelevant requests.',
        ),
      ],
      onViewFullPolicies: () => showTermsAndConditions(context),
    );
  }

  static void showHubGuidelines(BuildContext context) {
    showGlassGuidelinesDialog(
      context,
      categoryTag: 'Hubs · Conduct',
      title: 'Hub Partner Directory',
      headerIcon: Icons.hub_rounded,
      accentColor: const Color(0xFF0EA5E9),
      rules: const [
        GlassRuleItem(
          icon: Icons.location_on_outlined,
          color: Color(0xFF7C3AED),
          title: 'Live Map Navigation',
          description: 'Tap any pin or card to focus hub coordinates & copy Google Maps directions.',
        ),
        GlassRuleItem(
          icon: Icons.groups_outlined,
          color: Color(0xFF10B981),
          title: 'Cohort & Lab Access',
          description: 'Connect respectfully with incubators & accelerators for demo days and grants.',
        ),
        GlassRuleItem(
          icon: Icons.verified_user_outlined,
          color: Color(0xFFF59E0B),
          title: 'Authentic Applications',
          description: 'Fake startup profiles or misuse of hub passes leads to immediate removal.',
        ),
      ],
      onViewFullPolicies: () => showTermsAndConditions(context),
    );
  }

  static void showEventGuidelines(BuildContext context) {
    showGlassGuidelinesDialog(
      context,
      categoryTag: 'Events · Policy',
      title: 'Refund & Entry Policy',
      headerIcon: Icons.confirmation_number_rounded,
      accentColor: const Color(0xFF10B981),
      rules: const [
        GlassRuleItem(
          icon: Icons.qr_code_2_rounded,
          color: Color(0xFF7C3AED),
          title: 'QR Pass Check-In',
          description: 'Show your unique SprintX QR ticket at the venue entry desk; one scan per pass.',
        ),
        GlassRuleItem(
          icon: Icons.replay_rounded,
          color: Color(0xFF0EA5E9),
          title: '24-Hour Refund Rule',
          description:
              'User cancel >24h before start: 50% of base ticket price (excl. GST). ≤24h: no refund. Host cancel: 100% refund. Slots release immediately.',
        ),
        GlassRuleItem(
          icon: Icons.diversity_3_outlined,
          color: Color(0xFFEC4899),
          title: 'Safe Event Conduct',
          description: 'Harassment, unauthorized solicitation, or disruption leads to immediate ban.',
        ),
      ],
      onViewFullPolicies: () => showTermsAndConditions(context),
    );
  }

  static void showMentorGuidelines(BuildContext context) {
    showGlassGuidelinesDialog(
      context,
      categoryTag: 'Mentors · Policy',
      title: 'Refund & Mentorship Policy',
      headerIcon: Icons.workspace_premium_rounded,
      accentColor: const Color(0xFF7C3AED),
      rules: const [
        GlassRuleItem(
          icon: Icons.replay_rounded,
          color: Color(0xFF10B981),
          title: '>24h Full Refund',
          description: 'Cancellations more than 24 hrs before slot receive full refund & slot release.',
        ),
        GlassRuleItem(
          icon: Icons.schedule_rounded,
          color: Color(0xFFF59E0B),
          title: '<24h & Mentor Cancel',
          description: 'Within 24 hrs is non-refundable unless the mentor cancels (instant full refund).',
        ),
        GlassRuleItem(
          icon: Icons.video_call_rounded,
          color: Color(0xFF0EA5E9),
          title: 'Meet & Notion Sync',
          description: '1-on-1 Google Meet links & Notion session notes attach automatically after booking.',
        ),
      ],
      onViewFullPolicies: () => showTermsAndConditions(context),
    );
  }
}
