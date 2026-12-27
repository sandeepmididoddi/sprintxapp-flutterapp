import 'package:flutter/material.dart';

import '../theme/glass_widgets.dart';

enum SprintXAvatarCategory {
  minimal('Minimal 3D'),
  characters('Characters'),
  mascots('Mascots'),
  special('Special');

  const SprintXAvatarCategory(this.label);
  final String label;
}

class SprintXAvatarPreset {
  const SprintXAvatarPreset({
    required this.id,
    required this.label,
    required this.roleTag,
    required this.category,
    required this.assetPath,
    required this.fallbackColors,
  });

  final String id;
  final String label;
  final String roleTag;
  final SprintXAvatarCategory category;
  final String assetPath;
  final List<Color> fallbackColors;
}

/// Curated 100% original lightweight 3D avatars bundled in `assets/avatars/`.
/// 25 compressed 256×256 JPEG avatars (~374 KB total) across four cohesive packs:
/// - `Minimal 3D`: 6 ray-marched matte-clay studio busts (SDF PBR lighting)
/// - `Characters`: 6 Pixar-style head-and-shoulders persona portraits
/// - `Mascots`: 6 playful 3D studio mascots on dark/light-safe radial gradients
/// - `Special`: 7 signature expressive SprintX Pixar portraits (founders, legends & makers)
///
/// Deterministic allocation ensures each user keeps the same avatar everywhere
/// until they change it in `Profile → Edit Profile`.
const List<SprintXAvatarPreset> kSprintXAvatarPresets = [
  // Minimal 3D (6)
  SprintXAvatarPreset(
    id: 'min_cap_purple',
    label: 'Cap Violet',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.minimal,
    assetPath: 'assets/avatars/avatar_min_cap_purple.jpg',
    fallbackColors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
  ),
  SprintXAvatarPreset(
    id: 'min_shades_violet',
    label: 'Shades',
    roleTag: 'Investor',
    category: SprintXAvatarCategory.minimal,
    assetPath: 'assets/avatars/avatar_min_shades_violet.jpg',
    fallbackColors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
  ),
  SprintXAvatarPreset(
    id: 'min_glasses_slate',
    label: 'Architect',
    roleTag: 'Mentor',
    category: SprintXAvatarCategory.minimal,
    assetPath: 'assets/avatars/avatar_min_glasses_slate.jpg',
    fallbackColors: [Color(0xFF64748B), Color(0xFF334155)],
  ),
  SprintXAvatarPreset(
    id: 'min_headphones_cyan',
    label: 'Maker',
    roleTag: 'Builder',
    category: SprintXAvatarCategory.minimal,
    assetPath: 'assets/avatars/avatar_min_headphones_cyan.jpg',
    fallbackColors: [Color(0xFF06B6D4), Color(0xFF4F46E5)],
  ),
  SprintXAvatarPreset(
    id: 'min_beanie_mint',
    label: 'Beanie',
    roleTag: 'Student',
    category: SprintXAvatarCategory.minimal,
    assetPath: 'assets/avatars/avatar_min_beanie_mint.jpg',
    fallbackColors: [Color(0xFF10B981), Color(0xFF0F766E)],
  ),
  SprintXAvatarPreset(
    id: 'min_visor_coral',
    label: 'Vision',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.minimal,
    assetPath: 'assets/avatars/avatar_min_visor_coral.jpg',
    fallbackColors: [Color(0xFFEC4899), Color(0xFF7E22CE)],
  ),
  // Characters (6)
  SprintXAvatarPreset(
    id: 'founder_m',
    label: 'Founder',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.characters,
    assetPath: 'assets/avatars/avatar_founder_m.jpg',
    fallbackColors: [Color(0xFF6D28D9), Color(0xFF4F46E5)],
  ),
  SprintXAvatarPreset(
    id: 'founder_f',
    label: 'Builder',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.characters,
    assetPath: 'assets/avatars/avatar_founder_f.jpg',
    fallbackColors: [Color(0xFF9333EA), Color(0xFFDB2777)],
  ),
  SprintXAvatarPreset(
    id: 'mentor_m',
    label: 'Advisor',
    roleTag: 'Mentor',
    category: SprintXAvatarCategory.characters,
    assetPath: 'assets/avatars/avatar_mentor_m.jpg',
    fallbackColors: [Color(0xFF0F766E), Color(0xFF10B981)],
  ),
  SprintXAvatarPreset(
    id: 'mentor_f',
    label: 'VC Lead',
    roleTag: 'Investor',
    category: SprintXAvatarCategory.characters,
    assetPath: 'assets/avatars/avatar_mentor_f.jpg',
    fallbackColors: [Color(0xFF1D4ED8), Color(0xFF0284C7)],
  ),
  SprintXAvatarPreset(
    id: 'student_m',
    label: 'Innovator',
    roleTag: 'Student',
    category: SprintXAvatarCategory.characters,
    assetPath: 'assets/avatars/avatar_student_m.jpg',
    fallbackColors: [Color(0xFF4338CA), Color(0xFF06B6D4)],
  ),
  SprintXAvatarPreset(
    id: 'student_f',
    label: 'Creator',
    roleTag: 'Student',
    category: SprintXAvatarCategory.characters,
    assetPath: 'assets/avatars/avatar_student_f.jpg',
    fallbackColors: [Color(0xFFEC4899), Color(0xFFF97316)],
  ),
  // Mascots (6)
  SprintXAvatarPreset(
    id: 'mascot_robot',
    label: 'AI Bot',
    roleTag: 'Builder',
    category: SprintXAvatarCategory.mascots,
    assetPath: 'assets/avatars/avatar_mascot_robot.jpg',
    fallbackColors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
  ),
  SprintXAvatarPreset(
    id: 'mascot_owl',
    label: 'Scholar',
    roleTag: 'Mentor',
    category: SprintXAvatarCategory.mascots,
    assetPath: 'assets/avatars/avatar_mascot_owl.jpg',
    fallbackColors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
  ),
  SprintXAvatarPreset(
    id: 'mascot_fox',
    label: 'Designer',
    roleTag: 'Creator',
    category: SprintXAvatarCategory.mascots,
    assetPath: 'assets/avatars/avatar_mascot_fox.jpg',
    fallbackColors: [Color(0xFFF97316), Color(0xFF9333EA)],
  ),
  SprintXAvatarPreset(
    id: 'mascot_penguin',
    label: 'Aviator',
    roleTag: 'Student',
    category: SprintXAvatarCategory.mascots,
    assetPath: 'assets/avatars/avatar_mascot_penguin.jpg',
    fallbackColors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
  ),
  SprintXAvatarPreset(
    id: 'mascot_astronaut',
    label: 'Explorer',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.mascots,
    assetPath: 'assets/avatars/avatar_mascot_astronaut.jpg',
    fallbackColors: [Color(0xFF6366F1), Color(0xFF1E1B4B)],
  ),
  SprintXAvatarPreset(
    id: 'mascot_plant',
    label: 'Growth',
    roleTag: 'Community',
    category: SprintXAvatarCategory.mascots,
    assetPath: 'assets/avatars/avatar_mascot_plant.jpg',
    fallbackColors: [Color(0xFF10B981), Color(0xFF047857)],
  ),
  // SprintX Special Signature Portraits (7)
  SprintXAvatarPreset(
    id: 'special_founder',
    label: 'Founder Pro',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_founder.jpg',
    fallbackColors: [Color(0xFF7C3AED), Color(0xFF312E81)],
  ),
  SprintXAvatarPreset(
    id: 'special_visionary',
    label: 'Visionary',
    roleTag: 'Founder',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_visionary.jpg',
    fallbackColors: [Color(0xFFEC4899), Color(0xFF4C1D95)],
  ),
  SprintXAvatarPreset(
    id: 'special_mentor',
    label: 'Legend Mentor',
    roleTag: 'Mentor',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_mentor.jpg',
    fallbackColors: [Color(0xFF0F766E), Color(0xFF0F172A)],
  ),
  SprintXAvatarPreset(
    id: 'special_hackster',
    label: 'Hackster',
    roleTag: 'Builder',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_hackster.jpg',
    fallbackColors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
  ),
  SprintXAvatarPreset(
    id: 'special_spark',
    label: 'Young Spark',
    roleTag: 'Student',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_spark.jpg',
    fallbackColors: [Color(0xFF7C3AED), Color(0xFF38BDF8)],
  ),
  SprintXAvatarPreset(
    id: 'special_legend',
    label: 'Legend',
    roleTag: 'Investor',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_legend.jpg',
    fallbackColors: [Color(0xFF581C87), Color(0xFF09090F)],
  ),
  SprintXAvatarPreset(
    id: 'special_rebel',
    label: 'Rebel',
    roleTag: 'Creator',
    category: SprintXAvatarCategory.special,
    assetPath: 'assets/avatars/avatar_special_rebel.jpg',
    fallbackColors: [Color(0xFFF97316), Color(0xFF8B5CF6)],
  ),
];

