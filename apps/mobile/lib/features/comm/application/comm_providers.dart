import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  });

  final List<NotificationItem> notifications;
  final List<ChatMessageItem> messages;
  final int selectedTab;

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
  }) {
    return CommState(
      notifications: notifications ?? this.notifications,
      messages: messages ?? this.messages,
      selectedTab: selectedTab ?? this.selectedTab,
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
    attachmentLabel: 'Demo File.pdf  2.2 MB',
  ),
  NotificationItem(
    id: 'n-4',
    title: 'New Feature Alert!',
    body: 'SprintX realtime chat and outbox notifications are ready.',
    category: 'SYSTEM',
    timeAgo: '15h',
    isRead: true,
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

class CommNotifier extends Notifier<CommState> {
  @override
  CommState build() {
    return const CommState(
      notifications: _initialNotifs,
      messages: _initialMessages,
    );
  }

  void selectTab(int tab) => state = state.copyWith(selectedTab: tab);

  void markRead(String id) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList(),
    );
  }

  void archive(String id) {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.id == id ? n.copyWith(archived: true) : n)
          .toList(),
    );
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
