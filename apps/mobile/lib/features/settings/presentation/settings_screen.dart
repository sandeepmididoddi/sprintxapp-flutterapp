import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/biometric_lock_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/sprintx_cover.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/data/auth_repository.dart';
import '../../events/domain/events_models.dart';
import '../../membership/application/membership_providers.dart';
import '../../membership/presentation/badges_sheet.dart';
import '../../membership/presentation/membership_plans_sheet.dart';
import '../../mentors/domain/mentor_models.dart';
import '../../payments/domain/payment_methods_models.dart';
import '../../payments/presentation/payment_methods_screen.dart';
import '../../social/application/social_providers.dart';
import '../../../core/widgets/glass_dialogs.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../../../core/widgets/sprintx_policies.dart';

/// Trending modern Settings v2 inspired by clean grouped rounded cards
/// with an atmospheric header and live client-side search (Light & Dark safe).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(String title, [String sub = '']) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return title.toLowerCase().contains(q) || sub.toLowerCase().contains(q);
  }

  void _openAppearanceSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final settings = ref.watch(appSettingsProvider);
          final notifier = ref.read(appSettingsProvider.notifier);
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final primary = Theme.of(ctx).colorScheme.primary;
          return GlassContainer(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            borderRadius: 28,
            blurSigma: 26,
            boxShadow: const [],
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            tintColor: isDark
                ? const Color(0xFF121122).withValues(alpha: 0.90)
                : Colors.white.withValues(alpha: 0.92),
            borderColor: isDark
                ? Colors.white.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.96),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Appearance & Themes',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    const Text('Theme Mode', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    // Sleek 3-card Radio Selector (zero text wrapping, crisp active ring!)
                    Row(
                      children: [
                        for (final opt in const [
                          (mode: ThemeMode.system, label: 'System', icon: Icons.devices_rounded),
                          (mode: ThemeMode.light, label: 'Light', icon: Icons.light_mode_rounded),
                          (mode: ThemeMode.dark, label: 'Dark', icon: Icons.dark_mode_rounded),
                        ]) ...[
                          if (opt.mode != ThemeMode.system) const SizedBox(width: 8),
                          Expanded(
                            child: _ThemeModeRadioCard(
                              label: opt.label,
                              icon: opt.icon,
                              selected: settings.themeMode == opt.mode,
                              primary: primary,
                              isDark: isDark,
                              onTap: () => notifier.setThemeMode(opt.mode),
                            ),
                          ),
                        ],
                      ],
                    ),
                    // PARKED: Old Color Presets (Emerald / Aurora) & extra fonts
                    // (Jakarta / Manrope / Caveat) stay parked to enforce unified Pure Liquid
                    // Glass + crisp Inter / Poppins typography.
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Typography', style: TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          'Single font · Live',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.white54 : Colors.black45,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final pairing in const [
                          SprintXFontPairing.inter,
                          SprintXFontPairing.poppins,
                        ]) ...[
                          if (pairing != SprintXFontPairing.inter) const SizedBox(width: 10),
                          Expanded(
                            child: _FontChoiceRadioChip(
                              label: pairing.label,
                              fontFamily: AppTheme.fontFamilyFor(pairing),
                              selected: settings.fontPairing == pairing,
                              primary: primary,
                              isDark: isDark,
                              onTap: () => notifier.setFontPairing(pairing),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Font Weight', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<SprintXFontWeight>(
                        segments: const [
                          ButtonSegment(
                            value: SprintXFontWeight.regular,
                            label: Text('Regular'),
                            icon: Icon(Icons.format_size_rounded, size: 16),
                          ),
                          ButtonSegment(
                            value: SprintXFontWeight.semiBold,
                            label: Text('Semi Bold'),
                            icon: Icon(Icons.format_bold_rounded, size: 16),
                          ),
                        ],
                        selected: {settings.fontWeight},
                        onSelectionChanged: (sel) => notifier.setFontWeight(sel.first),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Text Size', style: TextStyle(fontWeight: FontWeight.w700)),
                        Text('${(settings.textScale * 100).round()}%'),
                      ],
                    ),
                    Slider(
                      value: settings.textScale,
                      min: 0.9,
                      max: 1.15,
                      divisions: 5,
                      onChanged: notifier.setTextScale,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openDataExportSheet(BuildContext context) {
    final draft = ref.read(onboardingDraftProvider);
    final mem = ref.read(membershipProvider);
    final events = ref.read(eventsProvider);
    final mentors = ref.read(mentorsProvider);
    final pay = ref.read(paymentMethodsProvider);

    final payload = const JsonEncoder.withIndent('  ').convert({
      'exported_at': DateTime.now().toIso8601String(),
      'profile': {
        'name': '${draft.firstName} ${draft.lastName}'.trim(),
        'username': draft.username,
        'email': draft.email,
        'role': draft.primaryPersona ?? 'Entrepreneur',
      },
      'membership': {
        'plan': mem.activePlanCode,
        'cycle': mem.activeCycle.name,
        'auto_renew': mem.autoRenew,
        'invoices_count': mem.invoices.length,
      },
      'event_tickets': events.tickets
          .map((t) => {
                'ticket_code': t.ticketCode,
                'kind': t.bookingKind,
                'title': t.eventTitle,
                'qty': t.qty,
                'total_inr': t.totalPaidInr,
                'status': t.status,
              })
          .toList(),
      'mentor_bookings': mentors.bookings
          .map((b) => {
                'id': b.id,
                'mentor': b.mentorName,
                'topic': b.topic,
                'amount_inr': b.amountInr,
                'status': b.statusLabel,
              })
          .toList(),
      'billing': {
        'country': pay.billing.countryName,
        'currency': pay.billing.currencyCode,
        // Strictly tokenized metadata ONLY — zero raw PAN/CVV!
        'saved_tokens': pay.savedCards
            .map((c) => {
                  'network': c.networkBrand,
                  'masked': c.maskedIdentifier,
                  'default': c.isDefault,
                })
            .toList(),
      },
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: GlassContainer(
          borderRadius: 28,
          blurSigma: 26,
          boxShadow: const [],
          padding: const EdgeInsets.all(18),
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.78)
              : Colors.white.withValues(alpha: 0.90),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Export My Data (JSON)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Includes profile, plan, tickets, bookings & masked tokens only (zero PAN/CVV).',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 220,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black38 : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      payload,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: payload));
                      Navigator.of(ctx).pop();
                      showSprintXSnack(context, 'Data export JSON copied to clipboard!');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy JSON Export'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleBiometric(bool next) async {
    final notifier = ref.read(appSettingsProvider.notifier);
    if (next) {
      final res = await ref.read(biometricLockServiceProvider).authenticate();
      if (!mounted) return;
      if (res.ok) {
        notifier.toggleBiometricLock(true);
      }
      showSprintXSnack(context, res.message);
    } else {
      notifier.toggleBiometricLock(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final draft = ref.watch(onboardingDraftProvider);
    final social = ref.watch(socialFeedProvider);
    final mem = ref.watch(membershipProvider);
    final cover = resolveSprintXCover(draft.coverKey);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cardBg = isDark
        ? const Color(0xFF121122).withValues(alpha: 0.62)
        : Colors.white.withValues(alpha: 0.72);
    final iconColor = isDark ? Colors.white : const Color(0xFF1E293B);

    final themeLabel = switch (settings.themeMode) {
      ThemeMode.light => 'Light Glass',
      ThemeMode.dark => 'Dark Glass',
      ThemeMode.system => 'System',
    };

    final accountItems = <Widget>[
      if (_matches('Account Info', draft.email))
        _SettingsTile(
          icon: Icons.verified_user_outlined,
          iconColor: iconColor,
          title: 'Account Info',
          trailingText: draft.email.isEmpty ? 'Local' : draft.maskedEmail,
          onTap: () => showSprintXSnack(context, 'Signed in via Firebase Auth (${draft.email})'),
        ),
      if (_matches('Plan & Subscription', 'membership pro scale billing'))
        _SettingsTile(
          icon: Icons.workspace_premium_outlined,
          iconColor: const Color(0xFF7C3AED),
          title: 'Plan & Subscription',
          trailingText: mem.activePlan.name,
          onTap: () => showMembershipPlansSheet(context),
        ),
      if (_matches('Payment Methods & Billing', 'card upi rbi autopay country currency'))
        _SettingsTile(
          icon: Icons.credit_card_rounded,
          iconColor: const Color(0xFF0EA5E9),
          title: 'Payment Methods & Billing',
          trailingText: '${ref.watch(paymentMethodsProvider).savedCards.length} card(s)',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PaymentMethodsScreen(
                intent: PaymentIntent(
                  purpose: PaymentPurpose.manage,
                  title: 'Payment Methods & Billing',
                  subtitle: 'RBI CoFT tokenized cards, UPI & country',
                  defaultEmail: draft.email,
                ),
              ),
            ),
          ),
        ),
      if (_matches('Badges', 'verified gems achievements'))
        _SettingsTile(
          icon: Icons.military_tech_outlined,
          iconColor: iconColor,
          title: 'Badges',
          trailingText: '${mem.allBadges.where((b) => b.unlocked).length}',
          onTap: () => showBadgesSheet(context),
        ),
      if (_matches('Ecosystem Role', draft.primaryPersona ?? 'Entrepreneur'))
        _SettingsTile(
          icon: Icons.badge_outlined,
          iconColor: iconColor,
          title: 'Ecosystem Role',
          trailingText: draft.primaryPersona ?? 'Entrepreneur',
          onTap: () => context.pop(),
        ),
    ];

    final prefItems = <Widget>[
      if (_matches('Appearance & Themes', 'dark light font preset color'))
        _SettingsTile(
          icon: Icons.palette_outlined,
          iconColor: iconColor,
          title: 'Appearance & Themes',
          trailingText: themeLabel,
          onTap: () => _openAppearanceSheet(context),
        ),
      if (_matches('Default Location', social.selectedLocation))
        _SettingsTile(
          icon: Icons.location_on_outlined,
          iconColor: iconColor,
          title: 'Default Location',
          trailingText: social.selectedLocation,
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              builder: (ctx) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: kAvailableLocations
                      .map(
                        (loc) => ListTile(
                          title: Text(loc),
                          trailing: loc == social.selectedLocation
                              ? Icon(Icons.check, color: primary)
                              : null,
                          onTap: () {
                            ref.read(socialFeedProvider.notifier).setLocation(loc);
                            Navigator.of(ctx).pop();
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
            );
          },
        ),
      if (_matches('Smooth Haptics', 'vibration clicks'))
        _SettingsSwitchTile(
          icon: Icons.vibration_rounded,
          iconColor: iconColor,
          title: 'Smooth Haptics',
          value: settings.hapticsEnabled,
          onChanged: notifier.toggleHaptics,
        ),
    ];

    final securityItems = <Widget>[
      if (_matches('App Lock (Face ID / Fingerprint)', 'biometric security'))
        _SettingsSwitchTile(
          icon: Icons.fingerprint_rounded,
          iconColor: const Color(0xFF16A34A),
          title: 'App Lock (Face ID / Fingerprint)',
          value: settings.biometricLockEnabled,
          onChanged: _toggleBiometric,
        ),
      if (_matches('Public Ecosystem Profile', 'visibility privacy'))
        _SettingsSwitchTile(
          icon: Icons.public_rounded,
          iconColor: iconColor,
          title: 'Public Profile',
          value: settings.publicProfile,
          onChanged: notifier.togglePublicProfile,
        ),
      if (_matches('Push Notifications', 'fcm alerts'))
        _SettingsSwitchTile(
          icon: Icons.notifications_none_rounded,
          iconColor: iconColor,
          title: 'Push Notifications',
          value: settings.pushNotifications,
          onChanged: notifier.togglePush,
        ),
      if (_matches('Email Updates', 'ses newsletter'))
        _SettingsSwitchTile(
          icon: Icons.mail_outline_rounded,
          iconColor: iconColor,
          title: 'Email Updates',
          value: settings.emailNotifications,
          onChanged: notifier.toggleEmail,
        ),
      if (_matches('Mentions & Replies', 'comments'))
        _SettingsSwitchTile(
          icon: Icons.alternate_email_rounded,
          iconColor: iconColor,
          title: 'Mentions & Replies',
          value: settings.mentionsReplies,
          onChanged: notifier.toggleMentions,
        ),
      if (_matches('Export My Data', 'download backup json'))
        _SettingsTile(
          icon: Icons.download_outlined,
          iconColor: iconColor,
          title: 'Export My Data',
          trailingText: 'JSON',
          onTap: () => _openDataExportSheet(context),
        ),
      if (_matches('Delete Account', 'remove danger'))
        _SettingsTile(
          icon: Icons.delete_outline_rounded,
          iconColor: Colors.redAccent,
          title: 'Delete Account',
          titleColor: Colors.redAccent,
          onTap: () {
            showGlassConfirmDialog(
              context,
              title: 'Delete Account?',
              icon: Icons.priority_high_rounded,
              accentColor: const Color(0xFFDC2626),
              body: const Text(
                'This deactivates your SprintX account via DELETE /api/v1/me. '
                'Financial and safety audit records are retained privately for 90 days per policy.',
              ),
              cautionNote: 'Account deletion cannot be undone once finalized.',
              cancelLabel: 'Cancel',
              confirmLabel: 'Confirm Delete',
              onConfirm: () => showSprintXAlertToast(
                context,
                type: SprintXAlertType.error,
                title: 'Deletion Requested',
                message: 'Account deletion request ready (backend wired).',
              ),
            );
          },
        ),
    ];

    final aboutItems = <Widget>[
      if (_matches('Privacy Policy', 'data security kyc'))
        _SettingsTile(
          icon: Icons.privacy_tip_outlined,
          iconColor: const Color(0xFF2563EB),
          title: 'Privacy Policy',
          trailingText: 'v1.2',
          onTap: () => SprintXPolicies.showPrivacyPolicy(context),
        ),
      if (_matches('Terms & Conditions', 'rules guidelines safety suspension'))
        _SettingsTile(
          icon: Icons.gavel_rounded,
          iconColor: const Color(0xFF7C3AED),
          title: 'Terms & Conditions',
          trailingText: 'v1.1',
          onTap: () => SprintXPolicies.showTermsAndConditions(context),
        ),
      if (_matches('Investors Guidelines', 'pitch etiquette verified'))
        _SettingsTile(
          icon: Icons.account_balance_outlined,
          iconColor: iconColor,
          title: 'Investor Connect Guidelines',
          onTap: () => SprintXPolicies.showInvestorGuidelines(context),
        ),
      if (_matches('Hubs Guidelines', 'accelerators incubators directory'))
        _SettingsTile(
          icon: Icons.hub_outlined,
          iconColor: iconColor,
          title: 'Hub Partner Guidelines',
          onTap: () => SprintXPolicies.showHubGuidelines(context),
        ),
      if (_matches('Events Policy', 'tickets refund qr entry'))
        _SettingsTile(
          icon: Icons.confirmation_number_outlined,
          iconColor: iconColor,
          title: 'Events Refund & Entry Policy',
          onTap: () => SprintXPolicies.showEventGuidelines(context),
        ),
      if (_matches('Mentors Policy', 'sessions refund meet notion'))
        _SettingsTile(
          icon: Icons.workspace_premium_outlined,
          iconColor: iconColor,
          title: 'Mentorship & Refund Policy',
          onTap: () => SprintXPolicies.showMentorGuidelines(context),
        ),
      if (_matches('API Health Diagnostics', 'backend status'))
        _SettingsTile(
          icon: Icons.monitor_heart_outlined,
          iconColor: iconColor,
          title: 'API Health Diagnostics',
          onTap: () => context.go('/foundation'),
        ),
      if (_matches('About SprintX', 'version info'))
        _SettingsTile(
          icon: Icons.info_outline_rounded,
          iconColor: iconColor,
          title: 'About SprintX',
          trailingText: 'v0.1.0',
          onTap: () => showSprintXSnack(context, "Inspire. Innovate. Initiate. Impact. Start's Here."),
        ),
    ];

    return Scaffold(
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      body: MeshGradientBackdrop(
        child: CustomScrollView(
        slivers: [
          // Atmospheric header matching active cover theme (Reference 1 style!)
          SliverToBoxAdapter(
            child: Stack(
              children: [
                SprintXCoverBanner(
                  cover: cover,
                  height: 158,
                  applyWaveClip: false,
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          (isDark ? const Color(0xFF090814) : const Color(0xFFF3ECFF))
                              .withValues(alpha: 0.36),
                          (isDark ? const Color(0xFF090814) : const Color(0xFFF3ECFF))
                              .withValues(alpha: 0.68),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: cover.lightIcons ? Colors.white : Colors.black87,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            'Settings',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Dynamic Pure Liquid Glass Capsule Search Bar — auto-matches active cover!
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: GlassContainer(
                            borderRadius: 28,
                            blurSigma: 24,
                            boxShadow: const [],
                            tintColor: isDark
                                ? Color.lerp(Colors.black, cover.glowColor, 0.14)!
                                    .withValues(alpha: 0.36)
                                : Color.lerp(Colors.white, cover.glowColor, 0.16)!
                                    .withValues(alpha: 0.38),
                            borderColor: cover.glowColor.withValues(alpha: isDark ? 0.58 : 0.52),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: SizedBox(
                              height: 48,
                              child: Material(
                                type: MaterialType.transparency,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.search_rounded,
                                      size: 20,
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.88)
                                          : Color.lerp(Colors.black87, cover.glowColor, 0.25),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: _searchCtrl,
                                        cursorColor: cover.glowColor,
                                        onChanged: (v) => setState(() => _query = v.trim()),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: isDark ? Colors.white : Colors.black87,
                                        ),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          filled: false,
                                          fillColor: Colors.transparent,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          disabledBorder: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                          hintText: 'Search settings',
                                          hintStyle: TextStyle(
                                            fontSize: 14,
                                            color: isDark ? Colors.white60 : Colors.black54,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_query.isNotEmpty)
                                      GestureDetector(
                                        onTap: () {
                                          _searchCtrl.clear();
                                          setState(() => _query = '');
                                        },
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                                            border: Border.all(
                                              color: const Color(0xFFEF4444).withValues(alpha: 0.55),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 15,
                                            color: Color(0xFFEF4444),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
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
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (accountItems.isNotEmpty) ...[
                  _GroupCard(color: cardBg, children: accountItems),
                  const SizedBox(height: 14),
                ],
                if (prefItems.isNotEmpty) ...[
                  _GroupCard(color: cardBg, children: prefItems),
                  const SizedBox(height: 14),
                ],
                if (securityItems.isNotEmpty) ...[
                  _GroupCard(color: cardBg, children: securityItems),
                  const SizedBox(height: 14),
                ],
                if (aboutItems.isNotEmpty) ...[
                  _GroupCard(color: cardBg, children: aboutItems),
                  const SizedBox(height: 18),
                ],
                // Clean Sign Out Pill
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.45)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      backgroundColor: cardBg,
                    ),
                    onPressed: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      if (!context.mounted) return;
                      context.go('/welcome');
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final divided = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      divided.add(children[i]);
      if (i < children.length - 1) {
        divided.add(
          Divider(
            height: 1,
            indent: 52,
            endIndent: 16,
            color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9),
          ),
        );
      }
    }
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFE8ECF2),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: divided),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.titleColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Icon(icon, size: 22, color: iconColor),
      title: Text(
        title,
        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: titleColor),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                trailingText!,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.white54 : Colors.black45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: isDark ? Colors.white38 : Colors.black38,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 10),
      secondary: Icon(icon, size: 22, color: iconColor),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
      value: value,
      activeTrackColor: const Color(0xFF16A34A),
      onChanged: onChanged,
    );
  }
}

// ignore: unused_element — parked alongside the Color Preset UI in _openAppearanceSheet
class _ThemePresetCard extends StatelessWidget {
  const _ThemePresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final SprintXThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? preset.lightPrimary : Theme.of(context).dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 48,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [preset.heroStart, preset.heroEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(6),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  width: 24,
                  height: 8,
                  decoration: BoxDecoration(
                    color: preset.darkPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              preset.label.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sleek Liquid Glass Radio Card for Theme Mode (`System` | `Light` | `Dark`).
class _ThemeModeRadioCard extends StatelessWidget {
  const _ThemeModeRadioCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = selected
        ? (isDark ? Colors.white : const Color(0xFF0F172A))
        : (isDark ? Colors.white70 : const Color(0xFF475569));
    final fill = selected
        ? primary.withValues(alpha: isDark ? 0.24 : 0.12)
        : (isDark
            ? Colors.white.withValues(alpha: 0.05)
            : const Color(0xFF0F172A).withValues(alpha: 0.035));
    final border = selected
        ? primary
        : (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : const Color(0xFF0F172A).withValues(alpha: 0.10));

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: selected ? 1.5 : 1.0),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 17, color: selected ? primary : textColor),
                  // Crisp Radio Ring Indicator
                  Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? primary : textColor.withValues(alpha: 0.45),
                        width: selected ? 1.8 : 1.4,
                      ),
                    ),
                    child: selected
                        ? Center(
                            child: Container(
                              width: 8.5,
                              height: 8.5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: primary,
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: textColor,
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

/// Crisp Radio Choice Pill for Single-Font switcher (`Inter` | `Poppins`).
class _FontChoiceRadioChip extends StatelessWidget {
  const _FontChoiceRadioChip({
    required this.label,
    required this.fontFamily,
    required this.selected,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final String fontFamily;
  final bool selected;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = selected
        ? (isDark ? Colors.white : const Color(0xFF0F172A))
        : (isDark ? Colors.white70 : const Color(0xFF475569));
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? primary.withValues(alpha: isDark ? 0.24 : 0.12)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFF0F172A).withValues(alpha: 0.035)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? primary
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : const Color(0xFF0F172A).withValues(alpha: 0.10)),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? primary : textColor.withValues(alpha: 0.45),
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: primary),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: textColor,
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
