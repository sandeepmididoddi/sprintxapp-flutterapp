import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';
import '../../auth/application/auth_providers.dart';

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
    this.tags = const ['Startup', 'Networking'],
    this.accentColor = const Color(0xFF7C3AED),
    this.customCoverUrl,
    this.bookingKind = 'EVENT',
    this.latitude = 17.4348,
    this.longitude = 78.3845,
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
  final List<String> tags;
  final Color accentColor;
  final String? customCoverUrl;
  final String bookingKind; // EVENT | COHORT
  final double latitude;
  final double longitude;

  bool get isFree => priceInr == 0;
  String get formattedPrice => isFree ? 'Free' : '₹$priceInr';

  EventItem copyWith({int? availableSeats, int? attendeeCount}) {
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
      tags: tags,
      accentColor: accentColor,
      customCoverUrl: customCoverUrl,
      bookingKind: bookingKind,
      latitude: latitude,
      longitude: longitude,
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
  });

  /// Opaque QR token — contains ZERO PII (email/phone/card).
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
  final String status; // VALID | CHECKED_IN | CANCELLED | REFUNDED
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

  EventTicketRecord copyWith({
    String? status,
    String? attendeeEmail,
    DateTime? invoiceEmailedAt,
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
    );
  }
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

const List<EventItem> kSeedEvents = [
  EventItem(
    id: 'ev-1',
    dayLabel: '10',
    monthLabel: 'JUNE',
    title: 'AI & Robotics Innovation @T-Hub Hyd',
    dateLine: '14 December, 2026 · 4:00 PM – 9:00 PM',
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
    accentColor: Color(0xFF7C3AED),
    bookingKind: 'EVENT',
    latitude: 17.4348,
    longitude: 78.3845,
  ),
  EventItem(
    id: 'ev-2',
    dayLabel: '8',
    monthLabel: 'JULY',
    title: 'Healthcare & DeepTech Founders Meet',
    dateLine: '8 July, 2026 · 10:00 AM – 2:00 PM',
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
    accentColor: Color(0xFF059669),
    bookingKind: 'COHORT',
    latitude: 12.9716,
    longitude: 77.5946,
  ),
  EventItem(
    id: 'ev-3',
    dayLabel: '22',
    monthLabel: 'AUG',
    title: 'SprintX Founder Demo Day 2026',
    dateLine: '22 August, 2026 · 2:00 PM – 8:00 PM',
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
    accentColor: Color(0xFFDB2777),
    bookingKind: 'EVENT',
    latitude: 17.4718,
    longitude: 78.3724,
  ),
  EventItem(
    id: 'ev-4',
    dayLabel: '14',
    monthLabel: 'SEP',
    title: 'EV & CleanTech Mobility Summit',
    dateLine: '14 September, 2026 · 9:30 AM – 5:00 PM',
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
    accentColor: Color(0xFF0284C7),
    bookingKind: 'COHORT',
    latitude: 12.9915,
    longitude: 80.2417,
  ),
];

class EventsState {
  const EventsState({
    required this.events,
    this.tickets = const [],
    this.activeHolds = const {},
    this.savedIds = const {},
  });

  final List<EventItem> events;
  final List<EventTicketRecord> tickets;
  final Map<String, EventSeatHold> activeHolds;
  final Set<String> savedIds;

  EventsState copyWith({
    List<EventItem>? events,
    List<EventTicketRecord>? tickets,
    Map<String, EventSeatHold>? activeHolds,
    Set<String>? savedIds,
  }) {
    return EventsState(
      events: events ?? this.events,
      tickets: tickets ?? this.tickets,
      activeHolds: activeHolds ?? this.activeHolds,
      savedIds: savedIds ?? this.savedIds,
    );
  }
}

class EventsNotifier extends Notifier<EventsState> {
  static const holdDuration = Duration(minutes: 10);
  final Map<String, Timer> _expiryTimers = {};
  StreamSubscription<LiveSyncEvent>? _liveSub;

  @override
  EventsState build() {
    final live = ref.watch(liveSyncProvider);
    _liveSub?.cancel();
    _liveSub = live.events.listen(_handleLiveEvent);

    ref.onDispose(() {
      _liveSub?.cancel();
      for (final t in _expiryTimers.values) {
        t.cancel();
      }
      _expiryTimers.clear();
    });

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(_hydrateTickets);
    }
    return const EventsState(events: kSeedEvents);
  }

  void _handleLiveEvent(LiveSyncEvent event) {
    if (event.type != 'event.ticket.updated') return;
    final parsed = _ticketFromJson(event.payload);
    if (parsed == null) return;
    final exists = state.tickets.any((t) => t.ticketCode == parsed.ticketCode);
    final next = exists
        ? state.tickets
            .map((t) => t.ticketCode == parsed.ticketCode ? parsed : t)
            .toList()
        : [parsed, ...state.tickets];
    state = state.copyWith(tickets: next);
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
    );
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
    } catch (_) {
      // Safe offline fallback: keep local in-memory tickets untouched.
    }
  }

  void toggleSaved(String eventId) {
    final next = Set<String>.from(state.savedIds);
    if (!next.add(eventId)) next.remove(eventId);
    state = state.copyWith(savedIds: next);
  }

  /// Atomically reserves seats for 10 minutes. Returns null if insufficient seats.
  EventSeatHold? holdSeats(String eventId, int qty) {
    final ev = state.events.where((e) => e.id == eventId).firstOrNull;
    if (ev == null || qty <= 0 || ev.availableSeats < qty) return null;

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

    // Auto-release seats if hold expires before payment completes!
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

  /// Cancels a valid ticket & atomically restores its seats back to the event.
  void cancelTicket(String ticketCode) {
    final target = state.tickets.where((t) => t.ticketCode == ticketCode).firstOrNull;
    if (target == null || target.status != 'VALID') return;
    final nextStatus = target.totalPaidInr > 0 ? 'REFUNDED' : 'CANCELLED';

    final updatedTickets = state.tickets
        .map((t) => t.ticketCode == ticketCode ? t.copyWith(status: nextStatus) : t)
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
            .post<dynamic>('/events/tickets/$ticketCode/cancel')
            .then((_) {}, onError: (_) {}),
      );
    }
  }
}

final eventsProvider = NotifierProvider<EventsNotifier, EventsState>(
  EventsNotifier.new,
);
