import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/sprintx_alert_toast.dart';
import '../../../../core/widgets/sprintx_avatar.dart';
import '../../../comm/presentation/chat_screen.dart';
import '../../application/social_providers.dart';
import '../../domain/social_models.dart';
import '../user_profile_sheet.dart';

/// Direct inline **3-Section Connections View** (replaces popup sheet & article list in `Connections` tab):
/// 1. **`Suggestions`** — Spacious 2-column GridView of nearby founders & ecosystem builders
/// 2. **`Recommendations`** — Spacious 2-column GridView of verified Investors, Mentors & Founders
/// 3. **`Connected`** — Spacious 2-column GridView of active connections (`Message` → `ChatScreen`)
///
/// Dynamically hydrated from FastAPI (`GET /api/v1/connections/directory?tier=...`) +
/// live WebSocket `connection.updated` events!
class ConnectionsDirectorySection extends ConsumerWidget {
  const ConnectionsDirectorySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(socialFeedProvider);
    final notifier = ref.read(socialFeedProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final suggested = state.suggestedProfiles;
    final recommended = state.recommendedProfiles;
    final connected = state.connectedProfiles;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live Status & Quick Summary Strip
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${suggested.length + recommended.length} to discover · ${connected.length} connected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: subColor,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => notifier.refreshConnectionsDirectory(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: [
                      Icon(Icons.refresh_rounded, size: 14, color: primary),
                      const SizedBox(width: 3),
                      Text(
                        'Refresh',
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // SECTION 1: Suggestions (2-column GridView)
          _SectionHeading(
            title: 'Suggestions',
            subtitle: 'People & hubs near your ecosystem',
            count: suggested.length,
            accent: primary,
            titleColor: titleColor,
            subColor: subColor,
          ),
          const SizedBox(height: 10),
          if (suggested.isEmpty)
            _EmptyTierBox(
              text: 'All suggested builders are connected ✓',
              isDark: isDark,
              subColor: subColor,
            )
          else
            _PeopleGrid(
              profiles: suggested,
              primary: primary,
              isDark: isDark,
              titleColor: titleColor,
              subColor: subColor,
              accentRim: false,
              isConnectedSection: false,
              onTapProfile: (p) => showUserProfileSheet(
                context,
                name: p.name,
                role: p.subtitle,
              ),
              onPrimaryAction: (p) {
                HapticFeedback.selectionClick();
                notifier.toggleConnectProfile(p.id);
                showSprintXSnack(context, 'Connected with ${p.name}!');
              },
            ),
          const SizedBox(height: 20),

          // SECTION 2: Recommendations (2-column GridView)
          _SectionHeading(
            title: 'Recommendations',
            subtitle: 'Verified investors, mentors & top founders',
            count: recommended.length,
            accent: const Color(0xFF10B981),
            titleColor: titleColor,
            subColor: subColor,
          ),
          const SizedBox(height: 10),
          if (recommended.isEmpty)
            _EmptyTierBox(
              text: 'You have connected with all recommended builders ✓',
              isDark: isDark,
              subColor: subColor,
            )
          else
            _PeopleGrid(
              profiles: recommended,
              primary: primary,
              isDark: isDark,
              titleColor: titleColor,
              subColor: subColor,
              accentRim: true,
              isConnectedSection: false,
              onTapProfile: (p) => showUserProfileSheet(
                context,
                name: p.name,
                role: p.subtitle,
              ),
              onPrimaryAction: (p) {
                HapticFeedback.selectionClick();
                notifier.toggleConnectProfile(p.id);
                showSprintXSnack(context, 'Connected with ${p.name}!');
              },
            ),
          const SizedBox(height: 20),

          // SECTION 3: Connected (2-column GridView with Message + Remove)
          _SectionHeading(
            title: 'Connected',
            subtitle: 'Message or collaborate directly',
            count: connected.length,
            accent: const Color(0xFF0EA5E9),
            titleColor: titleColor,
            subColor: subColor,
          ),
          const SizedBox(height: 10),
          if (connected.isEmpty)
            _EmptyTierBox(
              text: 'No connections yet — tap + Connect above to start networking!',
              isDark: isDark,
              subColor: subColor,
            )
          else
            _PeopleGrid(
              profiles: connected,
              primary: primary,
              isDark: isDark,
              titleColor: titleColor,
              subColor: subColor,
              accentRim: false,
              isConnectedSection: true,
              onTapProfile: (p) => showUserProfileSheet(
                context,
                name: p.name,
                role: p.subtitle,
              ),
              onPrimaryAction: (p) => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ChatScreen()),
              ),
              onDisconnect: (p) {
                HapticFeedback.lightImpact();
                notifier.toggleConnectProfile(p.id);
                showSprintXSnack(context, 'Removed ${p.name} from connections.');
              },
            ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.accent,
    required this.titleColor,
    required this.subColor,
  });

  final String title;
  final String subtitle;
  final int count;
  final Color accent;
  final Color titleColor;
  final Color subColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: titleColor,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11.5, color: subColor),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyTierBox extends StatelessWidget {
  const _EmptyTierBox({
    required this.text,
    required this.isDark,
    required this.subColor,
  });

  final String text;
  final bool isDark;
  final Color subColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white.withValues(alpha: 0.66),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.90),
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12.2, color: subColor),
      ),
    );
  }
}

