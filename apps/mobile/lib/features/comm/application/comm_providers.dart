import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/auth_header.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.timeAgo,
    this.isRead = false,
    this.archived = false,
    this.hasAcceptDecline = false,
    this.attachmentLabel,
    this.actionResponse,
    this.isSystemIcon = false,
  });

  final String id;
  final String title;
  final String body;
  final String category; // 'MENTION' | 'REPLY' | 'SYSTEM'
  final String timeAgo;
  final bool isRead;
  final bool archived;
  final bool hasAcceptDecline;
  final String? attachmentLabel;
  final String? actionResponse;
  final bool isSystemIcon;

  NotificationItem copyWith({
    bool? isRead,
    bool? archived,
    String? actionResponse,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      category: category,
      timeAgo: timeAgo,
      isRead: isRead ?? this.isRead,
      archived: archived ?? this.archived,
      hasAcceptDecline: hasAcceptDecline,
      attachmentLabel: attachmentLabel,
      actionResponse: actionResponse ?? this.actionResponse,
      isSystemIcon: isSystemIcon,
    );
  }
}

class ChatMessageItem {
  const ChatMessageItem({
    required this.id,
    required this.senderName,
    required this.body,
    required this.isMine,
    required this.timeLabel,
    this.delivered = true,
  });

  final String id;
  final String senderName;
  final String body;
  final bool isMine;
  final String timeLabel;
  final bool delivered;
}

class CommState {
  const CommState({
    required this.notifications,
    required this.messages,
    this.selectedTab = 0, // 0 All, 1 Mentions, 2 Replies
    this.realtimeConnected = false,
  });

  final List<NotificationItem> notifications;
  final List<ChatMessageItem> messages;
  final int selectedTab;
  final bool realtimeConnected;

  List<NotificationItem> get visibleNotifications {
    return notifications.where((n) {
      if (n.archived) return false;
      if (selectedTab == 1) return n.category == 'MENTION';
      if (selectedTab == 2) return n.category == 'REPLY';
      return true;
    }).toList();
  }

  int unreadCountFor(String? category) {
    return notifications
        .where((n) => !n.archived && !n.isRead && (category == null || n.category == category))
        .length;
  }

  CommState copyWith({
    List<NotificationItem>? notifications,
    List<ChatMessageItem>? messages,
    int? selectedTab,
    bool? realtimeConnected,
  }) {
    return CommState(
      notifications: notifications ?? this.notifications,
      messages: messages ?? this.messages,
      selectedTab: selectedTab ?? this.selectedTab,
      realtimeConnected: realtimeConnected ?? this.realtimeConnected,
    );
  }
}

const List<NotificationItem> _initialNotifs = [
  NotificationItem(
    id: 'n-1',
    title: 'Ashwin Bose',
    body: 'is requesting access to your Pitchdeck File.',
    category: 'MENTION',
    timeAgo: '2m',
    hasAcceptDecline: true,
  ),
  NotificationItem(
    id: 'n-2',
    title: 'Patrick',
    body: 'added a comment: "Looks perfect, send it for technical review tomorrow!"',
    category: 'REPLY',
    timeAgo: '8h',
  ),
  NotificationItem(
    id: 'n-3',
    title: 'Samantha',
    body: 'shared a file with you.',
    category: 'MENTION',
    timeAgo: '14h',
    attachmentLabel: 'Demo File.pdf · 2.2 MB',
  ),
  NotificationItem(
    id: 'n-4',
    title: 'SprintX Realtime Ready',
    body: 'Live WebSocket & cloud push stream connected for instant updates.',
    category: 'SYSTEM',
    timeAgo: '15h',
    isRead: true,
    isSystemIcon: true,
  ),
];