/// Deterministically maps `(seed, role)` → a consistent 3D avatar preset.
SprintXAvatarPreset resolveSprintXAvatar({
  String? selectedKey,
  required String seed,
  String? role,
}) {
  if (selectedKey != null && selectedKey.isNotEmpty) {
    final match = kSprintXAvatarPresets.where((p) => p.id == selectedKey).firstOrNull;
    if (match != null) return match;
  }

  final r = (role ?? '').toLowerCase();
  final List<SprintXAvatarPreset> pool;
  if (r.contains('mentor')) {
    pool = kSprintXAvatarPresets
        .where((p) => p.id == 'mentor_m' || p.id == 'mentor_f' || p.id == 'mascot_owl')
        .toList();
  } else if (r.contains('investor') || r.contains('vc') || r.contains('angel')) {
    pool = kSprintXAvatarPresets
        .where((p) => p.id == 'mentor_f' || p.id == 'mentor_m' || p.id == 'mascot_owl')
        .toList();
  } else if (r.contains('tech') || r.contains('ai') || r.contains('engineer')) {
    pool = kSprintXAvatarPresets
        .where((p) => p.id == 'mascot_robot' || p.id == 'mascot_astronaut' || p.id == 'founder_m')
        .toList();
  } else if (r.contains('design') || r.contains('creator')) {
    pool = kSprintXAvatarPresets
        .where((p) => p.id == 'mascot_fox' || p.id == 'student_f' || p.id == 'founder_f')
        .toList();
  } else if (r.contains('student') || r.contains('research')) {
    pool = kSprintXAvatarPresets
        .where((p) => p.id == 'student_m' || p.id == 'student_f' || p.id == 'mascot_penguin')
        .toList();
  } else {
    pool = kSprintXAvatarPresets
        .where((p) => p.id == 'founder_m' || p.id == 'founder_f' || p.id == 'mascot_astronaut')
        .toList();
  }

  final hash = seed.codeUnits.fold<int>(0, (acc, c) => acc + c * 31);
  return pool[hash.abs() % pool.length];
}

