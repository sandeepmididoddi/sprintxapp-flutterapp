import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_module_header.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../../core/widgets/sprintx_cover.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/mentor_models.dart';
import 'become_mentor_wizard_screen.dart';
import 'book_appointment_screen.dart';
import 'integrations_screen.dart';
import 'mentor_profile_setup_screen.dart';
import 'my_schedule_screen.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

enum _MentorSortMode {
  recommended('Recommended'),
  ratingDesc('Rating: High → Low'),
  priceAsc('Price: Low → High'),
  priceDesc('Price: High → Low'),
  nearest('Nearest First');

  const _MentorSortMode(this.label);
  final String label;
}

/// Clean Liquid Glass Verified Mentors Marketplace:
/// - Spacious header with Back, `Verified Mentors` title, and 3-dots `⋮` menu
/// - Divided menu sheet: Bookings / Personal / Integrations / More
/// - Expandable `About Mentor · Experience & Sprints` card
/// - Guaranteed-visible `Book Now →` CTA and mixed live availability
class MentorsScreen extends ConsumerStatefulWidget {
  const MentorsScreen({super.key});

  @override
  ConsumerState<MentorsScreen> createState() => _MentorsScreenState();
}

class _MentorsScreenState extends ConsumerState<MentorsScreen> {
  String _selectedFilter = 'All';
  String _query = '';
  bool _searchExpanded = false;
  bool _bookmarkedOnly = false;
  _MentorSortMode _sortMode = _MentorSortMode.recommended;
  final Set<String> _expandedIds = <String>{};
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Map<String, dynamic>? _myApplication;
  StreamSubscription<LiveSyncEvent>? _appLiveSub;

