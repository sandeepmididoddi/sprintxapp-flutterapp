import 'package:flutter/material.dart';

import '../../../core/theme/glass_widgets.dart';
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
class InvestorsScreen extends StatefulWidget {
  const InvestorsScreen({super.key});

  @override
  State<InvestorsScreen> createState() => _InvestorsScreenState();
}

class _InvestorsScreenState extends State<InvestorsScreen> {
  String _query = '';
  String _selectedFilter = 'All';
  final Set<String> _pitchedIds = {};

  static const _filters = [
    'All',
    'Pre-Seed',
    'Seed',
    'Series A',
    'Angel',
    'VC',
    'AI/Robotics',
    'CleanTech',
    'FinTech',
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final q = _query.trim().toLowerCase();

    final filtered = _nearbyInvestors.where((inv) {
      final matchesFilter = _selectedFilter == 'All' ||
          inv.stageFocus == _selectedFilter ||
          inv.type == _selectedFilter ||
          inv.sectors.contains(_selectedFilter);
      final matchesQuery = q.isEmpty ||
          inv.name.toLowerCase().contains(q) ||
          inv.firm.toLowerCase().contains(q) ||
          inv.city.toLowerCase().contains(q) ||
          inv.sectors.any((s) => s.toLowerCase().contains(q));
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Nearby Interested Investors')),
      body: MeshGradientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search investors, firms, stages, or sectors...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((f) {
                final selected = _selectedFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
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
                            CircleAvatar(
                              radius: 23,
                              backgroundColor: primary.withValues(alpha: 0.14),
                              child: Text(
                                inv.name.substring(0, 1),
                                style: TextStyle(
                                  color: primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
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