/// Reusable circular SprintX avatar showing a crisp 3D persona image
/// with an automatic gradient monogram fallback.
class SprintXAvatar extends StatelessWidget {
  const SprintXAvatar({
    super.key,
    required this.name,
    this.role,
    this.avatarKey,
    this.radius = 22,
    this.borderColor,
    this.borderWidth = 1.5,
  });

  final String name;
  final String? role;
  final String? avatarKey;
  final double radius;
  final Color? borderColor;
  final double borderWidth;

  String get _initials {
    final clean = name.trim();
    if (clean.isEmpty) return 'SX';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final useMonogram = avatarKey == 'monogram';
    final preset = resolveSprintXAvatar(
      selectedKey: useMonogram ? null : avatarKey,
      seed: name,
      role: role,
    );
    final size = radius * 2;

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: borderWidth > 0
              ? Border.all(
                  color: borderColor ?? Colors.white.withValues(alpha: 0.75),
                  width: borderWidth,
                )
              : null,
        ),
        child: ClipOval(
          clipBehavior: Clip.antiAlias,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: preset.fallbackColors,
              ),
            ),
            child: useMonogram
                ? Center(
                    child: Text(
                      _initials,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: radius * 0.62,
                      ),
                    ),
                  )
                : Image.asset(
                    preset.assetPath,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => Center(
                      child: Text(
                        _initials,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: radius * 0.62,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Liquid Glass bottom sheet letting users choose from categorized 3D avatars or initials.
Future<String?> showSprintXAvatarPickerSheet(
  BuildContext context, {
  required String currentName,
  required String? currentRole,
  required String? currentAvatarKey,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      String? selected = currentAvatarKey;
      // 0 = All, 1 = Minimal 3D, 2 = Characters, 3 = Mascots, 4 = Special, 5 = Initials
      int activeTab = currentAvatarKey == 'monogram' ? 5 : 0;

      const tabLabels = ['All', 'Minimal 3D', 'Characters', 'Mascots', 'Special', 'Initials'];

      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final List<SprintXAvatarPreset> visiblePresets;
          if (activeTab == 1) {
            visiblePresets = kSprintXAvatarPresets
                .where((p) => p.category == SprintXAvatarCategory.minimal)
                .toList();
          } else if (activeTab == 2) {
            visiblePresets = kSprintXAvatarPresets
                .where((p) => p.category == SprintXAvatarCategory.characters)
                .toList();
          } else if (activeTab == 3) {
            visiblePresets = kSprintXAvatarPresets
                .where((p) => p.category == SprintXAvatarCategory.mascots)
                .toList();
          } else if (activeTab == 4) {
            visiblePresets = kSprintXAvatarPresets
                .where((p) => p.category == SprintXAvatarCategory.special)
                .toList();
          } else if (activeTab == 5) {
            visiblePresets = const [];
          } else {
            visiblePresets = kSprintXAvatarPresets;
          }

          final isMonogramSelected = selected == 'monogram';
          final previewPreset = resolveSprintXAvatar(
            selectedKey: isMonogramSelected ? null : selected,
            seed: currentName,
            role: currentRole,
          );
          final previewTitle = isMonogramSelected ? 'Initials Monogram' : previewPreset.label;
          final previewSub = isMonogramSelected
              ? 'Clean gradient badge'
              : '${previewPreset.category.label} · ${previewPreset.roleTag}';

          final showMonogramCard = activeTab == 0 || activeTab == 5;
          final itemCount = visiblePresets.length + (showMonogramCard ? 1 : 0);

          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: GlassContainer(
              borderRadius: 28,
              blurSigma: 26,
              boxShadow: const [],
              tintColor: isDark
                  ? const Color(0xFF0C0C18).withValues(alpha: 0.90)
                  : Colors.white.withValues(alpha: 0.90),
              borderColor: isDark
                  ? Colors.white.withValues(alpha: 0.24)
                  : const Color(0xFF7C3AED).withValues(alpha: 0.25),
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
                          'Choose Your Avatar',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '25 original 3D avatars · Change anytime',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Live preview
                        SprintXAvatar(
                          name: currentName,
                          role: currentRole,
                          avatarKey: selected,
                          radius: 40,
                          borderColor: const Color(0xFF7C3AED),
                          borderWidth: 2.5,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          previewTitle,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          previewSub,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? Colors.white54 : Colors.black45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Liquid Glass category tabs
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(tabLabels.length, (i) {
                              final active = activeTab == i;
                              return Padding(
                                padding: EdgeInsets.only(right: i == tabLabels.length - 1 ? 0 : 8),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => setSheetState(() {
                                    activeTab = i;
                                    if (i == 5) selected = 'monogram';
                                  }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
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
                        ),
                        const SizedBox(height: 14),
                        // Responsive grid (scrollable if tall)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.of(ctx).size.height * 0.34,
                          ),
                          child: GridView.builder(
                            shrinkWrap: true,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.90,
                            ),
                            itemCount: itemCount,
                            itemBuilder: (ctx, idx) {
                              final isMonogram =
                                  showMonogramCard && idx == visiblePresets.length;
                              final key = isMonogram ? 'monogram' : visiblePresets[idx].id;
                              final label =
                                  isMonogram ? 'Initials' : visiblePresets[idx].label;
                              final isSelected = selected == key ||
                                  (selected == null && !isMonogram && key == previewPreset.id);

                              return InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => setSheetState(() => selected = key),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: isSelected
                                        ? const Color(0xFF7C3AED).withValues(alpha: 0.16)
                                        : (isDark
                                            ? Colors.white.withValues(alpha: 0.05)
                                            : Colors.black.withValues(alpha: 0.035)),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF7C3AED)
                                          : (isDark
                                              ? Colors.white.withValues(alpha: 0.10)
                                              : Colors.black.withValues(alpha: 0.06)),
                                      width: isSelected ? 1.8 : 1.0,
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            SprintXAvatar(
                                              name: currentName,
                                              role: currentRole,
                                              avatarKey: key,
                                              radius: 26,
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: isSelected
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Positioned(
                                          top: 2,
                                          right: 2,
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFF7C3AED),
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              size: 12,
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
                            onPressed: () => Navigator.of(ctx).pop(selected),
                            child: const Text('Save Avatar'),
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
