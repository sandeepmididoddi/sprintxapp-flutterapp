import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/auth_header.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';

enum MentorBookingType { hourly, fullDay }

enum MentorSlotStatus { open, booked }

enum MentorDayAvailability { available, fullyBooked, unavailable }

enum IntegrationStatus { connected, notConnected }

class MentorProfileItem {
  const MentorProfileItem({
    required this.id,
    required this.name,
    required this.tagline,
    required this.companyRole,
    required this.availabilityLabel,
    required this.city,
    required this.rating,
    required this.sessionsCount,
    required this.durationLabel,
    required this.hourlyRateInr,
    required this.dailyRateInr,
    required this.isVerified,
    required this.isTopFeatured,
    required this.isKnown,
    required this.distanceKm,
    required this.specialties,
    required this.tools,
    required this.coverColors,
    required this.avatarInitials,
    required this.experienceSummary,
    required this.sprintsCompleted,
    required this.collaborations,
  });

  final String id;
  final String name;
  final String tagline;
  final String companyRole;
  final String availabilityLabel;
  final String city;
  final double rating;
  final int sessionsCount;
  final String durationLabel;
  final int hourlyRateInr;
  final int dailyRateInr;
  final bool isVerified;
  final bool isTopFeatured;
  final bool isKnown;
  final double distanceKm;
  final List<String> specialties;
  final List<String> tools;
  final List<Color> coverColors;
  final String avatarInitials;
  final String experienceSummary;
  final List<String> sprintsCompleted;
  final List<String> collaborations;

  /// Top/Featured mentors (rating >= 4.8 or featured) carry 15% fee; others 10%.
  int get commissionPercent => (isTopFeatured || rating >= 4.8) ? 15 : 10;

  MentorProfileItem copyWith({
    int? hourlyRateInr,
    int? dailyRateInr,
    String? availabilityLabel,
    bool? isVerified,
    bool? isTopFeatured,
  }) {
    return MentorProfileItem(
      id: id,
      name: name,
      tagline: tagline,
      companyRole: companyRole,
      availabilityLabel: availabilityLabel ?? this.availabilityLabel,
      city: city,
      rating: rating,
      sessionsCount: sessionsCount,
      durationLabel: durationLabel,
      hourlyRateInr: hourlyRateInr ?? this.hourlyRateInr,
      dailyRateInr: dailyRateInr ?? this.dailyRateInr,
      isVerified: isVerified ?? this.isVerified,
      isTopFeatured: isTopFeatured ?? this.isTopFeatured,
      isKnown: isKnown,
      distanceKm: distanceKm,
      specialties: specialties,
      tools: tools,
      coverColors: coverColors,
      avatarInitials: avatarInitials,
      experienceSummary: experienceSummary,
      sprintsCompleted: sprintsCompleted,
      collaborations: collaborations,
    );
  }
}

class MentorSlotItem {
  const MentorSlotItem({
    required this.id,
    required this.timeLabel,
    required this.status,
  });

  final String id;
  final String timeLabel;
  final MentorSlotStatus status;
}

class MentorBookingRecord {
  const MentorBookingRecord({
    required this.id,
    required this.mentorId,
    required this.mentorName,
    required this.mentorRole,
    required this.topic,
    required this.date,
    required this.timeLabel,
    required this.bookingType,
    required this.amountInr,
    required this.commissionPercent,
    required this.remindOneHourBefore,
    required this.meetLink,
    required this.notionPageUrl,
    required this.accentColor,
    required this.statusLabel,
    this.refundStatusLabel,
  });

  final String id;
  final String mentorId;
  final String mentorName;
  final String mentorRole;
  final String topic;
  final DateTime date;
  final String timeLabel;
  final MentorBookingType bookingType;
  final int amountInr;
  final int commissionPercent;
  final bool remindOneHourBefore;
  final String meetLink;
  final String notionPageUrl;
  final Color accentColor;
  final String statusLabel;
  final String? refundStatusLabel;

  int get platformFeeInr => (amountInr * commissionPercent) ~/ 100;
  int get mentorPayoutInr => amountInr - platformFeeInr;
}

