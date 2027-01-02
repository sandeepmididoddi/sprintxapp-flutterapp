import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/auth_header.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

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
    this.tab = 0, // 0 = Communities, 1 = Jobs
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
  EcosystemState build() {
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(_hydrateFromApi);
    }
    return const EcosystemState(
      communities: [
        EcosystemCommunity(id: 'c1', name: 'SprintX Joint Community', subtitle: '1M Connects · Global'),
        EcosystemCommunity(id: 'c2', name: 'AI Robotics Collective', subtitle: '10K Builders · Hyderabad'),
        EcosystemCommunity(id: 'c3', name: 'Early Stage Founders', subtitle: '80K Connects · Seed'),
        EcosystemCommunity(id: 'c4', name: 'Angel Investments Circle', subtitle: '10K Explorers · VCs'),
        EcosystemCommunity(id: 'c5', name: 'Co-Founders Choice', subtitle: '40K Connects · Matching'),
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
  }

  Future<void> _hydrateFromApi() async {
    try {
      final auth = await getFirebaseAuthOptions();
      if (auth == null) return;
      final dio = ref.read(dioProvider);
      final cResp = await dio.get<List<dynamic>>('/communities', options: auth);
      final jResp = await dio.get<List<dynamic>>('/jobs', options: auth);

      final nextComms = cResp.data
          ?.whereType<Map<String, dynamic>>()
          .map((j) => EcosystemCommunity(
                id: j['id'].toString(),
                name: j['name']?.toString() ?? 'Community',
                subtitle: j['description']?.toString() ?? 'SprintX Ecosystem',
              ))
          .toList();
      final nextJobs = jResp.data
          ?.whereType<Map<String, dynamic>>()
          .map((j) => EcosystemJob(
                id: j['id'].toString(),
                title: j['title']?.toString() ?? 'Role',
                company: j['company_name']?.toString() ?? 'Startup',
                location: j['location']?.toString() ?? 'Hyderabad',
                jobType: j['job_type']?.toString() ?? 'Full-time',
                experience: j['experience_level']?.toString() ?? '1–3 yrs',
                description: j['description']?.toString() ?? '',
              ))
          .toList();

      state = state.copyWith(
        communities: (nextComms != null && nextComms.isNotEmpty)
            ? [...nextComms, ...state.communities]
            : state.communities,
        jobs: (nextJobs != null && nextJobs.isNotEmpty) ? [...nextJobs, ...state.jobs] : state.jobs,
      );
    } catch (_) {
      // Safe offline fallback.
    }
  }

  void selectTab(int tab) => state = state.copyWith(tab: tab);
  void setQuery(String q) => state = state.copyWith(query: q);

  void requestJoin(String id) {
    state = state.copyWith(
      communities: state.communities
          .map((c) => c.id == id ? c.copyWith(requested: true) : c)
          .toList(),
    );
    if (!id.startsWith('c')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>('/communities/$id/join', options: auth);
        } catch (_) {}
      }());
    }
  }

  void applyJob(String id) {
    state = state.copyWith(
      jobs: state.jobs.map((j) => j.id == id ? j.copyWith(applied: true) : j).toList(),
    );
    if (!id.startsWith('j')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>(
                '/jobs/$id/apply',
                data: {'cover_note': 'Applied via SprintX Mobile App'},
                options: auth,
              );
        } catch (_) {}
      }());
    }
  }
}

final ecosystemProvider = NotifierProvider<EcosystemNotifier, EcosystemState>(
  EcosystemNotifier.new,
);

