import 'package:flutter/material.dart';

import '../theme/glass_widgets.dart';
import 'sprintx_avatar.dart';

enum SprintXCoverCategory {
  gems('4I Gems'),
  themes('Themes');

  const SprintXCoverCategory(this.label);
  final String label;
}

class SprintXCoverPreset {
  const SprintXCoverPreset({
    required this.id,
    required this.title,
    required this.category,
    required this.gradientColors,
    required this.glowColor,
    required this.lightIcons,
    this.gemAssetPath,
    this.gemTilt = 0.08,
  });

  final String id;
  final String title;
  final SprintXCoverCategory category;
  final List<Color> gradientColors;
  final Color glowColor;
  final bool lightIcons;
  final String? gemAssetPath;
  final double gemTilt;
}

/// 10 curated SprintX Profile cover backgrounds:
/// - **4 4I Path Gem covers** (reusing existing transparent 3D gem assets with title name only)
/// - **6 lightweight gradient wave themes** (0 KB extra bundled assets)
const List<SprintXCoverPreset> kSprintXCoverPresets = [
  // 4I Path Gem Covers (4) — title name only!
  SprintXCoverPreset(
    id: 'gem_amethyst',
    title: 'Amethyst',
    category: SprintXCoverCategory.gems,
    gradientColors: [Color(0xFF1F0C3A), Color(0xFF4C1D95), Color(0xFF7E22CE)],
    glowColor: Color(0xFFEC4899),
    lightIcons: true,
    gemAssetPath: 'assets/images/gem_amethyst.png',
    gemTilt: -0.10,
  ),
  SprintXCoverPreset(
    id: 'gem_amber',
    title: 'Amber',
    category: SprintXCoverCategory.gems,
    gradientColors: [Color(0xFF2B1206), Color(0xFF7C2D12), Color(0xFFC2410C)],
    glowColor: Color(0xFFFB923C),
    lightIcons: true,
    gemAssetPath: 'assets/images/gem_amber.png',
    gemTilt: 0.08,
  ),
  SprintXCoverPreset(
    id: 'gem_quartz',
    title: 'Smoky Quartz',
    category: SprintXCoverCategory.gems,
    gradientColors: [Color(0xFF0E0E14), Color(0xFF27272A), Color(0xFF44403C)],
    glowColor: Color(0xFFF59E0B),
    lightIcons: true,
    gemAssetPath: 'assets/images/gem_quartz.png',
    gemTilt: -0.06,
  ),
  SprintXCoverPreset(
    id: 'gem_emerald',
    title: 'Emerald',
    category: SprintXCoverCategory.gems,
    gradientColors: [Color(0xFF052E22), Color(0xFF065F46), Color(0xFF047857)],
    glowColor: Color(0xFF34D399),
    lightIcons: true,
    gemAssetPath: 'assets/images/gem_emerald.png',
    gemTilt: 0.07,
  ),
  // Classic & Gradient Themes (6)
  SprintXCoverPreset(
    id: 'cyan_wave',
    title: 'Cyan Wave',
    category: SprintXCoverCategory.themes,
    gradientColors: [Color(0xFF63F5FF), Color(0xFFBDFBFF), Color(0xFFFFFFFF)],
    glowColor: Color(0xFF06B6D4),
    lightIcons: false,
  ),
  SprintXCoverPreset(
    id: 'royal_violet',
    title: 'Royal Violet',
    category: SprintXCoverCategory.themes,
    gradientColors: [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFFA78BFA)],
    glowColor: Color(0xFFC084FC),
    lightIcons: true,
  ),
  SprintXCoverPreset(
    id: 'midnight_nebula',
    title: 'Midnight',
    category: SprintXCoverCategory.themes,
    gradientColors: [Color(0xFF090915), Color(0xFF1E1B4B), Color(0xFF312E81)],
    glowColor: Color(0xFF38BDF8),
    lightIcons: true,
  ),
  SprintXCoverPreset(
    id: 'sunset_coral',
    title: 'Sunset',
    category: SprintXCoverCategory.themes,
    gradientColors: [Color(0xFFBE185D), Color(0xFFEC4899), Color(0xFFFB923C)],
    glowColor: Color(0xFFFDE68A),
    lightIcons: true,
  ),
  SprintXCoverPreset(
    id: 'ocean_glass',
    title: 'Ocean',
    category: SprintXCoverCategory.themes,
    gradientColors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF38BDF8)],
    glowColor: Color(0xFF67E8F9),
    lightIcons: true,
  ),
  SprintXCoverPreset(
    id: 'slate_minimal',
    title: 'Slate',
    category: SprintXCoverCategory.themes,
    gradientColors: [Color(0xFF1E293B), Color(0xFF475569), Color(0xFF94A3B8)],
    glowColor: Color(0xFFE2E8F0),
    lightIcons: true,
  ),
];