class ConnectedAppState {
  const ConnectedAppState({
    required this.id,
    required this.name,
    required this.status,
    required this.accountLabel,
    required this.lastSyncedLabel,
    required this.isPreviewMode,
  });

  final String id;
  final String name;
  final IntegrationStatus status;
  final String accountLabel;
  final String lastSyncedLabel;
  final bool isPreviewMode;

  ConnectedAppState copyWith({
    IntegrationStatus? status,
    String? accountLabel,
    String? lastSyncedLabel,
  }) {
    return ConnectedAppState(
      id: id,
      name: name,
      status: status ?? this.status,
      accountLabel: accountLabel ?? this.accountLabel,
      lastSyncedLabel: lastSyncedLabel ?? this.lastSyncedLabel,
      isPreviewMode: isPreviewMode,
    );
  }
}

const List<MentorProfileItem> kSeedMentors = [
  MentorProfileItem(
    id: 'm1',
    name: 'Arjun Mehta',
    tagline: 'Pitch decks that close Seed & Series A rounds',
    companyRole: 'Partner · Deccan Ventures',
    availabilityLabel: 'Available this week',
    city: 'Hyderabad',
    rating: 4.9,
    sessionsCount: 142,
    durationLabel: '60 min',
    hourlyRateInr: 1500,
    dailyRateInr: 4500,
    isVerified: true,
    isTopFeatured: true,
    isKnown: true,
    distanceKm: 4.2,
    specialties: ['Pitch Deck', 'Investor Talk', 'Ideation'],
    tools: ['google_meet', 'google_calendar', 'notion'],
    coverColors: [Color(0xFF1F3B3A), Color(0xFF4C6F62), Color(0xFF0F172A)],
    avatarInitials: 'AM',
    experienceSummary:
        '11+ yrs in venture capital & startup advisory. Helped 38 founders raise Seed to Series A rounds across EV, AI, and FinTech.',
    sprintsCompleted: [
      'SprintX 4i Cohort #12 · Pitch Readiness',
      'Deccan Seed Bootcamp · Term Sheet Sprint',
      'GreenCharge EV · Pre-Series A Strategy',
    ],
    collaborations: ['T-Hub Hyderabad', 'Deccan Ventures', 'IIIT-H CIE', 'NASSCOM 10K'],
  ),
  MentorProfileItem(
    id: 'm2',
    name: 'Ananya Rao',
    tagline: 'Zero-to-one product strategy & GTM coaching',
    companyRole: 'Ex-VP Product · FinStack',
    availabilityLabel: 'Open for slots',
    city: 'Hyderabad',
    rating: 4.7,
    sessionsCount: 86,
    durationLabel: '60 min',
    hourlyRateInr: 1000,
    dailyRateInr: 3000,
    isVerified: true,
    isTopFeatured: false,
    isKnown: true,
    distanceKm: 7.8,
    specialties: ['Ideation', 'GTM & Growth', 'Pitch Deck'],
    tools: ['google_meet', 'notion'],
    coverColors: [Color(0xFF3B1D5A), Color(0xFF7C3AED), Color(0xFF1E1B4B)],
    avatarInitials: 'AR',
    experienceSummary:
        '9 yrs scaling B2B SaaS & FinTech products from MVP to 100K+ active users. Specialist in validation & retention sprints.',
    sprintsCompleted: [
      'Product-Market Fit Sprint · 14 Founders',
      'FinStack GTM Launch Week',
      'SprintX Innovate Lab · Q4 Mentorship',
    ],
    collaborations: ['FinStack', 'WE Hub', 'T-Hub', 'SaaSBoomi'],
  ),
  MentorProfileItem(
    id: 'm3',
    name: 'Vikramaditya Nair',
    tagline: 'Scaling SaaS from ₹1 Cr to ₹20 Cr ARR',
    companyRole: 'Founder · CloudScale AI',
    availabilityLabel: '2 slots left today',
    city: 'Bengaluru',
    rating: 4.9,
    sessionsCount: 210,
    durationLabel: '60 min',
    hourlyRateInr: 2500,
    dailyRateInr: 8000,
    isVerified: true,
    isTopFeatured: true,
    isKnown: false,
    distanceKm: 18.5,
    specialties: ['Investor Talk', 'GTM & Growth'],
    tools: ['google_meet', 'google_calendar', 'notion'],
    coverColors: [Color(0xFF1E293B), Color(0xFF2563EB), Color(0xFF0F172A)],
    avatarInitials: 'VN',
    experienceSummary:
        '2× SaaS founder (1 exit). Deep expertise in enterprise sales, global GTM, and founder-led fundraising.',
    sprintsCompleted: [
      'CloudScale AI Growth Sprint',
      'Series A Narrative & Data Room',
      'AI DevTools Enterprise Playbook',
    ],
    collaborations: ['CloudScale AI', 'NSRCEL IIMB', 'Kalaari Capital', 'AWS Activate'],
  ),
  MentorProfileItem(
    id: 'm4',
    name: 'Meera Krishnan',
    tagline: 'Helping student founders build first MVPs fast',
    companyRole: 'Program Lead · T-Hub',
    availabilityLabel: 'Weekend sessions open',
    city: 'Hyderabad',
    rating: 4.6,
    sessionsCount: 64,
    durationLabel: '60 min',
    hourlyRateInr: 800,
    dailyRateInr: 2400,
    isVerified: true,
    isTopFeatured: false,
    isKnown: true,
    distanceKm: 3.1,
    specialties: ['Ideation', 'Pitch Deck'],
    tools: ['google_meet', 'google_calendar'],
    coverColors: [Color(0xFF4A1D43), Color(0xFFDB2777), Color(0xFF1F1229)],
    avatarInitials: 'MK',
    experienceSummary:
        '7 yrs mentoring campus startups & early builders on rapid prototyping, hackathon-to-startup transitions, and grants.',
    sprintsCompleted: [
      'Campus 4i Ideation Sprint',
      'T-Hub Lab32 Cohort #9',
      'First MVP in 14 Days',
    ],
    collaborations: ['T-Hub', 'BITS Hyderabad E-Cell', 'Startup India', 'SprintX 4i'],
  ),
];

