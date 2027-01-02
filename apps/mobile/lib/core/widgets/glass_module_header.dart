import 'package:flutter/material.dart';

import '../theme/glass_widgets.dart';

/// Filter item descriptor for [GlassModuleHeader].
class GlassFilterOption {
  const GlassFilterOption({
    required this.value,
    required this.icon,
    this.label,
  });

  final String value;
  final IconData icon;
  final String? label;

  String get displayLabel => label ?? value;
}

/// Reusable Pure Liquid Glass header + Iconly-style Floating Pill Filter Bar
/// + Detached Circular Search Toggle (with red `✕` close button).
///
/// Mirrors the approved `Verified Mentors` aesthetic while letting each module
/// supply its OWN title, subtitle, search hint, and domain-specific filters.
class GlassModuleHeader extends StatefulWidget {
  const GlassModuleHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.filters,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.searchHint,
    required this.onQueryChanged,
    this.trailingAction,
    this.showBackButton = true,
  });

  final String title;
  final String subtitle;
  final List<GlassFilterOption> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterChanged;
  final String searchHint;
  final ValueChanged<String> onQueryChanged;
  final Widget? trailingAction;
  final bool showBackButton;

  @override
  State<GlassModuleHeader> createState() => _GlassModuleHeaderState();
}

class _GlassModuleHeaderState extends State<GlassModuleHeader> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _searchExpanded = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchExpanded = !_searchExpanded;
      if (_searchExpanded) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _searchFocus.requestFocus();
        });
      } else {
        _searchCtrl.clear();
        widget.onQueryChanged('');
        _searchFocus.unfocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final pillTint = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : Colors.white.withValues(alpha: 0.18);
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.42)
        : primary.withValues(alpha: 0.28);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (widget.showBackButton) ...[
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
                    child: BackButton(color: primaryText),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.35,
                        color: primaryText,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.trailingAction != null) ...[
                const SizedBox(width: 8),
                widget.trailingAction!,
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GlassContainer(
                  borderRadius: 32,
                  blurSigma: 24,
                  boxShadow: const [],
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  tintColor: pillTint,
                  borderColor: pillBorder,
                  child: SizedBox(
                    height: 42,
                    child: Material(
                      type: MaterialType.transparency,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _searchExpanded
                            ? Padding(
                                key: const ValueKey('glass_search_input'),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  children: [
                                    Icon(Icons.search_rounded, size: 19, color: primary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: _searchCtrl,
                                        focusNode: _searchFocus,
                                        onChanged: widget.onQueryChanged,
                                        style: TextStyle(fontSize: 13.5, color: primaryText),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          filled: false,
                                          fillColor: Colors.transparent,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          disabledBorder: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                          hintText: widget.searchHint,
                                          hintStyle: TextStyle(
                                            fontSize: 13.5,
                                            color: isDark ? Colors.white54 : Colors.black45,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : SingleChildScrollView(
                                key: const ValueKey('glass_filter_pills'),
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: widget.filters.map((f) {
                                    final selected = f.value == widget.selectedFilter;
                                    return Tooltip(
                                      message: f.displayLabel,
                                      child: GestureDetector(
                                        onTap: () => widget.onFilterChanged(f.value),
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
                                                    ? Colors.white.withValues(alpha: 0.16)
                                                    : Colors.white.withValues(alpha: 0.62))
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(24),
                                            border: selected
                                                ? Border.all(
                                                    color: isDark
                                                        ? Colors.white.withValues(alpha: 0.42)
                                                        : Colors.white.withValues(alpha: 0.90),
                                                    width: 0.9,
                                                  )
                                                : null,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                f.icon,
                                                size: 18,
                                                color: selected
                                                    ? primaryText
                                                    : (isDark ? Colors.white70 : Colors.black54),
                                              ),
                                              if (selected) ...[
                                                const SizedBox(width: 6),
                                                Text(
                                                  f.displayLabel,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: primaryText,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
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
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: _searchExpanded ? 'Close search' : 'Search',
                child: GestureDetector(
                  onTap: _toggleSearch,
                  child: GlassContainer(
                    borderRadius: 27,
                    blurSigma: 24,
                    boxShadow: const [],
                    tintColor: _searchExpanded
                        ? const Color(0xFFEF4444).withValues(alpha: isDark ? 0.22 : 0.14)
                        : pillTint,
                    borderColor: _searchExpanded
                        ? const Color(0xFFEF4444).withValues(alpha: 0.55)
                        : pillBorder,
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Icon(
                        _searchExpanded ? Icons.close_rounded : Icons.search_rounded,
                        size: 21,
                        color: _searchExpanded ? const Color(0xFFEF4444) : primary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pure Liquid Glass 3-dots `⋮` icon button matching `Verified Mentors`.
class GlassMenuButton extends StatelessWidget {
  const GlassMenuButton({
    super.key,
    required this.onTap,
    this.tooltip = 'Menu',
  });

  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? Colors.white : const Color(0xFF0F172A);
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: GlassContainer(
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
            child: Icon(Icons.more_vert_rounded, size: 20, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class GlassMenuItem {
  const GlassMenuItem({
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
}

class GlassMenuSection {
  const GlassMenuSection({
    required this.label,
    required this.items,
  });

  final String label;
  final List<GlassMenuItem> items;
}

/// Opens a sheer Pure Liquid Glass divided bottom sheet menu (matches `Mentors Menu`).
Future<void> showGlassMenuSheet(
  BuildContext context, {
  required String title,
  required List<GlassMenuSection> sections,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
  final subColor = isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF334155);
  final dividerColor = isDark
      ? Colors.white.withValues(alpha: 0.14)
      : Colors.black.withValues(alpha: 0.08);

  return showModalBottomSheet<void>(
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
                      title,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var s = 0; s < sections.length; s++) ...[
                    if (s > 0) Divider(height: 18, color: dividerColor),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
                      child: Text(
                        sections[s].label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.68)
                              : const Color(0xFF0F172A).withValues(alpha: 0.60),
                        ),
                      ),
                    ),
                    for (final item in sections[s].items)
                      ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.iconColor.withValues(alpha: isDark ? 0.22 : 0.16),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: item.iconColor.withValues(alpha: isDark ? 0.42 : 0.30),
                              width: 0.9,
                            ),
                          ),
                          child: Icon(item.icon, color: item.iconColor, size: 19),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        subtitle: Text(
                          item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: subColor),
                        ),
                        trailing: item.trailing ??
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: titleColor.withValues(alpha: 0.65),
                            ),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          item.onTap();
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

