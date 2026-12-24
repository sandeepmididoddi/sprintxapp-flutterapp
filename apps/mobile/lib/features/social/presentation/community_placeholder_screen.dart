import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../events/presentation/events_tab_view.dart';

class EcosystemCommunity {
  const EcosystemCommunity({
    required this.id,
    required this.name,
    required this.subtitle,
    this.requested = false,
  });

  final String id;
  final String name;
  final String subtitle;
  final bool requested;

  EcosystemCommunity copyWith({bool? requested}) => EcosystemCommunity(
        id: id,
        name: name,
        subtitle: subtitle,
        requested: requested ?? this.requested,
      );
}

class EcosystemJob {
  const EcosystemJob({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.jobType,
    required this.experience,
    required this.description,
    this.applied = false,
  });

  final String id;
  final String title;
  final String company;
  final String location;
  final String jobType;
  final String experience;
  final String description;
  final bool applied;

  EcosystemJob copyWith({bool? applied}) => EcosystemJob(
        id: id,
        title: title,
        company: company,
        location: location,
        jobType: jobType,
        experience: experience,
        description: description,
        applied: applied ?? this.applied,
      );
}

class EcosystemState {
  const EcosystemState({
    required this.communities,
    required this.jobs,
    this.tab = 0, // 0 = Hubs, 1 = Events
    this.query = '',
  });

  final List<EcosystemCommunity> communities;
  final List<EcosystemJob> jobs;
  final int tab;
  final String query;

  EcosystemState copyWith({
    List<EcosystemCommunity>? communities,
    List<EcosystemJob>? jobs,
    int? tab,
    String? query,
  }) =>
      EcosystemState(
        communities: communities ?? this.communities,
        jobs: jobs ?? this.jobs,
        tab: tab ?? this.tab,
        query: query ?? this.query,
      );
}

class EcosystemNotifier extends Notifier<EcosystemState> {
  @override
  EcosystemState build() => const EcosystemState(
        communities: [
          EcosystemCommunity(id: 'c1', name: 'SprintX.Com Joint Community', subtitle: '1M Connects'),
          EcosystemCommunity(id: 'c2', name: 'AI Robotics', subtitle: '10M Connects'),
          EcosystemCommunity(id: 'c3', name: 'Early Stage Startups', subtitle: '80k Connects'),
          EcosystemCommunity(id: 'c4', name: 'Investments', subtitle: '10K Explorers'),
          EcosystemCommunity(id: 'c5', name: 'Co-Founders Choice', subtitle: '40K Connects'),
        ],
        jobs: [
          EcosystemJob(
            id: 'j1',
            title: 'Battery Systems Engineer',
            company: 'GreenCharge',
            location: 'Hyderabad · Hybrid',
            jobType: 'Full-time',
            experience: '1–3 yrs',
            description:
                'Build next-gen EV battery swapping station firmware and cloud telemetry with GreenCharge.',
          ),
          EcosystemJob(
            id: 'j2',
            title: 'Flutter Product Engineer',
            company: 'Quantum.ai',
            location: 'Bengaluru · Remote',
            jobType: 'Full-time',
            experience: '2–4 yrs',
            description:
                'Own mobile experiences for AI robotics dashboards, real-time alerts, and startup workflows.',
          ),
          EcosystemJob(
            id: 'j3',
            title: 'Robotics Perception Intern',
            company: 'Urobotics',
            location: 'Hyderabad · Onsite',
            jobType: 'Internship',
            experience: '0–1 yr',
            description:
                'Work alongside founders on computer vision pipelines for industrial automation pilots.',
          ),
        ],
      );

  void selectTab(int tab) => state = state.copyWith(tab: tab);
  void setQuery(String q) => state = state.copyWith(query: q);

  void requestJoin(String id) {
    state = state.copyWith(
      communities: state.communities
          .map((c) => c.id == id ? c.copyWith(requested: true) : c)
          .toList(),
    );
  }

  void applyJob(String id) {
    state = state.copyWith(
      jobs: state.jobs.map((j) => j.id == id ? j.copyWith(applied: true) : j).toList(),
    );
  }
}

final ecosystemProvider = NotifierProvider<EcosystemNotifier, EcosystemState>(
  EcosystemNotifier.new,
);

/// Hubs Screen (per annotated image 1):
/// ONLY side-by-side `Hubs` | `Events` tabs separated by a vertical divider line.
/// (`Communities` moved to `NC` tab; `Jobs` moved to Home screen bottom.)
class CommunityPlaceholderScreen extends ConsumerWidget {
  const CommunityPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ecosystemProvider);
    final notifier = ref.read(ecosystemProvider.notifier);
    final q = state.query.trim().toLowerCase();
    final primary = Theme.of(context).colorScheme.primary;
    final activeTab = state.tab == 1 ? 1 : 0;

    final hubs = const [
      ('T-Hub Innovation Center', 'Innovation Hub · Hyderabad'),
      ('IIT Madras Research Park', 'Accelerator · Chennai'),
      ('NSRCEL IIM Bangalore', 'Incubator · Bengaluru'),
    ].where((h) => q.isEmpty || h.$1.toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Hubs & Events')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              onChanged: notifier.setQuery,
              decoration: const InputDecoration(
                hintText: 'Search hubs or events...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          // Side-by-side `Hubs` | `Events` tabs separated by a vertical line
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                      onTap: () => notifier.selectTab(0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: activeTab == 0 ? primary : Colors.transparent,
                          borderRadius: const BorderRadius.horizontal(left: Radius.circular(13)),
                        ),
                        child: Text(
                          'Hubs',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: activeTab == 0 ? Colors.white : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Theme.of(context).dividerColor,
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(14)),
                      onTap: () => notifier.selectTab(1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: activeTab == 1 ? primary : Colors.transparent,
                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(13)),
                        ),
                        child: Text(
                          'Events',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: activeTab == 1 ? Colors.white : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: activeTab == 0
                  ? hubs
                      .map(
                        (h) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () {
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Theme.of(context).colorScheme.surface,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                ),
                                builder: (ctx) => Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        h.$1,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        h.$2,
                                        style: const TextStyle(color: AppColors.textSecondary),
                                      ),
                                      const SizedBox(height: 18),
                                      ElevatedButton(
                                        onPressed: () => Navigator.of(ctx).pop(),
                                        child: const Text('Close'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.lavenderWash,
                              child: Icon(Icons.apartment_rounded, color: AppColors.accentViolet),
                            ),
                            title: Text(h.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(h.$2),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      )
                      .toList()
                  : [EventsTabView(query: q)],
            ),
          ),
        ],
      ),
    );
  }
}
