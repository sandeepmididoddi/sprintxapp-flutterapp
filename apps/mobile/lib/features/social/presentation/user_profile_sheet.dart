import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

const Color _kFigmaProfileBlue = Color(0xFF1162F0);
const Color _kFigmaGreenRing = Color(0xFF22E06B);

/// Screen ID: `SOC-MOB-007` — Other User Profile sheet matching Figma `Pro Max - 53..56`.
Future<void> showUserProfileSheet(
  BuildContext context, {
  required String name,
  required String role,
  String bio = 'Angel investor focused on disruptive innovation. Passionate about tech startups.',
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (ctx) => Scaffold(
        backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(ctx).brightness),
        body: MeshGradientBackdrop(
          child: _OtherProfileSheetBody(name: name, role: role, bio: bio),
        ),
      ),
    ),
  );
}

class _OtherProfileSheetBody extends StatefulWidget {
  const _OtherProfileSheetBody({
    required this.name,
    required this.role,
    required this.bio,
  });

  final String name;
  final String role;
  final String bio;

  @override
  State<_OtherProfileSheetBody> createState() => _OtherProfileSheetBodyState();
}

class _OtherProfileSheetBodyState extends State<_OtherProfileSheetBody> {
  int _tab = 0;
  bool _following = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    return Column(
      children: [
        // Adaptive Pure Liquid Glass profile header block
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF130C29).withValues(alpha: 0.92),
                      const Color(0xFF4C1D95).withValues(alpha: 0.72),
                    ]
                  : [
                      const Color(0xFF6D28D9).withValues(alpha: 0.90),
                      const Color(0xFF0EA5E9).withValues(alpha: 0.84),
                    ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: SafeArea(
            bottom: false,
            child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.chevron_left, color: Colors.white),
                    label: const Text('Back', style: TextStyle(color: Colors.white)),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          showSprintXSnack(context, 'Profile link copied for ${widget.name}.');
                        },
                        icon: const Icon(Icons.share_rounded, color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: _kFigmaGreenRing, width: 3.5),
                    ),
                    child: Center(
                      child: Text(
                        widget.name.isEmpty ? 'S' : widget.name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: _kFigmaProfileBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.role,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _MiniStat('1.2k', 'Followers'),
                            _MiniStat('20', 'Connections'),
                            _MiniStat('726', 'Articles'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.textPrimary,
                        minimumSize: const Size(0, 40),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => setState(() => _following = !_following),
                      child: Text(_following ? 'Following' : 'Follow'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.textPrimary,
                        minimumSize: const Size(0, 40),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        showSprintXSnack(context, 'Connection request sent to ${widget.name}.');
                      },
                      child: const Text('Connect'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          ),
        ),
        // Adaptive Liquid Glass segmented tab bar
        Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF121122).withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.92),
            ),
          ),
          child: Row(
            children: ['Bio', 'Passion', 'Community', 'Portfolio'].asMap().entries.map((entry) {
              final active = _tab == entry.key;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _tab = entry.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : titleColor,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: TransitionDeferred(
            child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            child: _tab == 0
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: ListTile(
                        title: const Text('About me',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(widget.bio),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        title:
                            const Text('Status', style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('Role: ${widget.role}'),
                      ),
                    ),
                  ],
                )
              : _tab == 1
                  ? const Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text('Founder')),
                        Chip(label: Text('Investor')),
                        Chip(label: Text('Venture Capitalist (VC)')),
                        Chip(label: Text('Angel Investor')),
                        Chip(label: Text('Accelerator/Incubator')),
                        Chip(label: Text('Student/Researcher')),
                      ],
                    )
                  : _tab == 2
                      ? const Card(
                          child: ListTile(
                            leading: Icon(Icons.groups_rounded, color: _kFigmaProfileBlue),
                            title: Text('Community Involvement',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('Active in 5 startup communities · 3 innovation hubs'),
                          ),
                        )
                      : const Card(
                          child: ListTile(
                            leading: Icon(Icons.trending_up_rounded, color: AppColors.accentGreen),
                            title: Text('Investments & Portfolio',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              '• FinTech Solutions\n• HealthTech Innovations\n• EdTech Network',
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

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }
}
