import 'package:flutter/material.dart';

import '../theme/glass_widgets.dart';

/// Structured rule row inside [showGlassGuidelinesDialog] (replaces boring `•` bullets).
class GlassRuleItem {
  const GlassRuleItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
}

/// Shows a modern, trendy **Pure Liquid Glass Guidelines & Caution Modal**
/// with structured icon rule cards, a severity-based escalation caution banner
/// (`Warning → Suspension → Termination`), and an optional link to full
/// Privacy Policy & Terms & Conditions.
Future<void> showGlassGuidelinesDialog(
  BuildContext context, {
  required String categoryTag,
  required String title,
  required IconData headerIcon,
  required Color accentColor,
  required List<GlassRuleItem> rules,
  bool showEscalationCaution = true,
  String confirmLabel = 'I Understand & Continue',
  VoidCallback? onViewFullPolicies,
  String fullPoliciesLabel = 'View Privacy Policy & Terms',
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
  final subColor = isDark ? Colors.white.withValues(alpha: 0.74) : const Color(0xFF334155);

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.50 : 0.24),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 680),
        child: GlassContainer(
          borderRadius: 28,
          blurSigma: 26,
          boxShadow: const [],
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.62)
              : Colors.white.withValues(alpha: 0.72),
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.92),
          child: Material(
            type: MaterialType.transparency,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header row: glowing icon badge + category tag + close
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: isDark ? 0.24 : 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: accentColor.withValues(alpha: isDark ? 0.48 : 0.34),
                            width: 1,
                          ),
                        ),
                        child: Icon(headerIcon, color: accentColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                categoryTag.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: accentColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: titleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close_rounded, color: subColor, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Structured icon rule cards
                  for (final rule in rules)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.white.withValues(alpha: 0.56),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: rule.color.withValues(alpha: isDark ? 0.22 : 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(rule.icon, color: rule.color, size: 17),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rule.title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  rule.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    color: subColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Severity-based escalation caution banner
                  if (showEscalationCaution) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: const Color(0xFFDC2626).withValues(alpha: isDark ? 0.18 : 0.10),
                        border: Border.all(
                          color: const Color(0xFFDC2626).withValues(alpha: isDark ? 0.45 : 0.34),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFDC2626),
                            ),
                            child: const Icon(
                              Icons.priority_high_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Compliance Caution',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Failure to follow these guidelines may result in Warning → Temporary Suspension (7–30 days) → Permanent Account Termination based on issue severity. Audit snapshots are retained privately for 90 days.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.35,
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.86)
                                        : const Color(0xFF7F1D1D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (onViewFullPolicies != null) ...[
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onViewFullPolicies();
                        },
                        icon: Icon(Icons.policy_outlined, size: 16, color: accentColor),
                        label: Text(
                          fullPoliciesLabel,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(120, 48),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(confirmLabel),
                    ),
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

/// Modern **Pure Liquid Glass Sort Picker** replacing plain white `SimpleDialog`.
Future<void> showGlassSortDialog(
  BuildContext context, {
  required String title,
  required List<String> options,
  required String selected,
  required ValueChanged<String> onSelected,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final primary = Theme.of(context).colorScheme.primary;
  final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.22),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: GlassContainer(
        borderRadius: 26,
        blurSigma: 24,
        boxShadow: const [],
        tintColor: isDark
            ? const Color(0xFF0B0B16).withValues(alpha: 0.62)
            : Colors.white.withValues(alpha: 0.72),
        borderColor: isDark
            ? Colors.white.withValues(alpha: 0.34)
            : Colors.white.withValues(alpha: 0.92),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                ),
                for (final opt in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        onSelected(opt);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: opt == selected
                              ? primary.withValues(alpha: isDark ? 0.24 : 0.14)
                              : Colors.transparent,
                          border: opt == selected
                              ? Border.all(color: primary.withValues(alpha: 0.45))
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              opt == selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 19,
                              color: opt == selected
                                  ? primary
                                  : (isDark ? Colors.white54 : Colors.black45),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              opt,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: opt == selected ? FontWeight.w700 : FontWeight.w500,
                                color: titleColor,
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
        ),
      ),
    ),
  );
}

/// Modern **Pure Liquid Glass Info / Status / Destructive Confirm Modal**.
Future<void> showGlassConfirmDialog(
  BuildContext context, {
  required String title,
  required Widget body,
  required IconData icon,
  required Color accentColor,
  String confirmLabel = 'Got it',
  String? cancelLabel,
  VoidCallback? onConfirm,
  String? cautionNote,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.50 : 0.24),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: GlassContainer(
          borderRadius: 28,
          blurSigma: 26,
          boxShadow: const [],
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.64)
              : Colors.white.withValues(alpha: 0.74),
          borderColor: isDark
              ? Colors.white.withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.92),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: isDark ? 0.24 : 0.14),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.42),
                          ),
                        ),
                        child: Icon(icon, color: accentColor, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DefaultTextStyle(
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.42,
                      color: isDark ? Colors.white.withValues(alpha: 0.84) : const Color(0xFF334155),
                    ),
                    child: body,
                  ),
                  if (cautionNote != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: accentColor.withValues(alpha: isDark ? 0.16 : 0.10),
                        border: Border.all(color: accentColor.withValues(alpha: 0.36)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.priority_high_rounded, color: accentColor, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cautionNote,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (cancelLabel != null) ...[
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(80, 46),
                              ),
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: Text(cancelLabel),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(80, 46),
                            ),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              onConfirm?.call();
                            },
                            child: Text(confirmLabel),
                          ),
                        ),
                      ),
                    ],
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
