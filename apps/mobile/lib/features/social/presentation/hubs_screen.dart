import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/glass_widgets.dart';

class _HubItem {
  const _HubItem({
    required this.id,
    required this.name,
    required this.type,
    required this.city,
    required this.distance,
    required this.focus,
    required this.programs,
    required this.pinAlignment,
  });

  final String id;
  final String name;
  final String type;
  final String city;
  final String distance;
  final String focus;
  final String programs;
  final Alignment pinAlignment;
}

const List<_HubItem> _hubsCatalog = [
  _HubItem(
    id: 'h1',
    name: 'T-Hub Innovation Center',
    type: 'Accelerator',
    city: 'Hyderabad',
    distance: '1.8 km away',
    focus: 'DeepTech, EV, AI & SaaS',
    programs: 'Lab32 · T-Angel · Global Market Access',
    pinAlignment: Alignment(-0.35, -0.25),
  ),
  _HubItem(
    id: 'h2',
    name: 'WE-Hub Foundation',
    type: 'Incubator',
    city: 'Hyderabad',
    distance: '3.2 km away',
    focus: 'Women-led Startups & MSMEs',
    programs: 'Pre-Incubation · Seed Grants · Mentorship',
    pinAlignment: Alignment(0.28, -0.45),
  ),
  _HubItem(
    id: 'h3',
    name: 'IIIT-H CIE Incubator',
    type: 'Incubator',
    city: 'Hyderabad',
    distance: '4.1 km away',
    focus: 'AI Robotics, Vision & Research Spinouts',
    programs: 'Avishkar DeepTech · MedTech Foundry',
    pinAlignment: Alignment(-0.62, 0.35),
  ),
  _HubItem(
    id: 'h4',
    name: 'NSRCEL IIM Bangalore',
    type: 'Incubator',
    city: 'Bengaluru',
    distance: 'Bengaluru Hub',
    focus: 'Consumer, FinTech & Social Ventures',
    programs: 'Launchpad · Women Startup Program',
    pinAlignment: Alignment(0.55, 0.25),
  ),
  _HubItem(
    id: 'h5',
    name: 'IIT Madras Research Park',
    type: 'Accelerator',
    city: 'Chennai',
    distance: 'Chennai Hub',
    focus: 'CleanTech, EV & Hardware Systems',
    programs: 'RTBI · HTIC MedTech · Incubation Cell',
    pinAlignment: Alignment(0.05, 0.45),
  ),
];

/// Dedicated Hubs screen: nearby accelerators & innovation hubs ONLY (no Events mixed in)
/// with an interactive nearby map and city/type filters.
class HubsScreen extends StatefulWidget {
  const HubsScreen({super.key});

  @override
  State<HubsScreen> createState() => _HubsScreenState();
}

class _HubsScreenState extends State<HubsScreen> {
  String _query = '';
  String _filter = 'All';
  int _selectedPinIndex = 0;
  final Set<String> _connectedHubs = {};

  static const _filters = [
    'All',
    'Hyderabad',
    'Bengaluru',
    'Chennai',
    'Accelerator',
    'Incubator',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final q = _query.trim().toLowerCase();

    final filtered = _hubsCatalog.where((h) {
      final matchesFilter = _filter == 'All' || h.city == _filter || h.type == _filter;
      final matchesQuery = q.isEmpty ||
          h.name.toLowerCase().contains(q) ||
          h.city.toLowerCase().contains(q) ||
          h.focus.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    final activePin = _hubsCatalog[_selectedPinIndex.clamp(0, _hubsCatalog.length - 1)];

    return Scaffold(
      appBar: AppBar(title: const Text('Nearby Hubs & Accelerators')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search nearby hubs, accelerators, T-Hub...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          // Interactive Nearby Accelerators & Hubs Map
          GlassContainer(
            borderRadius: 22,
            blurSigma: 10,
            padding: const EdgeInsets.all(12),
            tintColor: isDark
                ? const Color(0xFF0E172A).withValues(alpha: 0.78)
                : const Color(0xFFEEF2FF).withValues(alpha: 0.85),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.map_rounded, color: primary, size: 18),
                    const SizedBox(width: 6),
                    const Text(
                      'Nearby Accelerators & Hubs Map',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const Spacer(),
                    Text(
                      activePin.distance,
                      style: TextStyle(
                        color: primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  height: 165,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF0A1020), Color(0xFF172554)]
                          : const [Color(0xFFE0E7FF), Color(0xFFF0FDF4)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Subtle map grid lines
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _MapGridPainter(
                            lineColor: primary.withValues(alpha: isDark ? 0.14 : 0.10),
                          ),
                        ),
                      ),
                      // Interactive Hub Pins
                      for (var i = 0; i < _hubsCatalog.length; i++)
                        Align(
                          alignment: _hubsCatalog[i].pinAlignment,
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPinIndex = i),
                            child: AnimatedScale(
                              scale: _selectedPinIndex == i ? 1.15 : 0.95,
                              duration: const Duration(milliseconds: 180),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _selectedPinIndex == i
                                          ? primary
                                          : (isDark ? const Color(0xFF1E293B) : Colors.white),
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.18),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.location_on_rounded,
                                          size: 13,
                                          color: _selectedPinIndex == i ? Colors.white : primary,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          _hubsCatalog[i].name.split(' ').first,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _selectedPinIndex == i
                                                ? Colors.white
                                                : Theme.of(context).colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activePin.name,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          Text(
                            '${activePin.type} · ${activePin.city} · ${activePin.focus}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: '${activePin.name}, ${activePin.city}'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Location copied: ${activePin.name}')),
                        );
                      },
                      icon: const Icon(Icons.directions_rounded, size: 17),
                      label: const Text('Directions'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((f) {
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          for (final hub in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.apartment_rounded, color: primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hub.name,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              Text(
                                '${hub.type} · ${hub.city} · ${hub.distance}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(86, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: const StadiumBorder(),
                            backgroundColor: _connectedHubs.contains(hub.id)
                                ? Theme.of(context).colorScheme.surfaceContainerHighest
                                : primary,
                            foregroundColor: _connectedHubs.contains(hub.id)
                                ? Theme.of(context).colorScheme.onSurface
                                : Colors.white,
                          ),
                          onPressed: () {
                            setState(() {
                              if (_connectedHubs.contains(hub.id)) {
                                _connectedHubs.remove(hub.id);
                              } else {
                                _connectedHubs.add(hub.id);
                              }
                            });
                          },
                          child: Text(
                            _connectedHubs.contains(hub.id) ? 'Requested' : 'Connect',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Focus: ${hub.focus}', style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      'Programs: ${hub.programs}',
                      style: Theme.of(context).textTheme.bodySmall,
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

class _MapGridPainter extends CustomPainter {
  const _MapGridPainter({required this.lineColor});

  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    for (double x = 24; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 24; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MapGridPainter oldDelegate) => false;
}
