import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_module_header.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

class _HubItem {
  const _HubItem({
    required this.id,
    required this.name,
    required this.type,
    required this.city,
    required this.distance,
    required this.focus,
    required this.programs,
    required this.coordinates,
  });

  final String id;
  final String name;
  final String type;
  final String city;
  final String distance;
  final String focus;
  final String programs;
  final LatLng coordinates;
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
    coordinates: LatLng(17.4348, 78.3845),
  ),
  _HubItem(
    id: 'h2',
    name: 'WE-Hub Foundation',
    type: 'Incubator',
    city: 'Hyderabad',
    distance: '3.2 km away',
    focus: 'Women-led Startups & MSMEs',
    programs: 'Pre-Incubation · Seed Grants · Mentorship',
    coordinates: LatLng(17.4302, 78.4117),
  ),
  _HubItem(
    id: 'h3',
    name: 'IIIT-H CIE Incubator',
    type: 'Incubator',
    city: 'Hyderabad',
    distance: '4.1 km away',
    focus: 'AI Robotics, Vision & Research Spinouts',
    programs: 'Avishkar DeepTech · MedTech Foundry',
    coordinates: LatLng(17.4449, 78.3498),
  ),
  _HubItem(
    id: 'h4',
    name: 'NSRCEL IIM Bangalore',
    type: 'Incubator',
    city: 'Bengaluru',
    distance: 'Bengaluru Hub',
    focus: 'Consumer, FinTech & Social Ventures',
    programs: 'Launchpad · Women Startup Program',
    coordinates: LatLng(12.9310, 77.6020),
  ),
  _HubItem(
    id: 'h5',
    name: 'IIT Madras Research Park',
    type: 'Accelerator',
    city: 'Chennai',
    distance: 'Chennai Hub',
    focus: 'CleanTech, EV & Hardware Systems',
    programs: 'RTBI · HTIC MedTech · Incubation Cell',
    coordinates: LatLng(12.9915, 80.2417),
  ),
];

/// Dedicated Hubs screen: nearby accelerators & innovation hubs ONLY (no Events mixed in)
/// with a real-time interactive street map (MapTiler when `MAP_TILE_API_KEY` is provided,
/// or Carto managed raster tiles out-of-the-box per ADR-010).
class HubsScreen extends StatefulWidget {
  const HubsScreen({super.key});

  @override
  State<HubsScreen> createState() => _HubsScreenState();
}

class _HubsScreenState extends State<HubsScreen> {
  static const _mapTilerKey = String.fromEnvironment('MAP_TILE_API_KEY');

  final MapController _mapController = MapController();
  String _query = '';
  String _filter = 'All';
  int _selectedPinIndex = 0;
  double _zoom = 12.2;
  bool _connectedOnly = false;
  final Set<String> _connectedHubs = {};

  static const List<GlassFilterOption> _filters = [
    GlassFilterOption(value: 'All', icon: Icons.grid_view_rounded),
    GlassFilterOption(value: 'Hyderabad', icon: Icons.location_city_rounded),
    GlassFilterOption(value: 'Bengaluru', icon: Icons.apartment_rounded),
    GlassFilterOption(value: 'Chennai', icon: Icons.domain_rounded),
    GlassFilterOption(value: 'Accelerator', icon: Icons.bolt_rounded),
    GlassFilterOption(value: 'Incubator', icon: Icons.hub_rounded),
  ];

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  String _tileUrlTemplate(bool isDark) {
    if (_mapTilerKey.isNotEmpty) {
      final style = isDark ? 'streets-v2-dark' : 'streets-v2';
      return 'https://api.maptiler.com/maps/$style/{z}/{x}/{y}.png?key=$_mapTilerKey';
    }
    final style = isDark ? 'dark_all' : 'light_all';
    return 'https://{s}.basemaps.cartocdn.com/rastertiles/$style/{z}/{x}/{y}.png';
  }

  void _focusHub(int index) {
    setState(() => _selectedPinIndex = index);
    _mapController.move(_hubsCatalog[index].coordinates, _zoom);
  }

  void _zoomBy(double delta) {
    final nextZoom = (_zoom + delta).clamp(4.0, 18.0);
    setState(() => _zoom = nextZoom);
    _mapController.move(_hubsCatalog[_selectedPinIndex].coordinates, nextZoom);
  }

  void _copyActiveHubLink(_HubItem hub) {
    final coords = '${hub.coordinates.latitude},${hub.coordinates.longitude}';
    Clipboard.setData(
      ClipboardData(text: 'https://maps.google.com/?q=$coords (${hub.name})'),
    );
    showSprintXSnack(context, 'Map link copied for ${hub.name}');
  }

