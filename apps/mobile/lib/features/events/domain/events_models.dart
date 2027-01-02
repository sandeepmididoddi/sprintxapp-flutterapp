import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';
import '../../auth/application/auth_providers.dart';
import '../../comm/application/comm_providers.dart';

/// Base URL encoded inside generated QR codes for universal camera scanning.
/// Override in production builds via `--dart-define=PUBLIC_VERIFY_BASE_URL=https://api.sprintxapp.com`.
const String kPublicVerifyBaseUrl = String.fromEnvironment(
  'PUBLIC_VERIFY_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

class EventItem {
  const EventItem({
    required this.id,
    required this.dayLabel,
    required this.monthLabel,
    required this.title,
    required this.dateLine,
    required this.venue,
    required this.city,
    required this.organizer,
    required this.organizerRole,
    required this.priceInr,
    required this.about,
    required this.bannerAsset,
    required this.totalSeats,
    required this.availableSeats,
    required this.attendeeCount,
    required this.startsAt,
    this.endsAt,
    this.tags = const ['Startup', 'Networking'],
    this.accentColor = const Color(0xFF7C3AED),
    this.customCoverUrl,
    this.bookingKind = 'EVENT',
    this.latitude = 17.4348,
    this.longitude = 78.3845,
    this.status = 'PUBLISHED', // PUBLISHED | PAUSED | CLOSED | CANCELLED
    this.cancellationReason,
  });

  final String id;
  final String dayLabel;
  final String monthLabel;
  final String title;
  final String dateLine;
  final String venue;
  final String city;
  final String organizer;
  final String organizerRole;
  final int priceInr;
  final String about;
  final String bannerAsset;
  final int totalSeats;
  final int availableSeats;
  final int attendeeCount;
  final DateTime startsAt;
  final DateTime? endsAt;
  final List<String> tags;
  final Color accentColor;
  final String? customCoverUrl;
  final String bookingKind; // EVENT | COHORT
  final double latitude;
  final double longitude;
  final String status;
  final String? cancellationReason;

  bool get isFree => priceInr == 0;
  bool get isCancelled => status == 'CANCELLED';
  bool get isClosed => status == 'CLOSED';
  bool get isSoldOut => availableSeats <= 0;
  bool get canBook => status == 'PUBLISHED' && availableSeats > 0;
  String get formattedPrice => isFree ? 'Free' : '₹$priceInr';

  EventItem copyWith({
    int? availableSeats,
    int? attendeeCount,
    String? status,
    String? cancellationReason,
  }) {
    return EventItem(
      id: id,
      dayLabel: dayLabel,
      monthLabel: monthLabel,
      title: title,
      dateLine: dateLine,
      venue: venue,
      city: city,
      organizer: organizer,
      organizerRole: organizerRole,
      priceInr: priceInr,
      about: about,
      bannerAsset: bannerAsset,
      totalSeats: totalSeats,
      availableSeats: availableSeats ?? this.availableSeats,
      attendeeCount: attendeeCount ?? this.attendeeCount,
      startsAt: startsAt,
      endsAt: endsAt,
      tags: tags,
      accentColor: accentColor,
      customCoverUrl: customCoverUrl,
      bookingKind: bookingKind,
      latitude: latitude,
      longitude: longitude,
      status: status ?? this.status,
      cancellationReason: cancellationReason ?? this.cancellationReason,
    );
  }
}

class EventSeatHold {
  const EventSeatHold({
    required this.holdId,
    required this.eventId,
    required this.qty,
    required this.expiresAt,
  });

  final String holdId;
  final String eventId;
  final int qty;
  final DateTime expiresAt;
}

class EventTicketRecord {
  const EventTicketRecord({
    required this.ticketCode,
    required this.eventId,
    required this.eventTitle,
    required this.dateLine,
    required this.venue,
    required this.organizer,
    required this.qty,
    required this.totalPaidInr,
    required this.discountInr,
    required this.gstInr,
    required this.paymentMethod,
    required this.bannerAsset,
    required this.status,
    required this.bookedAt,
    this.orderId,
    this.bookingKind = 'EVENT',
    this.invoiceNumber = '',
    this.attendeeName = 'SprintX Guest',
    this.attendeeEmail = '',
    this.city = 'Hyderabad',
    this.latitude = 17.4348,
    this.longitude = 78.3845,
    this.baseInr = 0,
    this.invoiceEmailedAt,
    this.qrVerifyUrl = '',
    this.eventStartsAt,
    this.cancelledAt,
    this.refundPct = 0,
    this.refundAmountInr = 0,
    this.cancellationReason,
    this.cancelledBy,
  });

  /// Opaque pass code (`SPX-TKT-...`) — ZERO PII stored inside QR payload!
  final String ticketCode;
  final String eventId;
  final String eventTitle;
  final String dateLine;
  final String venue;
  final String organizer;
  final int qty;
  final int totalPaidInr;
  final int discountInr;
  final int gstInr;
  final String paymentMethod;
  final String bannerAsset;
  /// VALID | CHECKED_IN | CANCELLED | REFUND_50 | REFUND_100 | REFUNDED
  final String status;
  final DateTime bookedAt;
  final String? orderId;
  final String bookingKind; // EVENT | COHORT
  final String invoiceNumber;
  final String attendeeName;
  final String attendeeEmail;
  final String city;
  final double latitude;
  final double longitude;
  final int baseInr;
  final DateTime? invoiceEmailedAt;
  final String qrVerifyUrl;
  final DateTime? eventStartsAt;
  final DateTime? cancelledAt;
  final int refundPct;
  final int refundAmountInr;
  final String? cancellationReason;
  final String? cancelledBy;

  /// Universal verification URL encoded in the scannable QR code so ANY phone camera
  /// or QR scanner opens live ticket details (and Admin can mark attended with passcode).
  String get qrPayload {
    if (qrVerifyUrl.trim().isNotEmpty) return qrVerifyUrl.trim();
    final cleanBase = kPublicVerifyBaseUrl.endsWith('/')
        ? kPublicVerifyBaseUrl.substring(0, kPublicVerifyBaseUrl.length - 1)
        : kPublicVerifyBaseUrl;
    return '$cleanBase/api/v1/tickets/verify/$ticketCode';
  }

  bool get isCancelledOrRefunded =>
      status == 'CANCELLED' ||
      status == 'REFUND_50' ||
      status == 'REFUND_100' ||
      status == 'REFUNDED';

  EventTicketRecord copyWith({
    String? status,
    String? attendeeEmail,
    DateTime? invoiceEmailedAt,
    DateTime? cancelledAt,
    int? refundPct,
    int? refundAmountInr,
    String? cancellationReason,
    String? cancelledBy,
    String? qrVerifyUrl,
  }) {
    return EventTicketRecord(
      ticketCode: ticketCode,
      eventId: eventId,
      eventTitle: eventTitle,
      dateLine: dateLine,
      venue: venue,
      organizer: organizer,
      qty: qty,
      totalPaidInr: totalPaidInr,
      discountInr: discountInr,
      gstInr: gstInr,
      paymentMethod: paymentMethod,
      bannerAsset: bannerAsset,
      status: status ?? this.status,
      bookedAt: bookedAt,
      orderId: orderId,
      bookingKind: bookingKind,
      invoiceNumber: invoiceNumber,
      attendeeName: attendeeName,
      attendeeEmail: attendeeEmail ?? this.attendeeEmail,
      city: city,
      latitude: latitude,
      longitude: longitude,
      baseInr: baseInr,
      invoiceEmailedAt: invoiceEmailedAt ?? this.invoiceEmailedAt,
      qrVerifyUrl: qrVerifyUrl ?? this.qrVerifyUrl,
      eventStartsAt: eventStartsAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      refundPct: refundPct ?? this.refundPct,
      refundAmountInr: refundAmountInr ?? this.refundAmountInr,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      cancelledBy: cancelledBy ?? this.cancelledBy,
    );
  }
}

/// Deterministic BookMyShow-style cancellation preview matching backend logic exactly:
/// - Free pass (`totalPaidInr == 0`): `CANCELLED`, ₹0
/// - Paid & `>24h` before start: `REFUND_50`, 50% of `baseInr` (excl. GST), rounded half-up
/// - Paid & `≤24h` (last minute / started): `CANCELLED`, ₹0 No Refund
class UserCancelPreview {
  const UserCancelPreview({
    required this.nextStatus,
    required this.refundPct,
    required this.refundAmountInr,
    required this.hoursRemaining,
    required this.isFree,
    required this.headline,
    required this.detail,
  });

  final String nextStatus;
  final int refundPct;
  final int refundAmountInr;
  final double hoursRemaining;
  final bool isFree;
  final String headline;
  final String detail;
}

UserCancelPreview computeUserCancelPreview(
  EventTicketRecord ticket,
  EventItem? event, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final startsAt = ticket.eventStartsAt ?? event?.startsAt;
  final hoursLeft =
      startsAt != null ? startsAt.difference(current).inMinutes / 60.0 : -1.0;

  if (ticket.totalPaidInr <= 0) {
    return UserCancelPreview(
      nextStatus: 'CANCELLED',
      refundPct: 0,
      refundAmountInr: 0,
      hoursRemaining: hoursLeft,
      isFree: true,
      headline: 'Free Pass Cancellation',
      detail: 'Releases ${ticket.qty} seat(s) immediately for other founders.',
    );
  }

  final effectiveBase = ticket.baseInr > 0
      ? ticket.baseInr
      : math.max(0, ticket.totalPaidInr - ticket.gstInr);

  if (hoursLeft > 24.0) {
    final refundInr = (effectiveBase * 0.5 + 0.5).floor();
    return UserCancelPreview(
      nextStatus: 'REFUND_50',
      refundPct: 50,
      refundAmountInr: refundInr,
      hoursRemaining: hoursLeft,
      isFree: false,
      headline: '50% Base Refund Eligible (>24h)',
      detail:
          'Cancelling ${hoursLeft.floor()}h before start initiates ₹$refundInr (50% of ₹$effectiveBase base price, excl. GST) and releases ${ticket.qty} seat(s) immediately.',
    );
  }

  return UserCancelPreview(
    nextStatus: 'CANCELLED',
    refundPct: 0,
    refundAmountInr: 0,
    hoursRemaining: hoursLeft,
    isFree: false,
    headline: 'No Refund · Last-Minute Cancel (≤24h)',
    detail:
        'This event starts within 24 hours (or has passed). Cancelling releases ${ticket.qty} seat(s) immediately with ₹0 refund.',
  );
}

class EventPromoOffer {
  const EventPromoOffer({
    required this.code,
    required this.label,
    required this.isPercent,
    required this.value,
  });

  final String code;
  final String label;
  final bool isPercent;
  final int value;

  int computeDiscount(int baseInr) {
    if (baseInr <= 0) return 0;
    final raw = isPercent ? ((baseInr * value) / 100).round() : value;
    return math.min(baseInr, raw);
  }
}

const List<EventPromoOffer> kEventPromos = [
  EventPromoOffer(code: 'DEMO15', label: '15% OFF Demo Day', isPercent: true, value: 15),
  EventPromoOffer(code: 'FEST200', label: '₹200 OFF Festive Pass', isPercent: false, value: 200),
];

DateTime _istDate(int y, int m, int d, int hh, [int mm = 0]) {
  return DateTime.utc(y, m, d, hh, mm).subtract(const Duration(hours: 5, minutes: 30));
}

final List<EventItem> kSeedEvents = [
  EventItem(
    id: 'ev-1',
    dayLabel: '16',
    monthLabel: 'JAN',
    title: 'AI & Robotics Innovation @T-Hub Hyd',
    dateLine: '16 January, 2027 · 4:00 PM – 9:00 PM',
    startsAt: _istDate(2027, 1, 16, 16),
    endsAt: _istDate(2027, 1, 16, 21),
    venue: 'T-Hub Amphi Theater, Hyderabad',
    city: 'Hyderabad',
    organizer: 'T-Hub',
    organizerRole: 'Verified Innovation Hub',
    priceInr: 499,
    about:
        'Join founders, robotics builders, and deep-tech investors for live autonomous demos, hardware showcases, and founder pitch clinics at T-Hub Phase 2.',
    bannerAsset: 'assets/images/event_ai_robotics.jpg',
    totalSeats: 120,
    availableSeats: 38,
    attendeeCount: 82,
    tags: ['AI / Robotics', 'Live Demo', 'Networking'],
    accentColor: const Color(0xFF7C3AED),
    bookingKind: 'EVENT',
    latitude: 17.4348,
    longitude: 78.3845,
  ),
  EventItem(
    id: 'ev-2',
    dayLabel: '30',
    monthLabel: 'JAN',
    title: 'Healthcare & DeepTech Founders Meet',
    dateLine: '30 January, 2027 · 10:00 AM – 2:00 PM',
    startsAt: _istDate(2027, 1, 30, 10),
    endsAt: _istDate(2027, 1, 30, 14),
    venue: 'Bengaluru Innovation Center',
    city: 'Bengaluru',
    organizer: 'SprintX Community',
    organizerRole: 'Verified Ecosystem Host',
    priceInr: 0,
    about:
        'Hands-on mentor clinics, biotech & medtech founder roundtables, and early-stage pitch reviews designed for first-time builders.',
    bannerAsset: 'assets/images/event_healthcare.jpg',
    totalSeats: 80,
    availableSeats: 24,
    attendeeCount: 56,
    tags: ['Healthcare', 'DeepTech', 'Free Pass'],
    accentColor: const Color(0xFF059669),
    bookingKind: 'COHORT',
    latitude: 12.9716,
    longitude: 77.5946,
  ),
  EventItem(
    id: 'ev-3',
    dayLabel: '13',
    monthLabel: 'FEB',
    title: 'SprintX Founder Demo Day 2027',
    dateLine: '13 February, 2027 · 2:00 PM – 8:00 PM',
    startsAt: _istDate(2027, 2, 13, 14),
    endsAt: _istDate(2027, 2, 13, 20),
    venue: 'HICC Novotel Atrium, Hyderabad',
    city: 'Hyderabad',
    organizer: 'SprintX Global',
    organizerRole: 'Flagship Summit',
    priceInr: 999,
    about:
        'Watch 18 shortlisted startups pitch live to angels, micro-VCs & corporate innovators. Includes founder lounge & 1-on-1 investor speed tables.',
    bannerAsset: 'assets/images/event_demo_day.jpg',
    totalSeats: 200,
    availableSeats: 64,
    attendeeCount: 136,
    tags: ['Demo Day', 'Fundraising', 'Pitch'],
    accentColor: const Color(0xFFDB2777),
    bookingKind: 'EVENT',
    latitude: 17.4718,
    longitude: 78.3724,
  ),
  EventItem(
    id: 'ev-4',
    dayLabel: '27',
    monthLabel: 'FEB',
    title: 'EV & CleanTech Mobility Summit',
    dateLine: '27 February, 2027 · 9:30 AM – 5:00 PM',
    startsAt: _istDate(2027, 2, 27, 9, 30),
    endsAt: _istDate(2027, 2, 27, 17),
    venue: 'IITM Research Park, Chennai',
    city: 'Chennai',
    organizer: 'Horizon Climate',
    organizerRole: 'Verified Partner',
    priceInr: 349,
    about:
        'Battery innovation, charging infra, fleet electrification & green hydrogen founders share real manufacturing & scale playbooks.',
    bannerAsset: 'assets/images/event_ev_cleantech.jpg',
    totalSeats: 150,
    availableSeats: 49,
    attendeeCount: 101,
    tags: ['EV Mobility', 'CleanTech', 'Summit'],
    accentColor: const Color(0xFF0284C7),
    bookingKind: 'COHORT',
    latitude: 12.9915,
    longitude: 80.2417,
  ),
  EventItem(
    id: 'ev-5',
    dayLabel: '14',
    monthLabel: 'MAR',
    title: 'FinTech & SaaS Growth Summit 2027',
    dateLine: '14 March, 2027 · 10:00 AM – 5:30 PM',
    startsAt: _istDate(2027, 3, 14, 10),
    endsAt: _istDate(2027, 3, 14, 17, 30),
    venue: 'T-Hub Phase 2 Courtyard, Hyderabad',
    city: 'Hyderabad',
    organizer: 'SprintX FinTech Guild',
    organizerRole: 'Verified Ecosystem Host',
    priceInr: 699,
    about:
        'Deep dives into B2B SaaS distribution, UPI-scale payments infrastructure, compliance playbooks, and Series A metrics with product leaders.',
    bannerAsset: 'assets/images/event_fintech_saas.jpg',
    totalSeats: 160,
    availableSeats: 58,
    attendeeCount: 102,
    tags: ['FinTech', 'SaaS', 'Growth'],
    accentColor: const Color(0xFF2563EB),
    bookingKind: 'EVENT',
    latitude: 17.4342,
    longitude: 78.3849,
  ),
  EventItem(
    id: 'ev-6',
    dayLabel: '28',
    monthLabel: 'MAR',
    title: 'Founder Espresso & Pitch Mixer',
    dateLine: '28 March, 2027 · 5:00 PM – 8:30 PM',
    startsAt: _istDate(2027, 3, 28, 17),
    endsAt: _istDate(2027, 3, 28, 20, 30),
    venue: 'Indiranagar Social Loft, Bengaluru',
    city: 'Bengaluru',
    organizer: 'Bay & BLR Founders',
    organizerRole: 'Community Host',
    priceInr: 0,
    about:
        'Casual evening mixer connecting early-stage founders, angels, and designers over specialty coffee, 60-second lightning pitches, and open Q&A.',
    bannerAsset: 'assets/images/event_founder_mixer.jpg',
    totalSeats: 70,
    availableSeats: 19,
    attendeeCount: 51,
    tags: ['Networking', 'Founders', 'Free Pass'],
    accentColor: const Color(0xFFD97706),
    bookingKind: 'EVENT',
    latitude: 12.9719,
    longitude: 77.6412,
  ),
  EventItem(
    id: 'ev-7',
    dayLabel: '10',
    monthLabel: 'APR',
    title: 'Weekend AI Buildathon & Demo Sprint',
    dateLine: '10 April, 2027 · 9:00 AM – 7:00 PM',
    startsAt: _istDate(2027, 4, 10, 9),
    endsAt: _istDate(2027, 4, 10, 19),
    venue: 'IIIT Hyderabad Innovation Lab',
    city: 'Hyderabad',
    organizer: 'SprintX Builders',
    organizerRole: 'Verified Technical Host',
    priceInr: 0,
    about:
        'Ship a working AI agent or hardware prototype in one high-energy sprint with mentor office hours, GPU credits, and live jury demos.',
    bannerAsset: 'assets/images/event_buildathon.jpg',
    totalSeats: 100,
    availableSeats: 27,
    attendeeCount: 73,
    tags: ['Hackathon', 'AI Builders', 'Free Pass'],
    accentColor: const Color(0xFF9333EA),
    bookingKind: 'COHORT',
    latitude: 17.4455,
    longitude: 78.3498,
  ),
  EventItem(
    id: 'ev-8',
    dayLabel: '24',
    monthLabel: 'APR',
    title: 'D2C & Brand Founders Conclave',
    dateLine: '24 April, 2027 · 11:00 AM – 6:00 PM',
    startsAt: _istDate(2027, 4, 24, 11),
    endsAt: _istDate(2027, 4, 24, 18),
    venue: 'WeWork Galaxy Atrium, Bengaluru',
    city: 'Bengaluru',
    organizer: 'Crafted India',
    organizerRole: 'Verified Partner',
    priceInr: 549,
    about:
        'Consumer brand showcase featuring product pop-ups, retention teardowns, omnichannel retail scaling, and live angel buyer walk-throughs.',
    bannerAsset: 'assets/images/event_d2c_conclave.jpg',
    totalSeats: 140,
    availableSeats: 46,
    attendeeCount: 94,
    tags: ['D2C', 'Branding', 'Consumer'],
    accentColor: const Color(0xFFE11D48),
    bookingKind: 'EVENT',
    latitude: 12.9718,
    longitude: 77.6015,
  ),
  EventItem(
    id: 'ev-9',
    dayLabel: '8',
    monthLabel: 'MAY',
    title: 'Women in Tech & Leadership Circle',
    dateLine: '8 May, 2027 · 10:30 AM – 3:30 PM',
    startsAt: _istDate(2027, 5, 8, 10, 30),
    endsAt: _istDate(2027, 5, 8, 15, 30),
    venue: 'Madras Innovation Studio, Chennai',
    city: 'Chennai',
    organizer: 'SprintX Rise',
    organizerRole: 'Verified Ecosystem Host',
    priceInr: 299,
    about:
        'Intimate fireside conversations, executive mentorship circles, and fundraising readiness workshops led by women founders and CTOs.',
    bannerAsset: 'assets/images/event_women_in_tech.jpg',
    totalSeats: 90,
    availableSeats: 31,
    attendeeCount: 59,
    tags: ['Women in Tech', 'Leadership', 'Workshop'],
    accentColor: const Color(0xFF0D9488),
    bookingKind: 'COHORT',
    latitude: 13.0475,
    longitude: 80.2508,
  ),
];

Color _parseHexColor(String? raw, Color fallback) {
  if (raw == null || raw.isEmpty) return fallback;
  final hex = raw.replaceAll('#', '');
  if (hex.length == 6) {
    final val = int.tryParse('FF$hex', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

class EventsState {
  const EventsState({
    required this.events,
    this.tickets = const [],
    this.activeHolds = const {},
    this.savedIds = const {},
    this.latestAlert,
  });

  final List<EventItem> events;
  final List<EventTicketRecord> tickets;
  final Map<String, EventSeatHold> activeHolds;
  final Set<String> savedIds;
  final String? latestAlert;

  EventsState copyWith({
    List<EventItem>? events,
    List<EventTicketRecord>? tickets,
    Map<String, EventSeatHold>? activeHolds,
    Set<String>? savedIds,
    String? latestAlert,
    bool clearAlert = false,
  }) {
    return EventsState(
      events: events ?? this.events,
      tickets: tickets ?? this.tickets,
      activeHolds: activeHolds ?? this.activeHolds,
      savedIds: savedIds ?? this.savedIds,
      latestAlert: clearAlert ? null : (latestAlert ?? this.latestAlert),
    );
  }
}

class EventsNotifier extends Notifier<EventsState> {
  static const holdDuration = Duration(minutes: 10);
  final Map<String, Timer> _expiryTimers = {};
  Timer? _reminderTimer;
  StreamSubscription<LiveSyncEvent>? _liveSub;
  final Set<String> _sentReminderKeys = {};

  @override
  EventsState build() {
    final live = ref.watch(liveSyncProvider);
    _liveSub?.cancel();
    _liveSub = live.events.listen(_handleLiveEvent);

    ref.onDispose(() {
      _liveSub?.cancel();
      _reminderTimer?.cancel();
      for (final t in _expiryTimers.values) {
        t.cancel();
      }
      _expiryTimers.clear();
    });

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(() {
        _hydrateCatalog();
        _hydrateTickets();
      });
      _reminderTimer?.cancel();
      _reminderTimer = Timer.periodic(
        const Duration(seconds: 60),
        (_) => checkOneHourReminders(),
      );
    }
    return EventsState(events: kSeedEvents);
  }

  /// Checks active VALID tickets and emits a deduplicated in-app notification
  /// when an event starts within the next 60 minutes.
  void checkOneHourReminders({DateTime? now}) {
    final current = now ?? DateTime.now();
    for (final t in state.tickets) {
      if (t.status != 'VALID') continue;
      final ev = state.events.where((e) => e.id == t.eventId).firstOrNull;
      final startsAt = t.eventStartsAt ?? ev?.startsAt;
      if (startsAt == null) continue;
      final mins = startsAt.difference(current).inMinutes;
      final key = 'rem-1h-${t.ticketCode}';
      if (mins > 0 && mins <= 60 && _sentReminderKeys.add(key)) {
        final msg = 'Starts in ${mins}m at ${t.venue}. Open My Tickets for your QR pass!';
        state = state.copyWith(latestAlert: '${t.eventTitle} · $msg');
        ref.read(commProvider.notifier).pushLocalNotification(
              NotificationItem(
                id: key,
                title: 'Reminder: ${t.eventTitle}',
                body: msg,
                category: 'SYSTEM',
                timeAgo: 'Now',
                isSystemIcon: true,
              ),
            );
      }
    }
  }

  void clearAlert() => state = state.copyWith(clearAlert: true);

  void _handleLiveEvent(LiveSyncEvent event) {
    switch (event.type) {
      case 'event.ticket.updated':
        final parsed = _ticketFromJson(event.payload);
        if (parsed == null) return;
        final exists = state.tickets.any((t) => t.ticketCode == parsed.ticketCode);
        final next = exists
            ? state.tickets
                .map((t) => t.ticketCode == parsed.ticketCode ? parsed : t)
                .toList()
            : [parsed, ...state.tickets];
        state = state.copyWith(tickets: next);
      case 'event.catalog.updated':
        final ev = _eventFromJson(event.payload);
        if (ev == null) return;
        final exists = state.events.any((x) => x.id == ev.id);
        final nextEvents = exists
            ? state.events.map((x) => x.id == ev.id ? ev : x).toList()
            : [...state.events, ev];
        nextEvents.sort((a, b) => a.startsAt.compareTo(b.startsAt));
        state = state.copyWith(events: nextEvents);
      case 'event.cancelled':
        final title = event.payload['title']?.toString() ?? 'Event';
        final reason = event.payload['reason']?.toString() ?? 'Cancelled by host.';
        state = state.copyWith(
          latestAlert: 'Cancelled: $title — $reason (100% refund initiated)',
        );
      case 'event.reminder.1h':
        final title = event.payload['title']?.toString() ?? 'Upcoming Event';
        final msg = event.payload['message']?.toString() ?? 'Starts in 1 hour!';
        state = state.copyWith(latestAlert: '1h Reminder: $title — $msg');
    }
  }

  EventItem? _eventFromJson(Map<String, dynamic> j) {
    final id = j['id']?.toString();
    final title = j['title']?.toString();
    if (id == null || id.isEmpty || title == null || title.isEmpty) return null;
    final startsRaw = j['starts_at']?.toString() ?? '';
    final startsAt = DateTime.tryParse(startsRaw) ?? DateTime.now().add(const Duration(days: 7));
    final endsAt = j['ends_at'] != null ? DateTime.tryParse(j['ends_at'].toString()) : null;
    final tagsRaw = j['tags'];
    final tags = tagsRaw is List
        ? tagsRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const <String>['Startup'];
    return EventItem(
      id: id,
      dayLabel: j['day_label']?.toString() ?? '${startsAt.toLocal().day}',
      monthLabel: j['month_label']?.toString() ?? 'EVT',
      title: title,
      dateLine: j['date_line']?.toString() ?? '',
      startsAt: startsAt,
      endsAt: endsAt,
      venue: j['venue']?.toString() ?? '',
      city: j['city']?.toString() ?? 'Hyderabad',
      organizer: j['organizer']?.toString() ?? 'SprintX',
      organizerRole: j['organizer_role']?.toString() ?? 'Verified Ecosystem Host',
      priceInr: (j['price_inr'] as num?)?.toInt() ?? 0,
      about: j['about']?.toString() ?? '',
      bannerAsset: j['banner_asset']?.toString().isNotEmpty == true
          ? j['banner_asset'].toString()
          : 'assets/images/event_ai_robotics.jpg',
      customCoverUrl: j['custom_cover_url']?.toString(),
      totalSeats: (j['total_seats'] as num?)?.toInt() ?? 100,
      availableSeats: (j['available_seats'] as num?)?.toInt() ?? 0,
      attendeeCount: (j['attendee_count'] as num?)?.toInt() ?? 0,
      tags: tags,
      accentColor: _parseHexColor(j['accent_hex']?.toString(), const Color(0xFF7C3AED)),
      bookingKind: j['booking_kind']?.toString() ?? 'EVENT',
      latitude: (j['latitude'] as num?)?.toDouble() ?? 17.4348,
      longitude: (j['longitude'] as num?)?.toDouble() ?? 78.3845,
      status: j['status']?.toString() ?? 'PUBLISHED',
      cancellationReason: j['cancellation_reason']?.toString(),
    );
  }

  EventTicketRecord? _ticketFromJson(Map<String, dynamic> j) {
    final code = j['ticket_code']?.toString();
    final eventId = j['event_id']?.toString();
    if (code == null || code.isEmpty || eventId == null || eventId.isEmpty) {
      return null;
    }
    final bookedRaw = j['created_at']?.toString() ?? '';
    return EventTicketRecord(
      ticketCode: code,
      eventId: eventId,
      eventTitle: j['event_title']?.toString() ?? 'SprintX Event',
      dateLine: j['date_line']?.toString() ?? '',
      venue: j['venue']?.toString() ?? '',
      organizer: j['organizer']?.toString() ?? 'SprintX',
      qty: (j['qty'] as num?)?.toInt() ?? 1,
      totalPaidInr: (j['total_inr'] as num?)?.toInt() ?? 0,
      discountInr: (j['discount_inr'] as num?)?.toInt() ?? 0,
      gstInr: (j['gst_inr'] as num?)?.toInt() ?? 0,
      paymentMethod: j['payment_method']?.toString() ?? 'UPI (One-Time)',
      bannerAsset: j['banner_asset']?.toString().isNotEmpty == true
          ? j['banner_asset'].toString()
          : 'assets/images/event_ai_robotics.jpg',
      status: j['status']?.toString() ?? 'VALID',
      bookedAt: DateTime.tryParse(bookedRaw) ?? DateTime.now(),
      orderId: j['order_id']?.toString(),
      bookingKind: j['booking_kind']?.toString() ?? 'EVENT',
      invoiceNumber: j['invoice_number']?.toString() ?? '',
      attendeeName: j['attendee_name']?.toString() ?? 'SprintX Guest',
      attendeeEmail: j['attendee_email']?.toString() ?? '',
      city: j['city']?.toString() ?? 'Hyderabad',
      latitude: (j['latitude'] as num?)?.toDouble() ?? 17.4348,
      longitude: (j['longitude'] as num?)?.toDouble() ?? 78.3845,
      baseInr: (j['base_inr'] as num?)?.toInt() ?? 0,
      invoiceEmailedAt: j['invoice_emailed_at'] != null
          ? DateTime.tryParse(j['invoice_emailed_at'].toString())
          : null,
      qrVerifyUrl: j['qr_verify_url']?.toString() ?? '',
      eventStartsAt: j['event_starts_at'] != null
          ? DateTime.tryParse(j['event_starts_at'].toString())
          : null,
      cancelledAt: j['cancelled_at'] != null
          ? DateTime.tryParse(j['cancelled_at'].toString())
          : null,
      refundPct: (j['refund_pct'] as num?)?.toInt() ?? 0,
      refundAmountInr: (j['refund_amount_inr'] as num?)?.toInt() ?? 0,
      cancellationReason: j['cancellation_reason']?.toString(),
      cancelledBy: j['cancelled_by']?.toString(),
    );
  }

  Future<void> refreshCatalog() => _hydrateCatalog();

  Future<void> _hydrateCatalog() async {
    try {
      final resp = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/events/catalog');
      final list = resp.data?['events'];
      if (list is! List || list.isEmpty) return;
      final remote = list
          .whereType<Map<String, dynamic>>()
          .map(_eventFromJson)
          .whereType<EventItem>()
          .toList();
      if (remote.isNotEmpty) {
        remote.sort((a, b) => a.startsAt.compareTo(b.startsAt));
        state = state.copyWith(events: remote);
      }
    } catch (_) {
      // Safe offline fallback: keep kSeedEvents untouched.
    }
  }

  Future<void> _hydrateTickets() async {
    try {
      final resp = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/events/tickets/me');
      final list = resp.data?['tickets'];
      if (list is! List) return;
      final remote = list
          .whereType<Map<String, dynamic>>()
          .map(_ticketFromJson)
          .whereType<EventTicketRecord>()
          .toList();
      if (remote.isEmpty) return;
      final merged = <String, EventTicketRecord>{};
      for (final t in remote) {
        merged[t.ticketCode] = t;
      }
      for (final t in state.tickets) {
        merged.putIfAbsent(t.ticketCode, () => t);
      }
      state = state.copyWith(tickets: merged.values.toList());
      checkOneHourReminders();
    } catch (_) {
      // Safe offline fallback: keep local in-memory tickets untouched.
    }
  }

  void toggleSaved(String eventId) {
    final next = Set<String>.from(state.savedIds);
    if (!next.add(eventId)) next.remove(eventId);
    state = state.copyWith(savedIds: next);
  }

  /// Atomically reserves seats for 10 minutes. Returns null if insufficient seats or closed.
  EventSeatHold? holdSeats(String eventId, int qty) {
    final ev = state.events.where((e) => e.id == eventId).firstOrNull;
    if (ev == null || !ev.canBook || qty <= 0 || ev.availableSeats < qty) return null;

    final holdId = 'hold_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(999)}';
    final hold = EventSeatHold(
      holdId: holdId,
      eventId: eventId,
      qty: qty,
      expiresAt: DateTime.now().add(holdDuration),
    );

    final updatedEvents = state.events
        .map((e) => e.id == eventId ? e.copyWith(availableSeats: e.availableSeats - qty) : e)
        .toList();
    final updatedHolds = Map<String, EventSeatHold>.from(state.activeHolds)..[holdId] = hold;
    state = state.copyWith(events: updatedEvents, activeHolds: updatedHolds);

    _expiryTimers[holdId]?.cancel();
    _expiryTimers[holdId] = Timer(holdDuration, () => releaseHold(holdId));
    return hold;
  }

  /// Releases held seats back into inventory immediately (on payment failure/cancel/timeout).
  void releaseHold(String holdId) {
    _expiryTimers.remove(holdId)?.cancel();
    final hold = state.activeHolds[holdId];
    if (hold == null) return;

    final updatedEvents = state.events
        .map((e) => e.id == hold.eventId
            ? e.copyWith(
                availableSeats: math.min(e.totalSeats, e.availableSeats + hold.qty),
              )
            : e)
        .toList();
    final updatedHolds = Map<String, EventSeatHold>.from(state.activeHolds)..remove(holdId);
    state = state.copyWith(events: updatedEvents, activeHolds: updatedHolds);
  }

  /// Converts a held seat reservation into a confirmed opaque QR ticket pass.
  EventTicketRecord confirmTicket({
    required EventSeatHold hold,
    required int totalPaidInr,
    required int discountInr,
    required int gstInr,
    required String paymentMethod,
    String? orderId,
    String? attendeeName,
    String? attendeeEmail,
    String? promoCode,
  }) {
    _expiryTimers.remove(hold.holdId)?.cancel();
    final ev = state.events.firstWhere((e) => e.id == hold.eventId);
    final draft = ref.read(onboardingDraftProvider);
    final fullName = '${draft.firstName} ${draft.lastName}'.trim();
    final resolvedName = (attendeeName ?? '').trim().isNotEmpty
        ? attendeeName!.trim()
        : (fullName.isNotEmpty ? fullName : 'SprintX Guest');
    final resolvedEmail = (attendeeEmail ?? '').trim().isNotEmpty
        ? attendeeEmail!.trim()
        : draft.email.trim();
    final randHex = List.generate(
      8,
      (_) => math.Random().nextInt(16).toRadixString(16).toUpperCase(),
    ).join();
    final prefix = ev.bookingKind == 'COHORT' ? 'CHT' : 'EVT';
    final ticketCode = 'SPX-TKT-$randHex';
    final invNo = 'INV-$prefix-${DateTime.now().year}-${randHex.substring(0, 6)}';
    final baseInr = ev.priceInr * hold.qty;
    final cleanBase = kPublicVerifyBaseUrl.endsWith('/')
        ? kPublicVerifyBaseUrl.substring(0, kPublicVerifyBaseUrl.length - 1)
        : kPublicVerifyBaseUrl;
    final ticket = EventTicketRecord(
      ticketCode: ticketCode,
      eventId: ev.id,
      eventTitle: ev.title,
      dateLine: ev.dateLine,
      venue: ev.venue,
      organizer: ev.organizer,
      qty: hold.qty,
      totalPaidInr: totalPaidInr,
      discountInr: discountInr,
      gstInr: gstInr,
      paymentMethod: paymentMethod,
      bannerAsset: ev.bannerAsset,
      status: 'VALID',
      bookedAt: DateTime.now(),
      orderId: orderId ?? 'ord_$randHex',
      bookingKind: ev.bookingKind,
      invoiceNumber: invNo,
      attendeeName: resolvedName,
      attendeeEmail: resolvedEmail,
      city: ev.city,
      latitude: ev.latitude,
      longitude: ev.longitude,
      baseInr: baseInr,
      invoiceEmailedAt: resolvedEmail.isNotEmpty ? DateTime.now() : null,
      qrVerifyUrl: '$cleanBase/api/v1/tickets/verify/$ticketCode',
      eventStartsAt: ev.startsAt,
    );

    final updatedHolds = Map<String, EventSeatHold>.from(state.activeHolds)..remove(hold.holdId);
    final updatedEvents = state.events
        .map((e) => e.id == ev.id ? e.copyWith(attendeeCount: e.attendeeCount + hold.qty) : e)
        .toList();
    state = state.copyWith(
      events: updatedEvents,
      activeHolds: updatedHolds,
      tickets: [ticket, ...state.tickets],
    );

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      unawaited(
        ref.read(dioProvider).post<dynamic>(
          '/events/tickets',
          data: {
            'ticket_code': ticket.ticketCode,
            'booking_kind': ev.bookingKind,
            'invoice_number': invNo,
            'attendee_name': resolvedName,
            'attendee_email': resolvedEmail,
            'event_id': ev.id,
            'event_title': ev.title,
            'city': ev.city,
            'venue': ev.venue,
            'latitude': ev.latitude,
            'longitude': ev.longitude,
            'organizer': ev.organizer,
            'date_line': ev.dateLine,
            'banner_asset': ev.bannerAsset,
            'qty': ticket.qty,
            'base_inr': baseInr,
            'discount_inr': discountInr,
            'gst_inr': gstInr,
            'total_inr': totalPaidInr,
            'promo_code': promoCode,
            'payment_method': paymentMethod,
            'order_id': ticket.orderId,
          },
        ).then((_) {}, onError: (_) {}),
      );
      checkOneHourReminders();
    }
    return ticket;
  }

  /// Sends (or re-sends) the GST invoice + QR ticket email via Core API outbox/SMTP.
  Future<bool> sendInvoiceEmail({
    required String ticketCode,
    required String email,
    String? attendeeName,
  }) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty || !trimmed.contains('@')) return false;

    final updatedLocal = state.tickets
        .map((t) => t.ticketCode == ticketCode
            ? t.copyWith(attendeeEmail: trimmed, invoiceEmailedAt: DateTime.now())
            : t)
        .toList();
    state = state.copyWith(tickets: updatedLocal);

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (isTest) return true;
    try {
      await ref.read(dioProvider).post<dynamic>(
        '/events/tickets/$ticketCode/send-invoice',
        data: {
          'email': trimmed,
          if (attendeeName != null && attendeeName.trim().isNotEmpty)
            'attendee_name': attendeeName.trim(),
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// BookMyShow-style cancellation: releases seats IMMEDIATELY (<1s) and applies
  /// 50% base refund (>24h) or ₹0 No Refund (≤24h / free).
  UserCancelPreview? cancelTicket(String ticketCode) {
    final target = state.tickets.where((t) => t.ticketCode == ticketCode).firstOrNull;
    if (target == null || target.status != 'VALID') return null;

    final ev = state.events.where((e) => e.id == target.eventId).firstOrNull;
    final preview = computeUserCancelPreview(target, ev);

    final updatedTickets = state.tickets
        .map((t) => t.ticketCode == ticketCode
            ? t.copyWith(
                status: preview.nextStatus,
                refundPct: preview.refundPct,
                refundAmountInr: preview.refundAmountInr,
                cancelledAt: DateTime.now(),
                cancelledBy: 'USER',
                cancellationReason: preview.detail,
              )
            : t)
        .toList();
    final updatedEvents = state.events
        .map((e) => e.id == target.eventId
            ? e.copyWith(
                availableSeats: math.min(e.totalSeats, e.availableSeats + target.qty),
                attendeeCount: math.max(0, e.attendeeCount - target.qty),
              )
            : e)
        .toList();
    state = state.copyWith(tickets: updatedTickets, events: updatedEvents);

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      unawaited(
        ref
            .read(dioProvider)
            .post<dynamic>(
              '/events/tickets/$ticketCode/cancel',
              data: {'reason': preview.detail},
            )
            .then((_) {}, onError: (_) {}),
      );
    }
    return preview;
  }
}

final eventsProvider = NotifierProvider<EventsNotifier, EventsState>(
  EventsNotifier.new,
);