/// Returns whether a mentor has open slots, is fully booked, or unavailable on [date].
MentorDayAvailability getMentorDayAvailability(DateTime date, MentorProfileItem mentor) {
  // Realistic staggered weekly off-days so some mentors are Available today (green)
  // while others show "Not available today" (gray).
  final offSeed = mentor.id.codeUnits.fold<int>(0, (a, b) => a + b);
  if ((date.day + offSeed) % 5 == 0) {
    return MentorDayAvailability.unavailable;
  }
  final slots = generateSlotsForDay(date, MentorBookingType.hourly, mentorId: mentor.id);
  final hasOpen = slots.any((s) => s.status == MentorSlotStatus.open);
  return hasOpen ? MentorDayAvailability.available : MentorDayAvailability.fullyBooked;
}

List<MentorSlotItem> generateSlotsForDay(
  DateTime date,
  MentorBookingType type, {
  String mentorId = 'm1',
}) {
  final offSeed = mentorId.codeUnits.fold<int>(0, (a, b) => a + b);
  if ((date.day + offSeed) % 5 == 0) {
    return const [];
  }
  if (type == MentorBookingType.fullDay) {
    return [
      MentorSlotItem(
        id: '${date.toIso8601String()}_full',
        timeLabel: '09:00 AM – 05:00 PM',
        status: MentorSlotStatus.open,
      ),
    ];
  }
  final times = [
    '09:30 AM',
    '10:30 AM',
    '11:30 AM',
    '02:00 PM',
    '03:30 PM',
    '05:00 PM',
  ];
  return List.generate(times.length, (idx) {
    final isBooked = (date.day + idx + mentorId.hashCode) % 3 == 0;
    return MentorSlotItem(
      id: '${date.year}-${date.month}-${date.day}_$idx',
      timeLabel: times[idx],
      status: isBooked ? MentorSlotStatus.booked : MentorSlotStatus.open,
    );
  });
}

