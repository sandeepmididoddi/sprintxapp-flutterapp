import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_module_header.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../auth/application/auth_providers.dart';
import 'user_profile_sheet.dart';

class _InvestorProfile {
  const _InvestorProfile({
    required this.id,
    required this.name,
    required this.handle,
    required this.firm,
    required this.type,
    required this.stageFocus,
    required this.sectors,
    required this.ticketSize,
    required this.city,
    required this.distance,
  });

  final String id;
  final String name;
  final String handle;
  final String firm;
  final String type;
  final String stageFocus;
  final List<String> sectors;
  final String ticketSize;
  final String city;
  final String distance;
}

const List<_InvestorProfile> _nearbyInvestors = [
  _InvestorProfile(
    id: 'inv1',
    name: 'Meera Krishnan',
    handle: '@meera_vc',
    firm: 'Deccan DeepTech Partners',
    type: 'VC',
    stageFocus: 'Seed',
    sectors: ['AI/Robotics', 'CleanTech'],
    ticketSize: '₹50L – ₹3Cr',
    city: 'Hyderabad',
    distance: '1.9 km away',
  ),
  _InvestorProfile(
    id: 'inv2',
    name: 'Rohan Malhotra',
    handle: '@rohan_angels',
    firm: 'Hyderabad Angel Network',
    type: 'Angel',
    stageFocus: 'Pre-Seed',
    sectors: ['FinTech', 'SaaS'],
    ticketSize: '₹15L – ₹75L',
    city: 'Hyderabad',
    distance: '2.7 km away',
  ),
  _InvestorProfile(
    id: 'inv3',
    name: 'Ananya Deshmukh',
    handle: '@ananya_ventures',
    firm: 'Horizon Climate Fund',
    type: 'VC',
    stageFocus: 'Series A',
    sectors: ['CleanTech', 'EV Mobility'],
    ticketSize: '₹2Cr – ₹12Cr',
    city: 'Bengaluru',
    distance: 'Nearby · Remote',
  ),
  _InvestorProfile(
    id: 'inv4',
    name: 'Vikramaditya Rao',
    handle: '@vikram_seed',
    firm: 'SprintX Syndicate',
    type: 'Angel',
    stageFocus: 'Seed',
    sectors: ['AI/Robotics', 'SaaS'],
    ticketSize: '₹25L – ₹1.5Cr',
    city: 'Hyderabad',
    distance: '4.0 km away',
  ),
];

/// Dedicated screen showing nearby interested registered investors with stage/sector filters.
class InvestorsScreen extends ConsumerStatefulWidget {
  const InvestorsScreen({super.key});

  @override
  ConsumerState<InvestorsScreen> createState() => _InvestorsScreenState();
}

class _InvestorsScreenState extends ConsumerState<InvestorsScreen> {
  String _query = '';
  String _selectedFilter = 'All';
  bool _pitchedOnly = false;
  bool _savedOnly = false;
  String _sortMode = 'Recommended';
  final Set<String> _pitchedIds = {};
  final Set<String> _savedIds = {};

  static const List<GlassFilterOption> _filters = [
    GlassFilterOption(value: 'All', icon: Icons.grid_view_rounded),
    GlassFilterOption(value: 'Pre-Seed', icon: Icons.spa_rounded),
    GlassFilterOption(value: 'Seed', icon: Icons.rocket_launch_rounded),
    GlassFilterOption(value: 'Series A', icon: Icons.trending_up_rounded),
    GlassFilterOption(value: 'Angel', icon: Icons.stars_rounded),
    GlassFilterOption(value: 'VC', icon: Icons.account_balance_rounded),
    GlassFilterOption(value: 'AI/Robotics', icon: Icons.memory_rounded),
    GlassFilterOption(value: 'CleanTech', icon: Icons.eco_rounded),
    GlassFilterOption(value: 'FinTech', icon: Icons.currency_rupee_rounded),
  ];