SprintXCoverPreset resolveSprintXCover(String? key) {
  if (key != null && key.isNotEmpty) {
    final match = kSprintXCoverPresets.where((p) => p.id == key).firstOrNull;
    if (match != null) return match;
  }
  return kSprintXCoverPresets[4]; // Cyan Wave default
}

/// Returns clean gradient-only wave colors (zero 3D gem artwork) for compact
/// Mentor / Role cards. Uses the user's live profile `preferredCoverKey` when
/// provided, or assigns one of the 6 gradient wave `themes` deterministically.
List<Color> resolveWaveCoverColors({
  required String seedId,
  String? preferredCoverKey,
}) {
  if (preferredCoverKey != null && preferredCoverKey.isNotEmpty) {
    return resolveSprintXCover(preferredCoverKey).gradientColors;
  }
  final waveThemes = kSprintXCoverPresets
      .where((p) => p.category == SprintXCoverCategory.themes)
      .toList();
  final idx = seedId.codeUnits.fold<int>(0, (acc, c) => acc + c) % waveThemes.length;
  return waveThemes[idx].gradientColors;
}

class _CoverWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.22,
        size.height * 0.42,
        size.width * 0.52,
        size.height * 0.68,
      )
      ..quadraticBezierTo(
        size.width * 0.80,
        size.height * 0.90,
        size.width,
        size.height * 0.62,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Renders the curved SprintX profile cover header (supports both 4I Gem covers and gradient themes).
class SprintXCoverBanner extends StatelessWidget {
  const SprintXCoverBanner({
    super.key,
    required this.cover,
    this.height = 175,
    this.applyWaveClip = true,
    this.compact = false,
  });

  final SprintXCoverPreset cover;
  final double height;
  final bool applyWaveClip;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Base studio gradient
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: cover.gradientColors,
              ),
            ),
          ),
          // Soft ambient glow orb
          Positioned(
            right: compact ? -14 : 10,
            top: compact ? -10 : 6,
            child: Container(
              width: compact ? 86 : 165,
              height: compact ? 86 : 165,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    cover.glowColor.withValues(alpha: cover.gemAssetPath != null ? 0.52 : 0.34),
                    cover.glowColor.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Secondary subtle sheen orb for depth
          Positioned(
            left: compact ? -20 : -36,
            bottom: compact ? -18 : -20,
            child: Container(
              width: compact ? 76 : 140,
              height: compact ? 76 : 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: cover.lightIcons ? 0.14 : 0.32),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Optional individual 4I Path Gem artwork floating clearly below top-right icons
          if (cover.gemAssetPath != null)
            Positioned(
              right: compact ? 8 : 22,
              top: compact ? 6 : 62,
              bottom: compact ? 6 : 16,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: cover.gemTilt,
                  child: Image.asset(
                    cover.gemAssetPath!,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (!applyWaveClip) return content;
    return ClipPath(clipper: _CoverWaveClipper(), child: content);
  }
}

/// Pure Liquid Glass bottom sheet letting users choose from 10 cover backgrounds
/// (4 individual 4I Path Gem covers + 6 curated gradient wave themes).
Future<String?> showSprintXCoverPickerSheet(
  BuildContext context, {
  required String currentName,
  required String? currentRole,
  required String? currentAvatarKey,
  required String? currentCoverKey,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      String selectedId = resolveSprintXCover(currentCoverKey).id;
      // 0 = All, 1 = 4I Gems, 2 = Themes
      int activeTab = 0;
      const tabLabels = ['All', '4I Gems', 'Themes'];

      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final activePreset = resolveSprintXCover(selectedId);
          final List<SprintXCoverPreset> visible;
          if (activeTab == 1) {
            visible = kSprintXCoverPresets
                .where((c) => c.category == SprintXCoverCategory.gems)
                .toList();
          } else if (activeTab == 2) {
            visible = kSprintXCoverPresets
                .where((c) => c.category == SprintXCoverCategory.themes)
                .toList();
          } else {
            visible = kSprintXCoverPresets;
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: GlassContainer(
              borderRadius: 28,
              blurSigma: 26,
              boxShadow: const [],
              tintColor: isDark
                  ? const Color(0xFF0C0C18).withValues(alpha: 0.90)
                  : Colors.white.withValues(alpha: 0.92),
              borderColor: isDark
                  ? Colors.white.withValues(alpha: 0.24)
                  : const Color(0xFF7C3AED).withValues(alpha: 0.26),
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Cover Background',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '4I Gems & 6 curated themes · Tap to preview',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Live miniature profile header preview
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            height: 108,
                            width: double.infinity,
                            color: isDark ? const Color(0xFF141422) : Colors.white,
                            child: Stack(
                              children: [
                                SprintXCoverBanner(
                                  cover: activePreset,
                                  height: 92,
                                ),
                                Positioned(
                                  left: 14,
                                  bottom: 8,
                                  child: Row(
                                    children: [
                                      SprintXAvatar(
                                        name: currentName,
                                        role: currentRole,
                                        avatarKey: currentAvatarKey,
                                        radius: 26,
                                        borderColor: const Color(0xFF22E06B),
                                        borderWidth: 2.2,
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (isDark ? Colors.black : Colors.white)
                                              .withValues(alpha: 0.78),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Text(
                                          activePreset.title,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? Colors.white : Colors.black87,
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
                        const SizedBox(height: 12),
                        // Liquid Glass filter tabs
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(tabLabels.length, (i) {
                            final active = activeTab == i;
                            return Padding(
                              padding: EdgeInsets.only(right: i == tabLabels.length - 1 ? 0 : 8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => setSheetState(() => activeTab = i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: active
                                        ? const Color(0xFF7C3AED).withValues(alpha: 0.20)
                                        : (isDark
                                            ? Colors.white.withValues(alpha: 0.06)
                                            : Colors.black.withValues(alpha: 0.04)),
                                    border: Border.all(
                                      color: active
                                          ? const Color(0xFF7C3AED)
                                          : (isDark
                                              ? Colors.white.withValues(alpha: 0.16)
                                              : Colors.black.withValues(alpha: 0.10)),
                                      width: active ? 1.4 : 1.0,
                                    ),
                                  ),
                                  child: Text(
                                    tabLabels[i],
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                      color: active
                                          ? (isDark ? Colors.white : const Color(0xFF5B21B6))
                                          : (isDark ? Colors.white70 : Colors.black87),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        // 2-column cover swatch grid
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.of(ctx).size.height * 0.36,
                          ),
                          child: GridView.builder(
                            shrinkWrap: true,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 1.95,
                            ),
                            itemCount: visible.length,
                            itemBuilder: (ctx, idx) {
                              final preset = visible[idx];
                              final isSelected = preset.id == selectedId;
                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => setSheetState(() => selectedId = preset.id),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF7C3AED)
                                          : (isDark
                                              ? Colors.white.withValues(alpha: 0.14)
                                              : Colors.black.withValues(alpha: 0.10)),
                                      width: isSelected ? 2.4 : 1.0,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      SprintXCoverBanner(
                                        cover: preset,
                                        height: 90,
                                        applyWaveClip: false,
                                        compact: true,
                                      ),
                                      // Only the title name (for 4I Gems: strictly gem title name only!)
                                      Positioned(
                                        left: 10,
                                        bottom: 8,
                                        right: preset.gemAssetPath != null ? 54 : 10,
                                        child: Text(
                                          preset.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: preset.lightIcons
                                                ? Colors.white
                                                : Colors.black87,
                                            shadows: preset.lightIcons
                                                ? const [
                                                    Shadow(
                                                      color: Colors.black45,
                                                      blurRadius: 6,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        Positioned(
                                          top: 6,
                                          left: 6,
                                          child: Container(
                                            width: 20,
                                            height: 20,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFF7C3AED),
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              size: 13,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(selectedId),
                            child: const Text('Apply Cover'),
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
    },
  );
}