class MentorsState {
  const MentorsState({
    required this.mentors,
    required this.bookmarkedIds,
    required this.bookings,
    required this.apps,
    this.pilotMaxBookingsPerDay = 3,
    this.lastAnnouncement,
  });

  final List<MentorProfileItem> mentors;
  final Set<String> bookmarkedIds;
  final List<MentorBookingRecord> bookings;
  final List<ConnectedAppState> apps;
  final int pilotMaxBookingsPerDay;
  final String? lastAnnouncement;

  MentorsState copyWith({
    List<MentorProfileItem>? mentors,
    Set<String>? bookmarkedIds,
    List<MentorBookingRecord>? bookings,
    List<ConnectedAppState>? apps,
    int? pilotMaxBookingsPerDay,
    String? lastAnnouncement,
  }) {
    return MentorsState(
      mentors: mentors ?? this.mentors,
      bookmarkedIds: bookmarkedIds ?? this.bookmarkedIds,
      bookings: bookings ?? this.bookings,
      apps: apps ?? this.apps,
      pilotMaxBookingsPerDay: pilotMaxBookingsPerDay ?? this.pilotMaxBookingsPerDay,
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
    );
  }
}

class MentorsNotifier extends Notifier<MentorsState> {
  StreamSubscription<LiveSyncEvent>? _liveSub;

  @override
  MentorsState build() {
    final live = ref.watch(liveSyncProvider);
    _liveSub?.cancel();
    _liveSub = live.events.listen(_handleLiveEvent);
    ref.onDispose(() => _liveSub?.cancel());

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(_hydrateBookings);
    }