const List<ChatMessageItem> _initialMessages = [
  ChatMessageItem(
    id: 'm-1',
    senderName: 'James Ronald',
    body: 'Hi Sandeep! Loved your AI Robot Lab Sprint pitch.',
    isMine: false,
    timeLabel: '10:02 AM',
  ),
  ChatMessageItem(
    id: 'm-2',
    senderName: 'You',
    body: 'Thanks James! Happy to share pilot metrics this week.',
    isMine: true,
    timeLabel: '10:04 AM',
  ),
];

/// Cloud-ready notifications & chat state notifier.
/// Subscribes to `liveSyncProvider` WebSocket stream — swap `wsUrl` to AWS API Gateway
/// WebSocket or GCP Cloud Run WebSocket for production realtime fanout with zero UI changes.
class CommNotifier extends Notifier<CommState> {
  StreamSubscription<LiveSyncEvent>? _wsSub;

  @override
  CommState build() {
    final live = ref.watch(liveSyncProvider);
    _wsSub?.cancel();
    _wsSub = live.events.listen(_handleRealtimeEvent);
    ref.onDispose(() => _wsSub?.cancel());

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(_hydrateNotifications);
    }
    return CommState(
      notifications: _initialNotifs,
      messages: _initialMessages,
      realtimeConnected: live.isConnected,
    );
  }

  Future<void> _hydrateNotifications() async {
    try {
      final auth = await getFirebaseAuthOptions();
      if (auth == null) return;
      final resp = await ref
          .read(dioProvider)
          .get<List<dynamic>>('/notifications', options: auth);
      final list = resp.data;
      if (list == null || list.isEmpty) return;
      final remote = list.whereType<Map<String, dynamic>>().map((j) {
        return NotificationItem(
          id: j['id'].toString(),
          title: j['title']?.toString() ?? 'SprintX',
          body: j['body']?.toString() ?? '',
          category: (j['category']?.toString() ?? 'SYSTEM').toUpperCase(),
          timeAgo: 'Recent',
          isRead: j['is_read'] as bool? ?? false,
          archived: j['archived'] as bool? ?? false,
          isSystemIcon: (j['category']?.toString() ?? '').toUpperCase() == 'SYSTEM',
        );
      }).toList();
      final merged = <String, NotificationItem>{};
      for (final n in remote) {
        merged[n.id] = n;
      }
      for (final n in state.notifications) {
        merged.putIfAbsent(n.id, () => n);
      }
      state = state.copyWith(notifications: merged.values.toList());
    } catch (_) {
      // Safe offline fallback.
    }
  }

  void _handleRealtimeEvent(LiveSyncEvent event) {
    final p = event.payload;
    if (event.type == 'connected' || event.type == 'pong') {
      state = state.copyWith(realtimeConnected: true);
      return;
    }

    NotificationItem? incoming;
    final id = 'live-${DateTime.now().microsecondsSinceEpoch}';

    switch (event.type) {
      case 'notification.created':
        incoming = NotificationItem(
          id: p['id']?.toString() ?? id,
          title: p['title']?.toString() ?? 'SprintX Update',
          body: p['body']?.toString() ?? 'You have a new notification.',
          category: (p['category']?.toString() ?? 'SYSTEM').toUpperCase(),
          timeAgo: 'Just now',
          isSystemIcon: (p['category']?.toString() ?? 'SYSTEM').toUpperCase() == 'SYSTEM',
        );
      case 'announcement':
        incoming = NotificationItem(
          id: id,
          title: 'SprintX Live Update',
          body: p['message']?.toString() ?? 'New announcement from SprintX team.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'event.published':
        incoming = NotificationItem(
          id: 'evt-pub-${p['event_id'] ?? id}',
          title: 'New Event: ${p['title'] ?? 'SprintX Event'}',
          body: '${p['date_line'] ?? ''} · ${p['venue'] ?? p['city'] ?? ''}',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'event.reminder.1h':
        incoming = NotificationItem(
          id: 'evt-rem-${p['event_id'] ?? id}',
          title: 'Starts in 1 hr: ${p['title'] ?? 'Upcoming Event'}',
          body: p['message']?.toString() ?? 'Open My Tickets & Passes for your QR check-in pass.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'event.cancelled':
        incoming = NotificationItem(
          id: 'evt-can-${p['event_id'] ?? id}',
          title: 'Event Cancelled: ${p['title'] ?? 'SprintX Event'}',
          body: '${p['reason'] ?? 'Cancelled by host.'} 100% refund initiated for active passes.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'approval.updated':
        incoming = NotificationItem(
          id: id,
          title: p['name']?.toString() ?? 'Verification',
          body: 'status updated to ${p['status'] ?? 'UPDATED'}.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'mentor.updated':
        final rate = p['hourly'] ?? p['hourly_rate_paise'];
        incoming = NotificationItem(
          id: id,
          title: 'Mentor Rates Updated',
          body: rate != null
              ? 'Latest mentor slot pricing synced live (₹$rate/hr).'
              : 'Verified mentor availability updated live.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'membership.plans_updated':
        final name = p['name']?.toString() ?? 'Membership';
        final mo = p['price_monthly_inr'];
        incoming = NotificationItem(
          id: id,
          title: 'SprintX $name Updated',
          body: mo != null
              ? 'New live membership pricing: ₹$mo/mo.'
              : 'Membership plan details updated live.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'booking.refunded':
        incoming = NotificationItem(
          id: id,
          title: 'Booking Refund Initiated',
          body: 'Your refund for booking ${p['booking_id'] ?? ''} is being processed.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'event.ticket.updated':
        final code = p['ticket_code']?.toString() ?? '';
        final st = p['status']?.toString() ?? 'UPDATED';
        incoming = NotificationItem(
          id: id,
          title: 'Event Pass $st',
          body: '${p['event_title'] ?? 'Your ticket'} ($code) status is now $st.',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      case 'mentor.booking.updated':
        final mRef = p['booking_ref']?.toString() ?? '';
        final st = p['status']?.toString() ?? 'UPDATED';
        incoming = NotificationItem(
          id: id,
          title: 'Mentor Session $st',
          body: '${p['mentor_name'] ?? 'Mentor'} · ${p['slot_date'] ?? ''} ($mRef).',
          category: 'SYSTEM',
          timeAgo: 'Just now',
          isSystemIcon: true,
        );
      default:
        return;
    }

    state = state.copyWith(
      realtimeConnected: true,
      notifications: [incoming, ...state.notifications],
    );
  }

  void selectTab(int tab) => state = state.copyWith(selectedTab: tab);

  /// Inserts an idempotent local in-app notification (e.g. 1-hour event reminders).
  void pushLocalNotification(NotificationItem item) {
    if (state.notifications.any((n) => n.id == item.id)) return;
    state = state.copyWith(notifications: [item, ...state.notifications]);
  }

  void markRead(String id) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList(),
    );
    if (!id.startsWith('n-') && !id.startsWith('live-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>('/notifications/$id/read', options: auth);
        } catch (_) {}
      }());
    }
  }

  void markAllRead() {
    state = state.copyWith(
      notifications: state.notifications.map((n) => n.copyWith(isRead: true)).toList(),
    );
  }

  void archive(String id) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(archived: true) : n)
          .toList(),
    );
    if (!id.startsWith('n-') && !id.startsWith('live-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>('/notifications/$id/archive', options: auth);
        } catch (_) {}
      }());
    }
  }

  void respondToRequest(String id, String decision) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(isRead: true, actionResponse: decision) : n)
          .toList(),
    );
  }

  void sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final msg = ChatMessageItem(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      senderName: 'You',
      body: trimmed,
      isMine: true,
      timeLabel: 'Now',
    );
    state = state.copyWith(messages: [...state.messages, msg]);
  }
}

final commProvider = NotifierProvider<CommNotifier, CommState>(CommNotifier.new);