/// Redesigned Pure Liquid Glass **`NC` Network & Opportunities** screen:
/// - Removes old raw Material `AppBar` & flat white `Card`s completely!
/// - Animated Liquid Glass switcher: **`Communities` | `Jobs`**
/// - Live FastAPI DB sync (`/api/v1/communities`, `/api/v1/jobs`) with safe offline fallback
class CommunityPlaceholderScreen extends ConsumerWidget {
  const CommunityPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ecosystemProvider);
    final notifier = ref.read(ecosystemProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final q = state.query.trim().toLowerCase();
    final activeTab = state.tab == 1 ? 1 : 0;

    final comms = state.communities
        .where((c) =>
            q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.subtitle.toLowerCase().contains(q))
        .toList();
    final jobs = state.jobs
        .where((j) =>
            q.isEmpty ||
            j.title.toLowerCase().contains(q) ||
            j.company.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Pure Liquid Glass Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Network & Opportunities',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  Text(
                    'Communities & startup roles across SprintX',
                    style: TextStyle(fontSize: 12, color: subColor),
                  ),
                  const SizedBox(height: 12),
                  // Liquid Glass Search Capsule
                  GlassContainer(
                    borderRadius: 999,
                    blurSigma: 20,
                    boxShadow: const [],
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    tintColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.65),
                    child: Material(
                      type: MaterialType.transparency,
                      child: TextField(
                        onChanged: notifier.setQuery,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: 'Search communities or jobs...',
                          prefixIcon: Icon(Icons.search_rounded, size: 19),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Animated Glass Pill Switcher: Communities | Jobs
                  GlassContainer(
                    borderRadius: 999,
                    blurSigma: 22,
                    boxShadow: const [],
                    padding: const EdgeInsets.all(4),
                    tintColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.65),
                    child: Row(
                      children: [
                        for (final entry in const [(0, 'Communities'), (1, 'Jobs')])
                          Expanded(
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => notifier.selectTab(entry.$1),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: activeTab == entry.$1 ? primary : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    entry.$2,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: activeTab == entry.$1 ? Colors.white : titleColor,
                                    ),
                                  ),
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

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                children: activeTab == 0
                    ? comms.map((c) {
                        return GlassContainer(
                          margin: const EdgeInsets.only(bottom: 10),
                          borderRadius: 22,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.all(14),
                          tintColor: isDark
                              ? const Color(0xFF0B0B16).withValues(alpha: 0.54)
                              : Colors.white.withValues(alpha: 0.72),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(Icons.groups_rounded, color: primary, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: titleColor,
                                      ),
                                    ),
                                    Text(
                                      c.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11.5, color: subColor),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 34,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(74, 34),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    backgroundColor: c.requested
                                        ? const Color(0xFF10B981)
                                        : primary,
                                    foregroundColor: Colors.white,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: c.requested
                                      ? null
                                      : () {
                                          notifier.requestJoin(c.id);
                                          showSprintXSnack(context, 'Join request sent to ${c.name}!');
                                        },
                                  child: Text(
                                    c.requested ? 'Joined ✓' : '+ Join',
                                    style: const TextStyle(
                                        fontSize: 11.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList()
                    : jobs.map((j) {
                        return GlassContainer(
                          margin: const EdgeInsets.only(bottom: 12),
                          borderRadius: 24,
                          blurSigma: 22,
                          boxShadow: const [],
                          padding: const EdgeInsets.all(15),
                          tintColor: isDark
                              ? const Color(0xFF0B0B16).withValues(alpha: 0.56)
                              : Colors.white.withValues(alpha: 0.72),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          j.title,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: titleColor,
                                          ),
                                        ),
                                        Text(
                                          '${j.company} · ${j.location}',
                                          style: TextStyle(fontSize: 12, color: subColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981).withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      j.jobType,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF059669),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                j.description,
                                style: TextStyle(fontSize: 12.2, height: 1.4, color: subColor),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      j.experience,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  SizedBox(
                                    height: 36,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(110, 36),
                                        backgroundColor: j.applied
                                            ? const Color(0xFF10B981)
                                            : primary,
                                        foregroundColor: Colors.white,
                                        shape: const StadiumBorder(),
                                      ),
                                      onPressed: j.applied
                                          ? null
                                          : () {
                                              notifier.applyJob(j.id);
                                              showSprintXSnack(
                                                context,
                                                'Application sent to ${j.company}!',
                                              );
                                            },
                                      child: Text(
                                        j.applied ? 'Applied ✓' : 'Quick Apply →',
                                        style: const TextStyle(
                                            fontSize: 12, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