  void _openInvestorsMenu() {
    showGlassMenuSheet(
      context,
      title: 'Investors Menu',
      sections: [
        GlassMenuSection(
          label: 'Personal',
          items: [
            GlassMenuItem(
              icon: _savedOnly ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              iconColor: const Color(0xFFEC4899),
              title: 'Saved Investors',
              subtitle: _savedOnly
                  ? 'Showing saved only (${_savedIds.length}) — tap to clear'
                  : '${_savedIds.length} bookmarked investor(s)',
              trailing: _savedOnly
                  ? const Icon(Icons.check_circle_rounded, color: Color(0xFFEC4899), size: 20)
                  : null,
              onTap: () => setState(() => _savedOnly = !_savedOnly),
            ),
            GlassMenuItem(
              icon: Icons.send_rounded,
              iconColor: const Color(0xFF10B981),
              title: 'My Pitch Requests',
              subtitle: _pitchedOnly
                  ? 'Showing pitched only (${_pitchedIds.length}) — tap to clear'
                  : '${_pitchedIds.length} active connect/pitch request(s)',
              trailing: _pitchedOnly
                  ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20)
                  : null,
              onTap: () => setState(() => _pitchedOnly = !_pitchedOnly),
            ),
          ],
        ),
        GlassMenuSection(
          label: 'Discovery',
          items: [
            GlassMenuItem(
              icon: Icons.sort_rounded,
              iconColor: const Color(0xFF7C3AED),
              title: 'Sort Investors',
              subtitle: 'Current: $_sortMode',
              onTap: _openSortDialog,
            ),
            GlassMenuItem(
              icon: Icons.restart_alt_rounded,
              iconColor: const Color(0xFF0EA5E9),
              title: 'Reset Filters',
              subtitle: 'Show all nearby investors',
              onTap: () => setState(() {
                _selectedFilter = 'All';
                _query = '';
                _pitchedOnly = false;
                _savedOnly = false;
                _sortMode = 'Recommended';
              }),
            ),
          ],
        ),
        GlassMenuSection(
          label: 'Info',
          items: [
            GlassMenuItem(
              icon: Icons.shield_outlined,
              iconColor: const Color(0xFF64748B),
              title: 'Investor Connect Guidelines',
              subtitle: 'Warm pitch tips & verified badge info',
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Investor Connect Guidelines'),
                  content: const Text(
                    '• Verified emerald check indicates KYC-reviewed angels & funds.\n'
                    '• Include a crisp 1-line traction summary & deck link when pitching.\n'
                    '• Respect reply windows and never spam duplicate requests.',
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Got it')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openSortDialog() {
    const modes = ['Recommended', 'Nearest First', 'Name A–Z'];
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Sort Investors'),
        children: modes
            .map(
              (m) => SimpleDialogOption(
                onPressed: () {
                  setState(() => _sortMode = m);
                  Navigator.of(ctx).pop();
                },
                child: Row(
                  children: [
                    Icon(
                      _sortMode == m
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: const Color(0xFF7C3AED),
                    ),
                    const SizedBox(width: 10),
                    Text(m),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final draft = ref.watch(onboardingDraftProvider);
    final draftFullName = '${draft.firstName} ${draft.lastName}'.trim();
    final isInvestorPersona = draft.primaryPersona == 'Investor' ||
        draft.primaryPersona == 'Angel Investor' ||
        draft.primaryPersona == 'Venture Capitalist (VC)';
    final q = _query.trim().toLowerCase();

    final investorList = <_InvestorProfile>[
      if (isInvestorPersona && draftFullName.isNotEmpty)
        _InvestorProfile(
          id: 'inv-self',
          name: draftFullName,
          handle: draft.username.isNotEmpty ? '@${draft.username}' : '@you',
          firm: 'SprintX Member',
          type: draft.primaryPersona == 'Venture Capitalist (VC)' ? 'VC' : 'Angel',
          stageFocus: 'Seed',
          sectors: const ['SaaS', 'AI/Robotics'],
          ticketSize: 'Active Profile',
          city: 'Hyderabad',
          distance: 'Your profile',
        ),
      ..._nearbyInvestors,
    ];

    final filtered = investorList.where((inv) {
      final matchesFilter = _selectedFilter == 'All' ||
          inv.stageFocus == _selectedFilter ||
          inv.type == _selectedFilter ||
          inv.sectors.contains(_selectedFilter);
      final matchesQuery = q.isEmpty ||
          inv.name.toLowerCase().contains(q) ||
          inv.firm.toLowerCase().contains(q) ||
          inv.city.toLowerCase().contains(q) ||
          inv.sectors.any((s) => s.toLowerCase().contains(q));
      final matchesSaved = !_savedOnly || _savedIds.contains(inv.id);
      final matchesPitched = !_pitchedOnly || _pitchedIds.contains(inv.id);
      return matchesFilter && matchesQuery && matchesSaved && matchesPitched;
    }).toList();

    if (_sortMode == 'Name A–Z') {
      filtered.sort((a, b) => a.name.compareTo(b.name));
    } else if (_sortMode == 'Nearest First') {
      filtered.sort((a, b) => a.distance.compareTo(b.distance));
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GlassModuleHeader(
                title: 'Nearby Interested Investors',
                subtitle: 'Angel, Seed & Series A backers near you',
                filters: _filters,
                selectedFilter: _selectedFilter,
                onFilterChanged: (v) => setState(() => _selectedFilter = v),
                searchHint: 'Search investors, firms, stages, or sectors...',
                onQueryChanged: (v) => setState(() => _query = v),
                trailingAction: GlassMenuButton(onTap: _openInvestorsMenu),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No investors match this filter right now.')),
            )
          else
            for (final inv in filtered)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => showUserProfileSheet(
                    context,
                    name: inv.name,
                    role: '${inv.type} · ${inv.firm}',
                    bio:
                        'Investing ${inv.ticketSize} in ${inv.stageFocus} startups across ${inv.sectors.join(', ')}. Based in ${inv.city}.',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SprintXAvatar(
                              name: inv.name,
                              role: 'Investor',
                              avatarKey: inv.id == 'inv-self' ? draft.avatarKey : null,
                              radius: 23,
                              borderColor: primary.withValues(alpha: 0.35),
                              borderWidth: 1.5,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          inv.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_rounded,
                                        size: 16,
                                        color: Color(0xFF10B981),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${inv.firm} · ${inv.city} · ${inv.distance}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: _savedIds.contains(inv.id) ? 'Remove bookmark' : 'Save investor',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                _savedIds.contains(inv.id)
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                size: 20,
                                color: _savedIds.contains(inv.id)
                                    ? const Color(0xFFEC4899)
                                    : Colors.grey,
                              ),
                              onPressed: () {
                                setState(() {
                                  if (!_savedIds.add(inv.id)) {
                                    _savedIds.remove(inv.id);
                                  }
                                });
                              },
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(82, 36),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                shape: const StadiumBorder(),
                                backgroundColor: _pitchedIds.contains(inv.id)
                                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                                    : primary,
                                foregroundColor: _pitchedIds.contains(inv.id)
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Colors.white,
                              ),
                              onPressed: () {
                                setState(() {
                                  if (_pitchedIds.contains(inv.id)) {
                                    _pitchedIds.remove(inv.id);
                                  } else {
                                    _pitchedIds.add(inv.id);
                                  }
                                });
                              },
                              child: Text(
                                _pitchedIds.contains(inv.id) ? 'Pitched' : 'Connect',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _TagPill(label: '${inv.stageFocus} · ${inv.type}', color: primary),
                            _TagPill(label: inv.ticketSize, color: const Color(0xFF059669)),
                            for (final sec in inv.sectors)
                              _TagPill(label: sec, color: const Color(0xFF64748B)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