class _PeopleGrid extends StatelessWidget {
  const _PeopleGrid({
    required this.profiles,
    required this.primary,
    required this.isDark,
    required this.titleColor,
    required this.subColor,
    required this.accentRim,
    required this.isConnectedSection,
    required this.onTapProfile,
    required this.onPrimaryAction,
    this.onDisconnect,
  });

  final List<EcosystemProfile> profiles;
  final Color primary;
  final bool isDark;
  final Color titleColor;
  final Color subColor;
  final bool accentRim;
  final bool isConnectedSection;
  final ValueChanged<EcosystemProfile> onTapProfile;
  final ValueChanged<EcosystemProfile> onPrimaryAction;
  final ValueChanged<EcosystemProfile>? onDisconnect;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: profiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        mainAxisExtent: 214,
      ),
      itemBuilder: (context, idx) {
        final p = profiles[idx];
        return _ProfileGridCard(
          profile: p,
          primary: primary,
          isDark: isDark,
          titleColor: titleColor,
          subColor: subColor,
          accentRim: accentRim,
          isConnected: isConnectedSection,
          onTap: () => onTapProfile(p),
          onPrimaryAction: () => onPrimaryAction(p),
          onDisconnect: onDisconnect == null ? null : () => onDisconnect!(p),
        );
      },
    );
  }
}

class _ProfileGridCard extends StatelessWidget {
  const _ProfileGridCard({
    required this.profile,
    required this.primary,
    required this.isDark,
    required this.titleColor,
    required this.subColor,
    required this.accentRim,
    required this.isConnected,
    required this.onTap,
    required this.onPrimaryAction,
    this.onDisconnect,
  });

  final EcosystemProfile profile;
  final Color primary;
  final bool isDark;
  final Color titleColor;
  final Color subColor;
  final bool accentRim;
  final bool isConnected;
  final VoidCallback onTap;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final rimColor = accentRim
        ? const Color(0xFF10B981).withValues(alpha: isDark ? 0.36 : 0.40)
        : (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.94));
    final fillColor = isDark
        ? const Color(0xFF100E1E).withValues(alpha: 0.56)
        : Colors.white.withValues(alpha: 0.80);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: rimColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              if (isConnected && onDisconnect != null)
                Positioned(
                  top: -6,
                  right: -6,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Remove connection',
                    onPressed: onDisconnect,
                    icon: Icon(Icons.close_rounded, size: 16, color: subColor),
                  ),
                ),
              Column(
                children: [
                  SprintXAvatar(
                    name: profile.name,
                    role: profile.subtitle,
                    radius: 30,
                    borderColor: accentRim
                        ? const Color(0xFF10B981).withValues(alpha: 0.65)
                        : Colors.white.withValues(alpha: isDark ? 0.24 : 0.95),
                    borderWidth: 2,
                  ),
                  const SizedBox(height: 9),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          profile.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.2,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                      ),
                      if (profile.isVerified) ...[
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.verified_rounded,
                          size: 13.5,
                          color: Color(0xFF10B981),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    profile.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10.8, color: subColor, height: 1.25),
                  ),
                  const Spacer(),
                  if (profile.mutualLabel.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(
                        profile.mutualLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isConnected
                              ? const Color(0xFF059669)
                              : (isDark ? const Color(0xFFC4B5FD) : primary),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 34,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        backgroundColor: isConnected ? const Color(0xFF10B981) : primary,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: onPrimaryAction,
                      child: Text(
                        isConnected ? 'Message' : '+ Connect',
                        style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
