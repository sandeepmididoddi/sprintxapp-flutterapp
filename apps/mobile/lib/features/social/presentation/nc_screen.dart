import 'package:flutter/material.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../comm/presentation/chat_screen.dart';
import 'community_placeholder_screen.dart';

/// 4th bottom-nav tab (`NC` — Network & Opportunities).
/// Delegates cleanly to the redesigned Pure Liquid Glass `CommunityPlaceholderScreen`
/// (`Communities | Jobs` with live FastAPI sync) + quick floating `Messages` button!
class NcScreen extends StatelessWidget {
  const NcScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        const CommunityPlaceholderScreen(),
        Positioned(
          top: 10,
          right: 14,
          child: SafeArea(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ChatScreen()),
                ),
                child: GlassContainer(
                  borderRadius: 999,
                  blurSigma: 20,
                  boxShadow: const [],
                  tintColor: isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : Colors.white.withValues(alpha: 0.72),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Tooltip(
                      message: 'Messages',
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 20,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
