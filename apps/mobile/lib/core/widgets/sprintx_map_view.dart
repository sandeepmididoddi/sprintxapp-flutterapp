import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Single reusable open-source map engine (`flutter_map` + `latlong2`) shared by:
/// - **HubsScreen** (nearby accelerators & registered hubs Rapido/Zepto-style pill tags)
/// - **TicketConfirmationScreen** (embedded live venue map for Events & Cohorts)
///
/// Tile Skin Strategy (ZERO rewrite needed to scale later!):
/// - Default (₹0, no API key required): **OpenStreetMap** (`tile.openstreetmap.org`)
/// - Production SLA upgrade: pass `--dart-define=MAP_TILE_API_KEY=...` for **MapTiler**
///   (or swap this single `_tileUrlTemplate` to Ola Maps / MapmyIndia for India routing!)
class SprintXMapView extends StatelessWidget {
  const SprintXMapView({
    super.key,
    required this.center,
    this.zoom = 13.5,
    this.markers = const [],
    this.mapController,
    this.interactive = true,
    this.height = 170,
    this.borderRadius = 18,
    this.fallbackLabel,
  });

  static const _mapTilerKey = String.fromEnvironment('MAP_TILE_API_KEY');

  final LatLng center;
  final double zoom;
  final List<Marker> markers;
  final MapController? mapController;
  final bool interactive;
  final double height;
  final double borderRadius;
  final String? fallbackLabel;

  static String tileUrlTemplate(bool isDark) {
    if (_mapTilerKey.isNotEmpty) {
      final style = isDark ? 'streets-v2-dark' : 'streets-v2';
      return 'https://api.maptiler.com/maps/$style/{z}/{x}/{y}.png?key=$_mapTilerKey';
    }
    // Free zero-key OpenStreetMap tiles (fixes Carto "API KEY REQUIRED" watermark!).
    return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: isTest
            ? _OfflineVenueFallback(
                label: fallbackLabel ?? '${center.latitude.toStringAsFixed(4)}, ${center.longitude.toStringAsFixed(4)}',
                isDark: isDark,
              )
            : FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: zoom,
                  interactionOptions: InteractionOptions(
                    flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
                  ),
                ),
                children: [
                  ColorFiltered(
                    colorFilter: isDark && _mapTilerKey.isEmpty
                        ? const ColorFilter.matrix(<double>[
                            -0.85, 0, 0, 0, 225,
                            0, -0.85, 0, 0, 225,
                            0, 0, -0.82, 0, 232,
                            0, 0, 0, 1, 0,
                          ])
                        : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                    child: TileLayer(
                      urlTemplate: tileUrlTemplate(isDark),
                      userAgentPackageName: 'com.sprintx.mobile',
                      maxZoom: 19,
                    ),
                  ),
                  if (markers.isNotEmpty) MarkerLayer(markers: markers),
                ],
              ),
      ),
    );
  }
}

/// Rapido/Zepto-style pill marker used for registered SprintX Hubs & Event Venues.
class SprintXMapPinTag extends StatelessWidget {
  const SprintXMapPinTag({
    super.key,
    required this.label,
    this.selected = true,
    this.accentColor = const Color(0xFF7C3AED),
    this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? accentColor : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? Colors.white : accentColor.withValues(alpha: 0.45),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_rounded,
                size: 13,
                color: selected ? Colors.white : accentColor,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: selected ? accentColor : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.4),
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

class _OfflineVenueFallback extends StatelessWidget {
  const _OfflineVenueFallback({required this.label, required this.isDark});

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1E1B4B), Color(0xFF0F172A)]
              : const [Color(0xFFEDE9FE), Color(0xFFE0F2FE)],
        ),
      ),
      alignment: Alignment.center,
      child: SprintXMapPinTag(label: label),
    );
  }
}