  static const List<({String label, IconData icon})> _pillFilters = [
    (label: 'All', icon: Icons.grid_view_rounded),
    (label: 'Top', icon: Icons.star_rounded),
    (label: 'Famous', icon: Icons.local_fire_department_rounded),
    (label: 'Nearby', icon: Icons.location_on_rounded),
    (label: 'Known', icon: Icons.handshake_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _fetchMyApplication();
    _appLiveSub = ref.read(liveSyncProvider).events.listen((event) {
      if (event.type == 'mentor.application.updated' ||
          event.type == 'mentor.application.submitted') {
        final refCode = event.payload['reference_code']?.toString();
        final currentRef = _myApplication?['reference_code']?.toString();
        if (refCode != null && (currentRef == null || currentRef == refCode)) {
          if (mounted) {
            setState(() => _myApplication = Map<String, dynamic>.from(event.payload));
          }
        }
      }
    });
  }

  Future<void> _fetchMyApplication() async {
    try {
      final resp = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/mentors/applications/latest');
      final app = resp.data?['application'];
      if (app is Map<String, dynamic> && mounted) {
        setState(() => _myApplication = app);
      }
    } catch (_) {
      // Offline preview safe fallback
    }
  }

  @override
  void dispose() {
    _appLiveSub?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchExpanded = !_searchExpanded;
      if (_searchExpanded) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
      } else {
        _searchCtrl.clear();
        _query = '';
        _searchFocus.unfocus();
      }
    });
  }

  void _openMoreMenu() {
    final state = ref.read(mentorsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.08);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.42 : 0.16),
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: GlassContainer(
          borderRadius: 30,
          blurSigma: 26,
          boxShadow: const [],
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.46)
              : Colors.white.withValues(alpha: 0.46),
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.36)
              : Colors.white.withValues(alpha: 0.90),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.40)
                              : const Color(0xFF0F172A).withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        'Mentors Menu',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const _MenuSectionLabel('BOOKINGS'),
                    _MenuActionRow(
                      icon: Icons.calendar_month_rounded,
                      iconColor: const Color(0xFF10B981),
                      title: 'My Schedule',
                      subtitle: 'Upcoming sessions, Meet & Notion links',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const MyScheduleScreen()),
                        );
                      },
                    ),
                    _MenuActionRow(
                      icon: Icons.receipt_long_rounded,
                      iconColor: const Color(0xFF0EA5E9),
                      title: 'Booking History & Receipts',
                      subtitle: '${state.bookings.length} records · INR summaries & refunds',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openBookingHistorySheet();
                      },
                    ),
                    Divider(height: 18, color: dividerColor),
                    const _MenuSectionLabel('PERSONAL'),
                    _MenuActionRow(
                      icon: _bookmarkedOnly
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      iconColor: const Color(0xFFEC4899),
                      title: 'Saved Mentors',
                      subtitle: _bookmarkedOnly
                          ? 'Showing saved only (${state.bookmarkedIds.length}) — tap to clear'
                          : '${state.bookmarkedIds.length} bookmarked mentor(s)',
                      trailing: _bookmarkedOnly
                          ? const Icon(Icons.check_circle_rounded, color: Color(0xFFEC4899), size: 20)
                          : null,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        setState(() => _bookmarkedOnly = !_bookmarkedOnly);
                      },
                    ),
                    _buildMentorActionRow(ctx),
                    Divider(height: 18, color: dividerColor),
                    const _MenuSectionLabel('INTEGRATIONS'),
                    _MenuActionRow(
                      icon: Icons.extension_rounded,
                      iconColor: const Color(0xFF6366F1),
                      title: 'Connected Apps',
                      subtitle: 'Google Calendar, Google Meet & Notion',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const IntegrationsScreen()),
                        );
                      },
                    ),
                    Divider(height: 18, color: dividerColor),
                    const _MenuSectionLabel('MORE'),
                    _MenuActionRow(
                      icon: Icons.tune_rounded,
                      iconColor: const Color(0xFF7C3AED),
                      title: 'Sort & Filters',
                      subtitle: 'Current: ${_sortMode.label}',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openSortSheet();
                      },
                    ),
                    _MenuActionRow(
                      icon: Icons.shield_outlined,
                      iconColor: const Color(0xFF64748B),
                      title: 'Refund & Help Policy',
                      subtitle: '>24h full refund rule & safety guidelines',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openPolicyDialog();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openBookingHistorySheet() {
    final bookings = ref.read(mentorsProvider).bookings;
    final isDarkHost = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: isDarkHost ? 0.42 : 0.16),
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: GlassContainer(
            borderRadius: 30,
            blurSigma: 26,
            boxShadow: const [],
            tintColor: isDark
                ? const Color(0xFF0B0B16).withValues(alpha: 0.46)
                : Colors.white.withValues(alpha: 0.46),
            borderColor: isDark
                ? Colors.white.withValues(alpha: 0.36)
                : Colors.white.withValues(alpha: 0.90),
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Booking History & Receipts',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      if (bookings.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: Text('No mentor bookings yet.')),
                        )
                      else
                        ...bookings.take(5).map((b) {
                          final isRefunded = b.statusLabel == 'REFUNDED';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : Colors.black.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isRefunded ? Icons.replay_rounded : Icons.check_circle_rounded,
                                  color: isRefunded
                                      ? const Color(0xFFF59E0B)
                                      : const Color(0xFF10B981),
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${b.topic} · ${b.mentorName}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        '${b.date.day}/${b.date.month}/${b.date.year} · ${b.timeLabel} · ${b.statusLabel}',
                                        style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '₹${b.amountInr}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                ),
                              ],
                            ),
                          );
                        }),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const MyScheduleScreen()),
                            );
                          },
                          child: const Text('Open Full Schedule →'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMentorActionRow(BuildContext ctx) {
    final app = _myApplication;
    final status = (app?['status'] ?? '').toString();
    final refCode = (app?['reference_code'] ?? '').toString();

    Widget primaryRow;
    if (status == 'APPROVED') {
      primaryRow = _MenuActionRow(
        icon: Icons.verified_rounded,
        iconColor: const Color(0xFF10B981),
        title: 'Complete Mentor Profile',
        subtitle: 'Approved ($refCode) · Tap to go LIVE',
        onTap: () {
          Navigator.of(ctx).pop();
          _openMentorProfileSetup(app!);
        },
      );
    } else if (status == 'LIVE') {
      primaryRow = _MenuActionRow(
        icon: Icons.edit_note_rounded,
        iconColor: const Color(0xFF10B981),
        title: 'Edit Mentor Profile · LIVE',
        subtitle: 'Verified ($refCode) · Update bio or rates',
        onTap: () {
          Navigator.of(ctx).pop();
          _openMentorProfileSetup(app!);
        },
      );
    } else if (status == 'CHANGES_REQUESTED') {
      primaryRow = _MenuActionRow(
        icon: Icons.edit_document,
        iconColor: const Color(0xFFF59E0B),
        title: 'Action Needed · Update KYC',
        subtitle: '${app?['reviewer_notes'] ?? 'Update docs & resubmit'}',
        onTap: () {
          Navigator.of(ctx).pop();
          _openBecomeMentorSheet(existing: app);
        },
      );
    } else if (status == 'PENDING_REVIEW' || status == 'UNDER_REVIEW') {
      primaryRow = _MenuActionRow(
        icon: Icons.hourglass_top_rounded,
        iconColor: const Color(0xFF0EA5E9),
        title: 'Application Status · Pending',
        subtitle: '$refCode · Govt ID & education under review',
        onTap: () {
          Navigator.of(ctx).pop();
          _openApplicationStatusDialog(app!);
        },
      );
    } else {
      return _MenuActionRow(
        icon: Icons.workspace_premium_rounded,
        iconColor: const Color(0xFFF59E0B),
        title: 'Become a Mentor',
        subtitle: '4-step KYC + Govt ID & education verification',
        onTap: () {
          Navigator.of(ctx).pop();
          _openBecomeMentorSheet();
        },
      );
    }

    // Always keep a clean entry to submit a fresh mentor application alongside active status.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        primaryRow,
        _MenuActionRow(
          icon: Icons.person_add_alt_1_rounded,
          iconColor: const Color(0xFFF59E0B),
          title: 'New Mentor Application',
          subtitle: 'Register another mentor profile with KYC',
          onTap: () {
            Navigator.of(ctx).pop();
            _openBecomeMentorSheet();
          },
        ),
      ],
    );
  }

  void _openApplicationStatusDialog(Map<String, dynamic> app) {
    final refCode = (app['reference_code'] ?? '').toString();
    final email = (app['email'] ?? '').toString();
    final status = (app['status'] ?? 'PENDING_REVIEW').toString();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Application $refCode'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: $status', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Govt ID: ${app['govt_id_type'] ?? '—'} (${app['govt_id_masked'] ?? '—'})'),
            const SizedBox(height: 4),
            Text('Education: ${app['education_degree'] ?? '—'}'),
            const SizedBox(height: 8),
            Text(
              'Updates & your approval link will be sent to $email and unlocked right here automatically.',
              style: const TextStyle(fontSize: 12.5),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _openBecomeMentorSheet({Map<String, dynamic>? existing}) async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => BecomeMentorWizardScreen(existingApplication: existing),
      ),
    );
    if (result != null && mounted) {
      setState(() => _myApplication = result);
    }
  }

  Future<void> _openMentorProfileSetup(Map<String, dynamic> app) async {
    final updated = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => MentorProfileSetupScreen(application: app),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _myApplication = updated);
      showSprintXSnack(context, 'Your mentor profile is now LIVE in Verified Mentors!');
    }
  }

  void _openSortSheet() {
    final isDarkHost = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: isDarkHost ? 0.42 : 0.16),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: GlassContainer(
            borderRadius: 30,
            blurSigma: 26,
            boxShadow: const [],
            tintColor: isDark
                ? const Color(0xFF0B0B16).withValues(alpha: 0.46)
                : Colors.white.withValues(alpha: 0.46),
            borderColor: isDark
                ? Colors.white.withValues(alpha: 0.36)
                : Colors.white.withValues(alpha: 0.90),
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(10, 4, 10, 8),
                        child: Text(
                          'Sort Mentors',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      ..._MentorSortMode.values.map((mode) {
                        final selected = mode == _sortMode;
                        return ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          leading: Icon(
                            selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                            color: selected ? const Color(0xFF7C3AED) : Colors.grey,
                          ),
                          title: Text(
                            mode.label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          onTap: () {
                            setState(() => _sortMode = mode);
                            Navigator.of(ctx).pop();
                          },
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openPolicyDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Refund & Mentorship Policy'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• More than 24 hrs before slot: Full refund + automatic slot release.'),
            SizedBox(height: 6),
            Text('• Within 24 hrs before slot: Non-refundable unless mentor cancels.'),
            SizedBox(height: 6),
            Text('• Mentor cancellation: Immediate full refund.'),
            SizedBox(height: 6),
            Text('• 1-on-1 Google Meet links & Notion session notes attach automatically after payment confirmation.'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Got it')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final filtered = state.mentors.where((m) {
      if (_bookmarkedOnly && !state.bookmarkedIds.contains(m.id)) return false;
      if (_query.isNotEmpty) {
        final hay = '${m.name} ${m.tagline} ${m.companyRole} ${m.city}'.toLowerCase();
        if (!hay.contains(_query.toLowerCase())) return false;
      }
      switch (_selectedFilter) {
        case 'Top':
          return m.rating >= 4.8;
        case 'Famous':
          return m.isTopFeatured;
        case 'Nearby':
          return m.distanceKm <= 10.0;
        case 'Known':
          return m.isKnown;
        case 'Pitch Deck':
        case 'Ideation':
        case 'Investor Talk':
          return m.specialties.contains(_selectedFilter);
        default:
          return true;
      }
    }).toList();

    switch (_sortMode) {
      case _MentorSortMode.ratingDesc:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
      case _MentorSortMode.priceAsc:
        filtered.sort((a, b) => a.hourlyRateInr.compareTo(b.hourlyRateInr));
      case _MentorSortMode.priceDesc:
        filtered.sort((a, b) => b.hourlyRateInr.compareTo(a.hourlyRateInr));
      case _MentorSortMode.nearest:
        filtered.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case _MentorSortMode.recommended:
        break;
    }

    final draft = ref.watch(onboardingDraftProvider);
    final draftFullName = '${draft.firstName} ${draft.lastName}'.trim();
    final myApprovedId = _myApplication?['approved_mentor_id']?.toString();
    final myAppName = (_myApplication?['full_name'] ?? _myApplication?['name'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Spacious Header: Circular Glass Back + `Verified Mentors` + Circular Glass `⋮` menu
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                              child: BackButton(
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Verified Mentors',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  'Book 1-on-1 strategy, pitch deck & growth slots',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GlassMenuButton(
                            tooltip: 'Menu',
                            onTap: _openMoreMenu,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Iconly-style Floating Pill Filter Bar + Detached Circular Search Button
                      Row(
                        children: [
                          Expanded(
                            child: GlassContainer(
                              borderRadius: 32,
                              blurSigma: 24,
                              boxShadow: const [],
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                              tintColor: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.white.withValues(alpha: 0.18),
                              borderColor: isDark
                                  ? Colors.white.withValues(alpha: 0.42)
                                  : const Color(0xFF6D28D9).withValues(alpha: 0.28),
                              child: SizedBox(
                                height: 42,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  child: _searchExpanded
                                      ? Padding(
                                          key: const ValueKey('search_input'),
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.search_rounded,
                                                size: 19,
                                                color: primary,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: TextField(
                                                  controller: _searchCtrl,
                                                  focusNode: _searchFocus,
                                                  onChanged: (v) =>
                                                      setState(() => _query = v.trim()),
                                                  style: const TextStyle(fontSize: 13.5),
                                                  decoration: InputDecoration(
                                                    isDense: true,
                                                    filled: false,
                                                    border: InputBorder.none,
                                                    enabledBorder: InputBorder.none,
                                                    focusedBorder: InputBorder.none,
                                                    disabledBorder: InputBorder.none,
                                                    hintText: 'Search mentors, city, pitch deck...',
                                                    hintStyle: TextStyle(
                                                      fontSize: 13.5,
                                                      color: isDark
                                                          ? Colors.white54
                                                          : Colors.black45,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : SingleChildScrollView(
                                          key: const ValueKey('filter_pills'),
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: _pillFilters.map((f) {
                                              final selected = f.label == _selectedFilter;
                                              return GestureDetector(
                                                onTap: () =>
                                                    setState(() => _selectedFilter = f.label),
                                                child: AnimatedContainer(
                                                  duration: const Duration(milliseconds: 200),
                                                  curve: Curves.easeOutCubic,
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: selected ? 14 : 11,
                                                    vertical: 8,
                                                  ),
                                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? (isDark
                                                            ? Colors.white.withValues(alpha: 0.14)
                                                            : Colors.white.withValues(alpha: 0.36))
                                                        : Colors.transparent,
                                                    borderRadius: BorderRadius.circular(24),
                                                    border: selected
                                                        ? Border.all(
                                                            color: isDark
                                                                ? Colors.white.withValues(alpha: 0.38)
                                                                : const Color(0xFF6D28D9)
                                                                    .withValues(alpha: 0.30),
                                                          )
                                                        : null,
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        f.icon,
                                                        size: 19,
                                                        color: selected
                                                            ? (isDark
                                                                ? Colors.white
                                                                : Colors.black87)
                                                            : (isDark
                                                                ? Colors.white60
                                                                : Colors.black54),
                                                      ),
                                                      if (selected) ...[
                                                        const SizedBox(width: 6),
                                                        Text(
                                                          f.label,
                                                          style: TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight: FontWeight.w700,
                                                            color: isDark
                                                                ? Colors.white
                                                                : Colors.black87,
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
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Detached Liquid Glass Circular Search / Close Button
                          InkWell(
                            onTap: _toggleSearch,
                            customBorder: const CircleBorder(),
                            child: GlassContainer(
                              borderRadius: 28,
                              blurSigma: 24,
                              boxShadow: const [],
                              tintColor: _searchExpanded
                                  ? const Color(0xFFEF4444).withValues(alpha: isDark ? 0.22 : 0.14)
                                  : const Color(0xFF7C3AED).withValues(alpha: isDark ? 0.28 : 0.16),
                              borderColor: _searchExpanded
                                  ? const Color(0xFFEF4444).withValues(alpha: isDark ? 0.65 : 0.48)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.42)
                                      : const Color(0xFF6D28D9).withValues(alpha: 0.34)),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: Icon(
                                  _searchExpanded ? Icons.close_rounded : Icons.search_rounded,
                                  color: _searchExpanded
                                      ? const Color(0xFFEF4444)
                                      : (isDark ? Colors.white : const Color(0xFF5B21B6)),
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_bookmarkedOnly || _sortMode != _MentorSortMode.recommended) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (_bookmarkedOnly)
                              InputChip(
                                label: const Text('Saved only', style: TextStyle(fontSize: 11.5)),
                                onDeleted: () => setState(() => _bookmarkedOnly = false),
                              ),
                            if (_sortMode != _MentorSortMode.recommended)
                              InputChip(
                                label: Text(
                                  'Sort: ${_sortMode.label}',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                onDeleted: () =>
                                    setState(() => _sortMode = _MentorSortMode.recommended),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: Text('No mentors match this filter.')),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, idx) {
                      final mentor = filtered[idx];
                      final bookmarked = state.bookmarkedIds.contains(mentor.id);
                      final expanded = _expandedIds.contains(mentor.id);
                      return TweenAnimationBuilder<double>(
                        duration: Duration(milliseconds: 280 + (idx * 70)),
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, (1 - value) * 18),
                              child: child,
                            ),
                          );
                        },
                        child: _MentorProfileCard(
                          mentor: mentor,
                          isOwnProfile: (myApprovedId != null && mentor.id == myApprovedId) ||
                              (myAppName.isNotEmpty && mentor.name.trim().toLowerCase() == myAppName) ||
                              (draftFullName.isNotEmpty &&
                                  mentor.name.trim().toLowerCase() == draftFullName.toLowerCase()),
                          syncedName: draftFullName.isNotEmpty ? draftFullName : null,
                          syncedAvatarKey: draft.avatarKey,
                          syncedCoverKey: draft.coverKey,
                          bookmarked: bookmarked,
                          expanded: expanded,
                          onToggleExpand: () {
                            setState(() {
                              if (!expanded) {
                                _expandedIds.add(mentor.id);
                              } else {
                                _expandedIds.remove(mentor.id);
                              }
                            });
                          },
                          onToggleBookmark: () =>
                              ref.read(mentorsProvider.notifier).toggleBookmark(mentor.id),
                          onBookTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BookAppointmentScreen(mentor: mentor),
                            ),
                          ),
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
  }
}

class _MenuSectionLabel extends StatelessWidget {
  const _MenuSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: isDark
              ? Colors.white.withValues(alpha: 0.68)
              : const Color(0xFF0F172A).withValues(alpha: 0.60),
        ),
      ),
    );
  }
}

class _MenuActionRow extends StatelessWidget {
  const _MenuActionRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF334155);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: isDark ? 0.22 : 0.16),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: iconColor.withValues(alpha: isDark ? 0.42 : 0.30),
            width: 0.9,
          ),
        ),
        child: Icon(icon, color: iconColor, size: 19),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: titleColor,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11.5, color: subColor),
      ),
      trailing: trailing ??
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: titleColor.withValues(alpha: 0.65),
          ),
      onTap: onTap,
    );
  }
}

/// Upgraded Liquid Glass Mentor Card with guaranteed Book Now CTA,
/// clean `Top Mentor` badge (no internal fee leak), and crisp one-line expand toggle.
class _MentorProfileCard extends StatelessWidget {
  const _MentorProfileCard({
    required this.mentor,
    required this.bookmarked,
    required this.expanded,
    required this.onToggleExpand,
    required this.onToggleBookmark,
    required this.onBookTap,
    this.isOwnProfile = false,
    this.syncedName,
    this.syncedAvatarKey,
    this.syncedCoverKey,
  });

  final MentorProfileItem mentor;
  final bool bookmarked;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onToggleBookmark;
  final VoidCallback onBookTap;
  final bool isOwnProfile;
  final String? syncedName;
  final String? syncedAvatarKey;
  final String? syncedCoverKey;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fadeBase = isDark ? const Color(0xFF0E0E1A) : Colors.white;
    final todayAvailability = getMentorDayAvailability(DateTime.now(), mentor);
    final isTodayOpen = todayAvailability == MentorDayAvailability.available;
    final displayName = (isOwnProfile && syncedName != null && syncedName!.isNotEmpty)
        ? syncedName!
        : mentor.name;
    final coverColors = resolveWaveCoverColors(
      seedId: mentor.id,
      preferredCoverKey: isOwnProfile ? syncedCoverKey : null,
    );
    final avatarKey = isOwnProfile && syncedAvatarKey != null && syncedAvatarKey!.isNotEmpty
        ? syncedAvatarKey
        : (mentor.id == 'm1'
            ? 'mentor_m'
            : mentor.id == 'm2'
                ? 'mentor_f'
                : mentor.id == 'm3'
                    ? 'founder_m'
                    : 'student_f');

    return GlassContainer(
      borderRadius: 26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Gradient Cover (6 clean wave themes from SprintX Cover presets, zero 3D gem artwork)
          SizedBox(
            height: 112,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: coverColors,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        fadeBase.withValues(alpha: 0.65),
                        fadeBase.withValues(alpha: 0.94),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: InkWell(
                    onTap: onToggleBookmark,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      child: Icon(
                        bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        size: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 6,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: SprintXAvatar(
                          name: displayName,
                          role: mentor.id == 'm2' || mentor.id == 'm4' ? 'Investor' : 'Mentor',
                          avatarKey: avatarKey,
                          radius: 25,
                          borderColor: Colors.transparent,
                          borderWidth: 0,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: isTodayOpen
                              ? const Color(0xFF10B981).withValues(alpha: 0.22)
                              : Colors.grey.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isTodayOpen
                                ? const Color(0xFF10B981).withValues(alpha: 0.6)
                                : Colors.grey.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isTodayOpen ? const Color(0xFF10B981) : Colors.grey,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isTodayOpen ? 'Available' : 'Not available today',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isTodayOpen ? const Color(0xFF047857) : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Core details
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (mentor.isVerified) ...[
                            const SizedBox(width: 5),
                            const Icon(Icons.verified_rounded, color: Color(0xFF16A34A), size: 18),
                          ],
                        ],
                      ),
                    ),
                    if (mentor.isTopFeatured) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Top Mentor',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  mentor.tagline,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.work_outline_rounded,
                      size: 14,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${mentor.companyRole} · ${mentor.city} (${mentor.distanceKm.toStringAsFixed(1)} km)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Crisp one-line expandable details toggle
                InkWell(
                  onTap: onToggleExpand,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF7C3AED)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'About Mentor · Experience & Sprints',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF7C3AED),
                            ),
                          ),
                        ),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 220),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Color(0xFF7C3AED),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: expanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.white.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.black.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _DetailSectionTitle(
                                  icon: Icons.badge_outlined,
                                  title: 'Experience',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  mentor.experienceSummary,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: isDark ? Colors.white70 : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const _DetailSectionTitle(
                                  icon: Icons.bolt_rounded,
                                  title: 'Sprints & Programs',
                                ),
                                const SizedBox(height: 4),
                                ...mentor.sprintsCompleted.map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('• ', style: TextStyle(fontWeight: FontWeight.w800)),
                                        Expanded(child: Text(s, style: const TextStyle(fontSize: 12))),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const _DetailSectionTitle(
                                  icon: Icons.handshake_outlined,
                                  title: 'Collaborations',
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: mentor.collaborations
                                      .map(
                                        (c) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            c,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF7C3AED),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (mentor.tools.contains('google_meet'))
                      const _ToolChip(
                        icon: Icons.videocam_rounded,
                        label: 'Meet',
                        color: Color(0xFF10B981),
                      ),
                    if (mentor.tools.contains('google_calendar'))
                      const _ToolChip(
                        icon: Icons.calendar_month_rounded,
                        label: 'Calendar',
                        color: Color(0xFF2563EB),
                      ),
                    if (mentor.tools.contains('notion'))
                      _ToolChip(
                        icon: Icons.description_rounded,
                        label: 'Notion',
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                  ],
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    _StatItem(top: '★ ${mentor.rating}', bottom: '${mentor.sessionsCount} sessions'),
                    const SizedBox(width: 14),
                    _StatItem(
                      top: '₹${mentor.hourlyRateInr}/hr',
                      bottom: '₹${mentor.dailyRateInr}/day',
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onBookTap,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6D28D9), Color(0xFFDB2777)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Book Now',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSectionTitle extends StatelessWidget {
  const _DetailSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: const Color(0xFF7C3AED)),
        const SizedBox(width: 5),
        Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.top, required this.bottom});

  final String top;
  final String bottom;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(top, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
        Text(bottom, style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
      ],
    );
  }
}