  void _openHubsMenu(_HubItem activePin) {
    showGlassMenuSheet(
      context,
      title: 'Hubs Menu',
      sections: [
        GlassMenuSection(
          label: 'Personal',
          items: [
            GlassMenuItem(
              icon: Icons.handshake_rounded,
              iconColor: const Color(0xFF10B981),
              title: 'Connected Hubs',
              subtitle: _connectedOnly
                  ? 'Showing connected only (${_connectedHubs.length}) — tap to clear'
                  : '${_connectedHubs.length} hub connection(s)',
              trailing: _connectedOnly
                  ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20)
                  : null,
              onTap: () => setState(() => _connectedOnly = !_connectedOnly),
            ),
          ],
        ),
        GlassMenuSection(
          label: 'Map & Discovery',
          items: [
            GlassMenuItem(
              icon: Icons.my_location_rounded,
              iconColor: const Color(0xFF7C3AED),
              title: 'Recenter Map',
              subtitle: 'Focus on ${activePin.name}',
              onTap: () {
                setState(() => _zoom = 12.2);
                _focusHub(_selectedPinIndex);
              },
            ),
            GlassMenuItem(
              icon: Icons.directions_rounded,
              iconColor: const Color(0xFF0EA5E9),
              title: 'Directions to Active Hub',
              subtitle: 'Copy Google Maps link for ${activePin.city}',
              onTap: () => _copyActiveHubLink(activePin),
            ),
            GlassMenuItem(
              icon: Icons.restart_alt_rounded,
              iconColor: const Color(0xFFF59E0B),
              title: 'Reset Filters',
              subtitle: 'Show all cities & hub types',
              onTap: () => setState(() {
                _filter = 'All';
                _query = '';
                _connectedOnly = false;
              }),
            ),
          ],
        ),
        GlassMenuSection(
          label: 'Info',
          items: [
            GlassMenuItem(
              icon: Icons.info_outline_rounded,
              iconColor: const Color(0xFF64748B),
              title: 'Hub Directory Info',
              subtitle: 'Incubator & accelerator partner details',
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Hub Partner Directory'),
                  content: const Text(
                    '• Tap any map pin or card to focus the hub location.\n'
                    '• Connect with T-Hub, WE-Hub & partner incubators for cohort alerts and lab access.\n'
                    '• Use Directions to copy live Google Maps coordinates.',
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
      final matchesConnected = !_connectedOnly || _connectedHubs.contains(h.id);
      return matchesFilter && matchesQuery && matchesConnected;
    }).toList();

    final activePin = _hubsCatalog[_selectedPinIndex.clamp(0, _hubsCatalog.length - 1)];

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GlassModuleHeader(
                title: 'Nearby Hubs & Accelerators',
                subtitle: 'Incubators, accelerators & innovation spaces',
                filters: _filters,
                selectedFilter: _filter,
                onFilterChanged: (v) => setState(() => _filter = v),
                searchHint: 'Search nearby hubs, accelerators, T-Hub...',
                onQueryChanged: (v) => setState(() => _query = v),
                trailingAction: GlassMenuButton(onTap: () => _openHubsMenu(activePin)),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
            // Real-time Interactive Street Map Card
            GlassContainer(
              borderRadius: 22,
              blurSigma: 12,
              padding: const EdgeInsets.all(12),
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 210,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: activePin.coordinates,
                              initialZoom: _zoom,
                              minZoom: 4,
                              maxZoom: 18,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: _tileUrlTemplate(isDark),
                                subdomains: const ['a', 'b', 'c', 'd'],
                                userAgentPackageName: 'com.sprintx.sprintx_mobile',
                              ),
                              MarkerLayer(
                                markers: [
                                  for (var i = 0; i < _hubsCatalog.length; i++)
                                    Marker(
                                      point: _hubsCatalog[i].coordinates,
                                      width: 110,
                                      height: 40,
                                      child: GestureDetector(
                                        onTap: () => _focusHub(i),
                                        child: Center(
                                          child: AnimatedScale(
                                            scale: _selectedPinIndex == i ? 1.12 : 0.94,
                                            duration: const Duration(milliseconds: 180),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _selectedPinIndex == i
                                                    ? primary
                                                    : (isDark
                                                        ? const Color(0xFF1E293B)
                                                        : Colors.white),
                                                borderRadius: BorderRadius.circular(12),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withValues(alpha: 0.24),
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
                                                    color: _selectedPinIndex == i
                                                        ? Colors.white
                                                        : primary,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Flexible(
                                                    child: Text(
                                                      _hubsCatalog[i].name.split(' ').first,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: _selectedPinIndex == i
                                                            ? Colors.white
                                                            : Theme.of(context)
                                                                .colorScheme
                                                                .onSurface,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          // Zoom & Center Controls
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Column(
                              children: [
                                _MapCtrlButton(
                                  icon: Icons.add_rounded,
                                  onTap: () => _zoomBy(1.2),
                                ),
                                const SizedBox(height: 6),
                                _MapCtrlButton(
                                  icon: Icons.remove_rounded,
                                  onTap: () => _zoomBy(-1.2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
                              '${activePin.type} · ${activePin.city} · '
                              '${activePin.coordinates.latitude.toStringAsFixed(4)}, '
                              '${activePin.coordinates.longitude.toStringAsFixed(4)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          final coords =
                              '${activePin.coordinates.latitude},${activePin.coordinates.longitude}';
                          Clipboard.setData(
                            ClipboardData(
                              text: 'https://maps.google.com/?q=$coords (${activePin.name})',
                            ),
                          );
                          showSprintXSnack(context, 'Map link copied for ${activePin.name}');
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
            for (final hub in filtered)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    final idx = _hubsCatalog.indexWhere((e) => e.id == hub.id);
                    if (idx != -1) _focusHub(idx);
                  },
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
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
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

class _MapCtrlButton extends StatelessWidget {
  const _MapCtrlButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: (isDark ? const Color(0xFF141422) : Colors.white).withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(10),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}