    return MentorsState(
        mentors: kSeedMentors,
        bookmarkedIds: {'m1'},
        bookings: [
          MentorBookingRecord(
            id: 'b-demo-1',
            mentorId: 'm1',
            mentorName: 'Arjun Mehta',
            mentorRole: 'Partner · Deccan Ventures',
            topic: 'Pitch Deck Review',
            date: DateTime.now().add(const Duration(days: 2)),
            timeLabel: '10:30 AM',
            bookingType: MentorBookingType.hourly,
            amountInr: 1500,
            commissionPercent: 15,
            remindOneHourBefore: true,
            meetLink: 'https://meet.google.com/preview-pitch01',
            notionPageUrl: 'https://www.notion.so/preview-session-pitch01',
            accentColor: const Color(0xFF10B981),
            statusLabel: 'CONFIRMED',
          ),
          MentorBookingRecord(
            id: 'b-demo-2',
            mentorId: 'm2',
            mentorName: 'Ananya Rao',
            mentorRole: 'Ex-VP Product · FinStack',
            topic: 'Ideation Strategy',
            date: DateTime.now().add(const Duration(days: 5)),
            timeLabel: '03:30 PM',
            bookingType: MentorBookingType.hourly,
            amountInr: 1000,
            commissionPercent: 10,
            remindOneHourBefore: true,
            meetLink: 'https://meet.google.com/preview-idea02',
            notionPageUrl: 'https://www.notion.so/preview-session-idea02',
            accentColor: const Color(0xFF7C3AED),
            statusLabel: 'CONFIRMED',
          ),
        ],
        apps: const [
          ConnectedAppState(
            id: 'google_calendar',
            name: 'Google Calendar',
            status: IntegrationStatus.connected,
            accountLabel: 'Preview Google Account',
            lastSyncedLabel: 'Last synced 5 mins ago',
            isPreviewMode: true,
          ),
          ConnectedAppState(
            id: 'google_meet',
            name: 'Google Meet',
            status: IntegrationStatus.notConnected,
            accountLabel: 'Not connected',
            lastSyncedLabel: 'Auto-create Meet links',
            isPreviewMode: true,
          ),
          ConnectedAppState(
            id: 'notion',
            name: 'Notion',
            status: IntegrationStatus.connected,
            accountLabel: 'SprintX Preview Workspace',
            lastSyncedLabel: 'Session notes auto-sync',
            isPreviewMode: true,
          ),
        ],
      );
  }

  MentorBookingRecord? _bookingFromJson(Map<String, dynamic> j) {
    final ref = j['booking_ref']?.toString();
    final mentorId = j['mentor_id']?.toString();
    if (ref == null || ref.isEmpty || mentorId == null || mentorId.isEmpty) {
      return null;
    }
    final isFullDay = j['booking_type']?.toString() == 'FULL_DAY';
    final status = j['status']?.toString() ?? 'CONFIRMED';
    final amount = (j['amount_inr'] as num?)?.toInt() ?? 0;
    return MentorBookingRecord(
      id: ref,
      mentorId: mentorId,
      mentorName: j['mentor_name']?.toString() ?? 'SprintX Mentor',
      mentorRole: j['mentor_role']?.toString() ?? 'Verified Mentor',
      topic: j['topic']?.toString() ?? 'Strategy Session',
      date: DateTime.tryParse(j['slot_date']?.toString() ?? '') ?? DateTime.now(),
      timeLabel: j['time_label']?.toString() ?? '10:30 AM',
      bookingType: isFullDay ? MentorBookingType.fullDay : MentorBookingType.hourly,
      amountInr: amount,
      commissionPercent: (j['fee_pct'] as num?)?.toInt() ?? 10,
      remindOneHourBefore: true,
      meetLink: j['meet_link']?.toString() ?? '',
      notionPageUrl: j['notion_url']?.toString() ?? '',
      accentColor: isFullDay ? const Color(0xFF10B981) : const Color(0xFF7C3AED),
      statusLabel: status,
      refundStatusLabel:
          status == 'REFUNDED' ? 'Refund initiated (synced)' : null,
    );
  }

  Future<void> _hydrateBookings() async {
    try {
      final resp = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/mentors/bookings/sync');
      final list = resp.data?['bookings'];
      if (list is! List) return;
      final remote = list
          .whereType<Map<String, dynamic>>()
          .map(_bookingFromJson)
          .whereType<MentorBookingRecord>()
          .toList();
      if (remote.isEmpty) return;
      final merged = <String, MentorBookingRecord>{};
      for (final b in remote) {
        merged[b.id] = b;
      }
      for (final b in state.bookings) {
        merged.putIfAbsent(b.id, () => b);
      }
      state = state.copyWith(bookings: merged.values.toList());
    } catch (_) {
      // Safe offline fallback: keep local seed demos untouched.
    }
  }

  void _handleLiveEvent(LiveSyncEvent event) {
    if (event.type == 'mentor.updated') {
      final id = event.payload['id']?.toString() ?? event.payload['mentor_id']?.toString();
      if (id == null) return;
      final hr = (event.payload['hourly_inr'] ?? event.payload['hourly']) as num?;
      final dy = (event.payload['daily_inr'] ?? event.payload['daily']) as num?;
      final top = event.payload['top'] as bool? ?? event.payload['is_featured_famous'] as bool?;
      final verified = event.payload['verified'] as bool? ?? event.payload['is_verified'] as bool?;
      final updated = state.mentors.map((m) {
        if (m.id != id) return m;
        return m.copyWith(
          hourlyRateInr: hr?.toInt() ?? m.hourlyRateInr,
          dailyRateInr: dy?.toInt() ?? m.dailyRateInr,
          isTopFeatured: top ?? m.isTopFeatured,
          isVerified: verified ?? m.isVerified,
        );
      }).toList();
      state = state.copyWith(mentors: updated);
    } else if (event.type == 'settings.updated') {
      final cap = event.payload['pilot_max_bookings_per_user_day'] as num?;
      if (cap != null) {
        state = state.copyWith(pilotMaxBookingsPerDay: cap.toInt());
      }
    } else if (event.type == 'booking.refunded') {
      final id = event.payload['booking_id']?.toString();
      if (id != null) {
        cancelBooking(id, syncBackend: false);
      }
    } else if (event.type == 'mentor.booking.updated') {
      final parsed = _bookingFromJson(event.payload);
      if (parsed == null) return;
      final exists = state.bookings.any((b) => b.id == parsed.id);
      final next = exists
          ? state.bookings.map((b) => b.id == parsed.id ? parsed : b).toList()
          : [parsed, ...state.bookings];
      state = state.copyWith(bookings: next);
    } else if (event.type == 'mentor.live') {
      final id = event.payload['id']?.toString();
      final name = event.payload['name']?.toString();
      if (id == null || name == null || name.isEmpty) return;
      final parts = name.trim().split(RegExp(r'\s+'));
      final initials = parts.length >= 2
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
      final specs = (event.payload['specialties'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Mentorship'];
      final tools = (event.payload['tools_badges'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['google_meet', 'google_calendar'];
      final newItem = MentorProfileItem(
        id: id,
        name: name,
        tagline: event.payload['tagline']?.toString() ?? 'Verified SprintX Mentor',
        companyRole: event.payload['role']?.toString() ?? 'Verified Mentor',
        availabilityLabel:
            event.payload['availability_label']?.toString() ?? 'Available this week',
        city: event.payload['city']?.toString() ?? 'Hyderabad',
        rating: 5.0,
        sessionsCount: 0,
        durationLabel: '60 min',
        hourlyRateInr: (event.payload['hourly'] as num?)?.toInt() ?? 1000,
        dailyRateInr: (event.payload['daily'] as num?)?.toInt() ?? 3000,
        isVerified: true,
        isTopFeatured: event.payload['top'] as bool? ?? false,
        isKnown: true,
        distanceKm: 2.0,
        specialties: specs,
        tools: tools,
        coverColors: const [Color(0xFF4C1D95), Color(0xFF0EA5E9)],
        avatarInitials: initials,
        experienceSummary:
            event.payload['bio']?.toString() ?? 'Newly verified SprintX mentor.',
        sprintsCompleted: const ['KYC Verified · Govt ID & Education'],
        collaborations: const ['SprintX Mentors'],
      );
      final exists = state.mentors.any((m) => m.id == id);
      final next = exists
          ? state.mentors.map((m) => m.id == id ? newItem : m).toList()
          : [newItem, ...state.mentors];
      state = state.copyWith(mentors: next);
    } else if (event.type == 'announcement') {
      final msg = event.payload['message']?.toString();
      if (msg != null && msg.isNotEmpty) {
        state = state.copyWith(lastAnnouncement: msg);
      }
    }
  }

  void toggleBookmark(String mentorId) {
    final next = Set<String>.from(state.bookmarkedIds);
    if (!next.add(mentorId)) next.remove(mentorId);
    state = state.copyWith(bookmarkedIds: next);
  }

  /// Admin panel pricing update: mentors can freely set hourly/daily INR rates.
  void updateMentorPricing({
    required String mentorId,
    required int hourlyRateInr,
    required int dailyRateInr,
  }) {
    final updated = state.mentors.map((m) {
      if (m.id != mentorId) return m;
      return m.copyWith(hourlyRateInr: hourlyRateInr, dailyRateInr: dailyRateInr);
    }).toList();
    state = state.copyWith(mentors: updated);
  }

  /// Enforce pilot daily soft cap of 3 bookings/day per user.
  bool get canBookToday {
    final today = DateTime.now();
    final activeToday = state.bookings.where((b) {
      return b.statusLabel == 'CONFIRMED' &&
          b.date.year == today.year &&
          b.date.month == today.month &&
          b.date.day == today.day;
    }).length;
    return activeToday < state.pilotMaxBookingsPerDay;
  }

  MentorBookingRecord addBooking({
    required MentorProfileItem mentor,
    required DateTime date,
    required String timeLabel,
    required MentorBookingType bookingType,
    required String topic,
    required bool remindOneHourBefore,
  }) {
    final amountInr = bookingType == MentorBookingType.fullDay
        ? mentor.dailyRateInr
        : mentor.hourlyRateInr;
    final short = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    final record = MentorBookingRecord(
      id: 'BK-$short',
      mentorId: mentor.id,
      mentorName: mentor.name,
      mentorRole: mentor.companyRole,
      topic: topic,
      date: date,
      timeLabel: timeLabel,
      bookingType: bookingType,
      amountInr: amountInr,
      commissionPercent: mentor.commissionPercent,
      remindOneHourBefore: remindOneHourBefore,
      meetLink: 'https://meet.google.com/preview-$short',
      notionPageUrl: 'https://www.notion.so/preview-session-$short',
      accentColor: bookingType == MentorBookingType.fullDay
          ? const Color(0xFF10B981)
          : const Color(0xFF7C3AED),
      statusLabel: 'CONFIRMED',
    );
    state = state.copyWith(bookings: [record, ...state.bookings]);

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      unawaited(
        ref.read(dioProvider).post<dynamic>(
          '/mentors/bookings/sync',
          data: {
            'booking_ref': record.id,
            'mentor_id': mentor.id,
            'mentor_name': mentor.name,
            'mentor_role': mentor.companyRole,
            'topic': topic,
            'slot_date':
                '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
            'time_label': timeLabel,
            'booking_type':
                bookingType == MentorBookingType.fullDay ? 'FULL_DAY' : 'HOURLY',
            'base_inr': amountInr,
            'amount_inr': amountInr,
            'fee_pct': mentor.commissionPercent,
            'payment_method': 'UPI (One-Time)',
            'meet_link': record.meetLink,
            'notion_url': record.notionPageUrl,
          },
        ).then((_) {}, onError: (_) {}),
      );
    }
    return record;
  }

  /// 24-hour cancellation & full refund policy.
  void cancelBooking(String bookingId, {bool syncBackend = true}) {
    final now = DateTime.now();
    final updated = state.bookings.map((b) {
      if (b.id != bookingId) return b;
      final hoursLeft = b.date.difference(now).inHours;
      final eligibleForRefund = hoursLeft >= 24;
      return MentorBookingRecord(
        id: b.id,
        mentorId: b.mentorId,
        mentorName: b.mentorName,
        mentorRole: b.mentorRole,
        topic: b.topic,
        date: b.date,
        timeLabel: b.timeLabel,
        bookingType: b.bookingType,
        amountInr: b.amountInr,
        commissionPercent: b.commissionPercent,
        remindOneHourBefore: b.remindOneHourBefore,
        meetLink: b.meetLink,
        notionPageUrl: b.notionPageUrl,
        accentColor: b.accentColor,
        statusLabel: eligibleForRefund ? 'REFUNDED' : 'CANCELLED',
        refundStatusLabel: eligibleForRefund
            ? 'Full refund ₹${b.amountInr} initiated (>24h)'
            : 'No refund (<24h policy)',
      );
    }).toList();
    state = state.copyWith(bookings: updated);

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (syncBackend && !isTest) {
      unawaited(
        ref
            .read(dioProvider)
            .post<dynamic>('/mentors/bookings/sync/$bookingId/cancel')
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  void toggleAppConnection(String appId) {
    bool isNowConnected = false;
    final updated = state.apps.map((app) {
      if (app.id != appId) return app;
      isNowConnected = app.status != IntegrationStatus.connected;
      return app.copyWith(
        status: isNowConnected
            ? IntegrationStatus.connected
            : IntegrationStatus.notConnected,
        lastSyncedLabel: isNowConnected ? 'Last synced just now' : 'Not connected',
      );
    }).toList();
    state = state.copyWith(apps: updated);

    unawaited(() async {
      try {
        final auth = await getFirebaseAuthOptions();
        if (auth == null) return;
        final dio = ref.read(dioProvider);
        if (isNowConnected) {
          await dio.post<dynamic>(
            '/integrations/$appId/connect',
            data: {'account_label': 'Connected via SprintX App'},
            options: auth,
          );
        } else {
          await dio.delete<dynamic>('/integrations/$appId', options: auth);
        }
      } catch (_) {
        // Safe offline/preview fallback.
      }
    }());
  }
}

final mentorsProvider = NotifierProvider<MentorsNotifier, MentorsState>(
  MentorsNotifier.new,
);
