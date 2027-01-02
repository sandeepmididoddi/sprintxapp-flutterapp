import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/auth_header.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/services/live_sync_service.dart';
import '../domain/social_models.dart';

const List<String> kFeedFilterChips = [
  'All',
  'Founders',
  'Investments',
  'AIStartups',
  'Entrepreneur',
];

const List<String> kAvailableLocations = [
  'Hyderabad, India',
  'Bengaluru, India',
  'Mumbai, India',
  'Delhi NCR, India',
  'Global',
];

class SocialFeedState {
  const SocialFeedState({
    required this.articles,
    required this.profiles,
    required this.sprints,
    this.pendingLiveArticles = const [],
    this.commentsByArticle = const {},
    this.selectedFilter = 'All',
    this.selectedHomeTab = 0, // 0 = Trending Articles, 1 = Connections
    this.searchQuery = '',
    this.feedSearchQuery = '',
    this.selectedLocation = 'Hyderabad, India',
    this.isRefreshing = false,
    this.lastSyncedAt,
    this.trendingCursor,
    this.trendingHasMore = true,
    this.trendingLoadingMore = false,
    this.trendingLoadError,
    this.connectionsCursor,
    this.connectionsHasMore = true,
    this.connectionsLoadingMore = false,
    this.connectionsLoadError,
    this.previewBatchLoaded = 1,
    this.directoryLoadingMore = false,
  });

  final List<ArticleItem> articles;
  final List<ArticleItem> pendingLiveArticles;
  final List<EcosystemProfile> profiles;
  final List<SprintItem> sprints;
  final Map<String, List<String>> commentsByArticle;
  final String selectedFilter;
  final int selectedHomeTab;
  final String searchQuery;
  final String feedSearchQuery;
  final String selectedLocation;
  final bool isRefreshing;
  final DateTime? lastSyncedAt;

  // Independent cursor pagination state for Trending & Connections feeds
  final String? trendingCursor;
  final bool trendingHasMore;
  final bool trendingLoadingMore;
  final String? trendingLoadError;
  final String? connectionsCursor;
  final bool connectionsHasMore;
  final bool connectionsLoadingMore;
  final String? connectionsLoadError;
  final int previewBatchLoaded;
  final bool directoryLoadingMore;

  List<ArticleItem> get filteredArticles {
    final q = feedSearchQuery.trim().toLowerCase();
    return articles.where((item) {
      if (selectedFilter != 'All' && item.category != selectedFilter) return false;
      if (q.isNotEmpty) {
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchBody = item.body.toLowerCase().contains(q);
        final matchAuthor = item.authorName.toLowerCase().contains(q);
        if (!matchTitle && !matchBody && !matchAuthor) return false;
      }
      return true;
    }).toList();
  }

  /// Threads/X Following-style feed: posts strictly from connected builders/users.
  List<ArticleItem> get filteredConnectionArticles {
    final connectedNames = profiles
        .where((p) => p.isConnection)
        .map((p) => p.name.trim().toLowerCase())
        .toSet();
    final connectedIds =
        profiles.where((p) => p.isConnection).map((p) => p.id).toSet();
    final q = feedSearchQuery.trim().toLowerCase();
    return articles.where((item) {
      final isConnPost = item.fromConnection ||
          (item.authorUserId != null && connectedIds.contains(item.authorUserId)) ||
          connectedNames.contains(item.authorName.trim().toLowerCase());
      if (!isConnPost) return false;
      if (q.isNotEmpty) {
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchBody = item.body.toLowerCase().contains(q);
        final matchAuthor = item.authorName.toLowerCase().contains(q);
        if (!matchTitle && !matchBody && !matchAuthor) return false;
      }
      return true;
    }).toList();
  }

  List<EcosystemProfile> get suggestedProfiles =>
      profiles.where((p) => !p.isConnection && !p.isRecommended).toList();

  List<EcosystemProfile> get recommendedProfiles =>
      profiles.where((p) => !p.isConnection && p.isRecommended).toList();

  List<EcosystemProfile> get connectedProfiles =>
      profiles.where((p) => p.isConnection).toList();

  /// Combined discovery rail items (`Suggestions` + `Recommended`) for Connections tab.
  List<EcosystemProfile> get discoveryRailProfiles =>
      profiles.where((p) => !p.isConnection).toList();

  int totalCommentsFor(ArticleItem item) {
    final localCount = (commentsByArticle[item.id] ?? const []).length;
    return localCount > item.commentsCount ? localCount : item.commentsCount;
  }

  SocialFeedState copyWith({
    List<ArticleItem>? articles,
    List<ArticleItem>? pendingLiveArticles,
    List<EcosystemProfile>? profiles,
    List<SprintItem>? sprints,
    Map<String, List<String>>? commentsByArticle,
    String? selectedFilter,
    int? selectedHomeTab,
    String? searchQuery,
    String? feedSearchQuery,
    String? selectedLocation,
    bool? isRefreshing,
    DateTime? lastSyncedAt,
    String? trendingCursor,
    bool clearTrendingCursor = false,
    bool? trendingHasMore,
    bool? trendingLoadingMore,
    String? trendingLoadError,
    bool clearTrendingError = false,
    String? connectionsCursor,
    bool clearConnectionsCursor = false,
    bool? connectionsHasMore,
    bool? connectionsLoadingMore,
    String? connectionsLoadError,
    bool clearConnectionsError = false,
    int? previewBatchLoaded,
    bool? directoryLoadingMore,
  }) {
    return SocialFeedState(
      articles: articles ?? this.articles,
      pendingLiveArticles: pendingLiveArticles ?? this.pendingLiveArticles,
      profiles: profiles ?? this.profiles,
      sprints: sprints ?? this.sprints,
      commentsByArticle: commentsByArticle ?? this.commentsByArticle,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      selectedHomeTab: selectedHomeTab ?? this.selectedHomeTab,
      searchQuery: searchQuery ?? this.searchQuery,
      feedSearchQuery: feedSearchQuery ?? this.feedSearchQuery,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      trendingCursor: clearTrendingCursor ? null : (trendingCursor ?? this.trendingCursor),
      trendingHasMore: trendingHasMore ?? this.trendingHasMore,
      trendingLoadingMore: trendingLoadingMore ?? this.trendingLoadingMore,
      trendingLoadError:
          clearTrendingError ? null : (trendingLoadError ?? this.trendingLoadError),
      connectionsCursor:
          clearConnectionsCursor ? null : (connectionsCursor ?? this.connectionsCursor),
      connectionsHasMore: connectionsHasMore ?? this.connectionsHasMore,
      connectionsLoadingMore: connectionsLoadingMore ?? this.connectionsLoadingMore,
      connectionsLoadError:
          clearConnectionsError ? null : (connectionsLoadError ?? this.connectionsLoadError),
      previewBatchLoaded: previewBatchLoaded ?? this.previewBatchLoaded,
      directoryLoadingMore: directoryLoadingMore ?? this.directoryLoadingMore,
    );
  }
}

final DateTime _seedAnchor = DateTime.now();

final List<ArticleItem> _initialArticles = [
  ArticleItem(
    id: 'art-1',
    title: 'AI - Innovation Massive Fund Investments',
    subtitle: 'How early-stage robotics and AI startups are raising across India & globally.',
    body:
        'Early-stage robotics & applied AI startups are raising faster than ever across '
        'Hyderabad & Bengaluru. Sharing our 3-slide breakdown from this week’s SprintX '
        'founder roundtable:\n'
        '1. Automation & edge perception are cutting industrial pilot costs.\n'
        '2. Generative AI + robotics unlocks defensible IP.\n'
        '3. Ethical AI ensures transparency, fairness, and security.',
    authorName: 'Sandeep M',
    authorRole: 'Founder @SprintX',
    category: 'AIStartups',
    createdAt: _seedAnchor.subtract(const Duration(minutes: 2)),
    rating: 4.5,
    likesCount: 48,
    commentsCount: 12,
    repostsCount: 9,
    fromConnection: true,
    replyPreview: 'James Ronald & 11 others replied · View thread',
    mediaImages: const [
      ThreadImageMedia(
        assetPath: 'assets/images/logo_sprintx_swoosh.png',
        caption: 'SprintX 4i Ecosystem Showcase · Slide 1/3',
      ),
      ThreadImageMedia(
        assetPath: 'assets/images/gem_amethyst.png',
        caption: '01 · Inspire — DeepTech & AI Vision · Slide 2/3',
      ),
      ThreadImageMedia(
        assetPath: 'assets/images/gem_emerald.png',
        caption: '04 · Impact — Scaling CleanTech & Robotics · Slide 3/3',
      ),
    ],
  ),
  ArticleItem(
    id: 'art-2',
    title: 'SprintX Is The Right Platform To Connect',
    subtitle: 'Uniting founders, investors, hubs, and builders in one ecosystem.',
    body:
        'Quick 28-second hardware walkthrough of our GreenCharge battery-swap station live '
        'pilot at T-Hub. Swapping takes 90 seconds flat. Feedback from EV founders?',
    authorName: 'Deepak K',
    authorRole: 'Founder @Quantum.ai',
    category: 'Founders',
    createdAt: _seedAnchor.subtract(const Duration(minutes: 18)),
    rating: 4.8,
    likesCount: 31,
    commentsCount: 7,
    repostsCount: 5,
    fromConnection: true,
    replyPreview: 'Ananya Rao replied · View thread',
    videoDemo: const ThreadVideoMedia(
      fileName: 'GreenCharge_Swap_Demo_28s.mp4',
      durationSeconds: 28,
      title: '3-Min EV Battery Swap Demo (30s Limit)',
    ),
  ),
  ArticleItem(
    id: 'art-3',
    title: 'Seed Funding Readiness Checklist',
    subtitle: 'Turning your MVP traction into an investor-ready Sprint pitch deck.',
    body:
        'Before booking investor intros this quarter, make sure your Sprint deck nails unit '
        'economics, pilot retention, and realistic 18-month runway. Dropping our public '
        'checklist PDF below.',
    authorName: 'James Ronald',
    authorRole: 'Investor VC',
    category: 'Investments',
    createdAt: _seedAnchor.subtract(const Duration(hours: 1)),
    rating: 4.6,
    likesCount: 64,
    commentsCount: 19,
    repostsCount: 22,
    fromConnection: true,
    replyPreview: 'Rohan Malhotra & 18 others · View thread',
    documentAttachment: const ThreadDocMedia(
      fileName: 'Seed_Funding_Readiness_Deck.pdf',
      sizeLabel: '1.8 MB',
      extension: 'PDF',
    ),
  ),
  ArticleItem(
    id: 'art-4',
    title: '',
    subtitle: '10 active design partners beat 10,000 waitlist signups.',
    body:
        'Hot take for pre-seed founders: 10 design partners who actually use your rough v1 '
        'every Tuesday beat 10,000 waitlist signups. Talk to users before polishing the '
        'landing page.',
    authorName: 'Ananya Rao',
    authorRole: 'Ex-VP Product · GTM Mentor',
    category: 'Entrepreneur',
    createdAt: _seedAnchor.subtract(const Duration(hours: 2)),
    likesCount: 92,
    commentsCount: 28,
    repostsCount: 34,
    fromConnection: false,
    replyPreview: '28 replies · Join the conversation',
  ),
];

/// Offline/preview paginated batches so endless scroll works smoothly even before sign-in.
final List<List<ArticleItem>> _extraPreviewBatches = [
  [
    ArticleItem(
      id: 'art-5',
      title: 'Warehouse Cobots Hit 99.4% Pick Accuracy',
      subtitle: 'Edge-vision calibration lessons from our Chennai pilot floor.',
      body:
          'Six months of edge-vision iteration finally paid off on our Chennai pilot floor. '
          'Biggest lesson: calibrate lighting variance before scaling model size.',
      authorName: 'Jhon Walker',
      authorRole: 'Urobotics · Founder/CEO',
      category: 'AIStartups',
      createdAt: _seedAnchor.subtract(const Duration(hours: 3)),
      likesCount: 57,
      commentsCount: 14,
      repostsCount: 11,
      fromConnection: true,
      replyPreview: '14 replies · View thread',
      videoDemo: const ThreadVideoMedia(
        fileName: 'Urobotics_Vision_Pick_24s.mp4',
        durationSeconds: 24,
        title: 'Edge Vision Pilot · Live Floor',
      ),
    ),
    ArticleItem(
      id: 'art-6',
      title: '',
      subtitle: 'Reviewing 20 FinTech & B2B SaaS sprints this weekend.',
      body:
          'Reviewing 20 FinTech & B2B SaaS sprints this weekend via SprintX. Looking for '
          'sharp founding teams solving compliance or SMB working capital. Drop your Sprint link!',
      authorName: 'Rohan Malhotra',
      authorRole: 'Angel Investor · FinTech & SaaS',
      category: 'Investments',
      createdAt: _seedAnchor.subtract(const Duration(hours: 5)),
      likesCount: 73,
      commentsCount: 41,
      repostsCount: 16,
      fromConnection: false,
      replyPreview: '41 founders pitched · View thread',
    ),
    ArticleItem(
      id: 'art-7',
      title: 'Lab32 Cohort Demo Day — Registration Open',
      subtitle: '28 startups presenting live to 60+ angels & corporate partners.',
      body:
          '28 startups presenting live to 60+ angels & corporate partners next Friday. '
          'Grab your QR pass right from SprintX Events before seats close.',
      authorName: 'T-Hub Innovation Center',
      authorRole: 'Hub · Hyderabad, Telangana',
      category: 'Founders',
      createdAt: _seedAnchor.subtract(const Duration(hours: 7)),
      likesCount: 112,
      commentsCount: 23,
      repostsCount: 29,
      fromConnection: false,
      replyPreview: 'View event thread',
      documentAttachment: const ThreadDocMedia(
        fileName: 'Lab32_DemoDay_Schedule.pdf',
        sizeLabel: '940 KB',
        extension: 'PDF',
      ),
    ),
    ArticleItem(
      id: 'art-8',
      title: '',
      subtitle: 'First-time founders underestimate distribution.',
      body:
          'First-time founders often underestimate distribution. Spend 40% of your Sprint '
          'cycle talking to buyers even while your MVP is still rough.',
      authorName: 'Meera Krishnan',
      authorRole: 'Program Lead · T-Hub Lab32',
      category: 'Entrepreneur',
      createdAt: _seedAnchor.subtract(const Duration(hours: 9)),
      likesCount: 44,
      commentsCount: 8,
      repostsCount: 10,
      fromConnection: false,
    ),
  ],
  [
    ArticleItem(
      id: 'art-9',
      title: 'Why India DeepTech Valuations Are Resetting Healthily',
      subtitle: 'Hardware-plus-AI founders with industrial pilots lead Series A.',
      body:
          'Hardware-plus-AI founders with defensible IP and industrial pilots are commanding '
          'stronger Series A conviction than ever across Bengaluru & Hyderabad.',
      authorName: 'James Ronald',
      authorRole: 'Investor VC',
      category: 'Investments',
      createdAt: _seedAnchor.subtract(const Duration(days: 1)),
      likesCount: 85,
      commentsCount: 16,
      repostsCount: 21,
      fromConnection: true,
      replyPreview: '16 replies · View thread',
    ),
    ArticleItem(
      id: 'art-10',
      title: 'SprintX Trust Notes: RBI CoFT & One-Time Tickets',
      subtitle: 'Zero raw PAN/CVV stored; AutoPay strictly reserved for Memberships.',
      body:
          'Zero raw PAN/CVV ever touches our servers. Events & Cohorts stay strictly one-time '
          'checkout with opaque QR passes while Membership supports seamless AutoPay.',
      authorName: 'Sandeep M',
      authorRole: 'Founder @SprintX',
      category: 'Founders',
      createdAt: _seedAnchor.subtract(const Duration(days: 1, hours: 3)),
      likesCount: 129,
      commentsCount: 33,
      repostsCount: 40,
      fromConnection: true,
      replyPreview: '33 replies · View thread',
      documentAttachment: const ThreadDocMedia(
        fileName: 'SprintX_Trust_Architecture.pdf',
        sizeLabel: '1.2 MB',
        extension: 'PDF',
      ),
    ),
  ],
];

const List<EcosystemProfile> _initialProfiles = [
  // Suggestions (based on city / ecosystem activity)
  EcosystemProfile(
    id: 'u-1',
    name: 'T-Hub Innovation Center',
    subtitle: 'Hub · Hyderabad, Telangana',
    isConnection: false,
    isRecommended: false,
    mutualLabel: 'Popular in Hyderabad',
  ),
  EcosystemProfile(
    id: 'u-5',
    name: 'Meera Krishnan',
    subtitle: 'Program Lead · T-Hub Lab32',
    isConnection: false,
    isRecommended: false,
    mutualLabel: '6 mutual founders',
  ),
  // Recommended (verified top founders, angels & mentors)
  EcosystemProfile(
    id: 'u-3',
    name: 'Sandeep M',
    subtitle: 'Founder / CEO @SprintX',
    isConnection: true,
    isRecommended: true,
    mutualLabel: 'Verified Ecosystem Builder',
  ),
  EcosystemProfile(
    id: 'u-6',
    name: 'Ananya Rao',
    subtitle: 'Ex-VP Product · FinStack',
    isConnection: false,
    isRecommended: true,
    mutualLabel: 'Top GTM Mentor · 4.7★',
  ),
  EcosystemProfile(
    id: 'u-7',
    name: 'Rohan Malhotra',
    subtitle: 'Angel Investor · FinTech & SaaS',
    isConnection: false,
    isRecommended: true,
    mutualLabel: 'Active Seed Investor',
  ),
  // Your Connections
  EcosystemProfile(
    id: 'u-2',
    name: 'James Ronald',
    subtitle: 'Investor VC · Seed & Series A',
    isConnection: true,
    isFollowing: true,
    mutualLabel: 'Connected',
  ),
  EcosystemProfile(
    id: 'u-4',
    name: 'Jhon Walker',
    subtitle: 'Urobotics · Founder/CEO',
    isConnection: true,
    mutualLabel: 'Connected',
  ),
  EcosystemProfile(
    id: 'u-8',
    name: 'Deepak K',
    subtitle: 'Founder @Quantum.ai',
    isConnection: true,
    mutualLabel: 'Connected · Hardware & EV',
  ),
];

const List<SprintItem> _initialSprints = [
  SprintItem(
    id: 'sp-1',
    dayLabel: '20',
    monthLabel: 'SEPT',
    title: "India's first AI Robot Lab Innovation",
    stage: SprintStage.seedFund,
    problem:
        'India lacks dedicated AI-driven robotic innovation labs to accelerate research and industry adoption.',
    solution:
        'Building a collaborative AI robotics lab bridging academia, startups, and industrial automation.',
    prototype: 'MVP showcasing AI-powered robotics navigation and perception.',
    marketResearch:
        'Analyzing industry demand, hub partnerships, and pilot investment opportunities.',
    pilotPrograms: 'Collaborating with enterprises to validate solutions in real-world workflows.',
    funding: '₹1.5 Cr Pre-Seed target · 40% hardware lab & 60% pilot GTM.',
  ),
];

/// Live Threads + X style Social Feed & Connections notifier.
/// - Hydrates from FastAPI (`/api/v1/posts/feed`) with opaque keyset cursors.
/// - Subscribes to WebSocket `post.created`, `post.reaction.updated`, `post.comment.created`.
/// - Queues incoming posts in `pendingLiveArticles` when user is scrolled down so Home shows
///   an X-style **`↑ N new post(s)`** pill with zero jarring jumps!
/// - Auto-refreshes silently every 30s (outside widget tests).
class SocialFeedNotifier extends Notifier<SocialFeedState> {
  StreamSubscription<LiveSyncEvent>? _wsSub;
  Timer? _autoRefreshTimer;
  bool _userNearTop = true;

  @override
  SocialFeedState build() {
    final live = ref.watch(liveSyncProvider);
    _wsSub?.cancel();
    _wsSub = live.events.listen(_handleLiveEvent);
    _autoRefreshTimer?.cancel();

    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (!isTest) {
      Future.microtask(refreshFeed);
      _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        refreshFeed(silent: true);
      });
    }

    ref.onDispose(() {
      _wsSub?.cancel();
      _autoRefreshTimer?.cancel();
    });

    return SocialFeedState(
      articles: _initialArticles,
      profiles: _initialProfiles,
      sprints: _initialSprints,
      commentsByArticle: const {
        'art-1': ['James Ronald: Great overview of the robotics wave!'],
      },
    );
  }

  void setUserNearTop(bool nearTop) {
    _userNearTop = nearTop;
  }

  ArticleItem? _articleFromJson(Map<String, dynamic> j) {
    final id = j['id']?.toString();
    final body = j['body']?.toString() ?? '';
    final title = j['title']?.toString() ?? '';
    if (id == null || id.isEmpty || (title.isEmpty && body.isEmpty)) return null;
    final subtitle = body.length > 95 ? '${body.substring(0, 95)}...' : body;
    DateTime? parsedTs;
    final rawCreated = j['created_at']?.toString();
    if (rawCreated != null && rawCreated.isNotEmpty) {
      parsedTs = DateTime.tryParse(rawCreated);
    }
    final displayName = (j['author_display_name'] ?? j['author_name'])?.toString().trim();
    final headline = (j['author_headline'] ?? j['author_role'])?.toString().trim();
    final commentsCount = (j['comments_count'] as num?)?.toInt() ?? 0;
    return ArticleItem(
      id: id,
      title: title,
      subtitle: subtitle,
      body: body,
      authorName: (displayName == null || displayName.isEmpty) ? 'SprintX Member' : displayName,
      authorRole: (headline == null || headline.isEmpty) ? 'Founder' : headline,
      authorUserId: j['author_user_id']?.toString(),
      createdAt: parsedTs,
      category: j['category']?.toString() ?? 'Founders',
      likesCount: (j['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: commentsCount,
      repostsCount: (j['reposts_count'] as num?)?.toInt() ?? 0,
      likedByMe: j['liked_by_me'] as bool? ?? false,
      bookmarkedByMe: j['bookmarked_by_me'] as bool? ?? false,
      repostedByMe: j['reposted_by_me'] as bool? ?? false,
      fromConnection: j['from_connection'] as bool? ?? false,
      replyPreview: commentsCount > 0
          ? '$commentsCount ${commentsCount == 1 ? 'reply' : 'replies'} · View thread'
          : null,
    );
  }

  /// Merges fresh server metadata with any locally attached media (images/video/docs)
  /// so 30s auto-refresh & pull-to-refresh never wipe uploaded attachments until cloud
  /// object storage (`S3`/`GCS`) returns persisted media URLs.
  ArticleItem _mergeWithLocal(ArticleItem remote, ArticleItem local) {
    return ArticleItem(
      id: remote.id,
      title: remote.title,
      subtitle: remote.subtitle,
      body: remote.body,
      authorName: remote.authorName,
      authorRole: remote.authorRole,
      category: remote.category,
      authorUserId: remote.authorUserId ?? local.authorUserId,
      createdAt: remote.createdAt ?? local.createdAt,
      rating: remote.rating,
      likesCount: remote.likesCount,
      commentsCount: remote.commentsCount > local.commentsCount
          ? remote.commentsCount
          : local.commentsCount,
      repostsCount: remote.repostsCount,
      likedByMe: remote.likedByMe,
      bookmarkedByMe: remote.bookmarkedByMe,
      repostedByMe: remote.repostedByMe,
      fromConnection: remote.fromConnection || local.fromConnection,
      isVerifiedAuthor: remote.isVerifiedAuthor,
      replyPreview: remote.replyPreview ?? local.replyPreview,
      mediaImages: remote.mediaImages.isNotEmpty ? remote.mediaImages : local.mediaImages,
      videoDemo: remote.videoDemo ?? local.videoDemo,
      documentAttachment: remote.documentAttachment ?? local.documentAttachment,
    );
  }

  void _handleLiveEvent(LiveSyncEvent event) {
    final p = event.payload;
    if (event.type == 'post.created') {
      final incoming = _articleFromJson(p);
      if (incoming == null) return;
      final already = state.articles.any((a) => a.id == incoming.id) ||
          state.pendingLiveArticles.any((a) => a.id == incoming.id);
      if (already) return;
      // Avoid creating a duplicate text-only card when our own publishPost() just added a local- post
      final localIdx = state.articles.indexWhere(
        (a) =>
            a.id.startsWith('local-') &&
            a.title.trim() == incoming.title.trim() &&
            a.body.trim() == incoming.body.trim(),
      );
      if (localIdx != -1) {
        final mergedItem = _mergeWithLocal(incoming, state.articles[localIdx]);
        final next = List<ArticleItem>.from(state.articles);
        next[localIdx] = mergedItem;
        state = state.copyWith(articles: next, lastSyncedAt: DateTime.now());
        return;
      }
      if (_userNearTop) {
        state = state.copyWith(
          articles: [incoming, ...state.articles],
          lastSyncedAt: DateTime.now(),
        );
      } else {
        state = state.copyWith(
          pendingLiveArticles: [incoming, ...state.pendingLiveArticles],
        );
      }
    } else if (event.type == 'post.reaction.updated') {
      final pid = p['post_id']?.toString();
      final kind = p['kind']?.toString() ?? 'LIKE';
      final count = (p['count'] as num?)?.toInt() ?? (p['likes_count'] as num?)?.toInt();
      if (pid != null && count != null && count >= 0) {
        state = state.copyWith(
          articles: state.articles.map((a) {
            if (a.id != pid) return a;
            if (kind == 'REPOST') return a.copyWith(repostsCount: count);
            if (kind == 'LIKE') return a.copyWith(likesCount: count);
            return a;
          }).toList(),
        );
      }
    } else if (event.type == 'connection.updated') {
      unawaited(refreshConnectionsDirectory());
    } else if (event.type == 'post.comment.created') {
      final pid = p['post_id']?.toString();
      final c = p['comment'];
      if (pid != null && c is Map<String, dynamic>) {
        final author =
            (c['author_display_name'] ?? c['author_name'])?.toString() ?? 'Member';
        final body = c['body']?.toString() ?? '';
        if (body.isNotEmpty) {
          final nextMap = Map<String, List<String>>.from(state.commentsByArticle);
          final list = List<String>.from(nextMap[pid] ?? const []);
          final formatted = '$author: $body';
          if (!list.contains(formatted)) {
            list.add(formatted);
            nextMap[pid] = list;
            state = state.copyWith(
              commentsByArticle: nextMap,
              articles: state.articles
                  .map((a) => a.id == pid
                      ? a.copyWith(
                          commentsCount: a.commentsCount + 1,
                          replyPreview:
                              '${a.commentsCount + 1} ${a.commentsCount + 1 == 1 ? 'reply' : 'replies'} · View thread',
                        )
                      : a)
                  .toList(),
            );
          }
        }
      }
    }
  }

  /// Flushes queued X-style live posts straight into the top of the feed.
  void flushPendingLiveArticles() {
    if (state.pendingLiveArticles.isEmpty) return;
    state = state.copyWith(
      articles: [...state.pendingLiveArticles, ...state.articles],
      pendingLiveArticles: const [],
      lastSyncedAt: DateTime.now(),
    );
  }

  /// Pulls page 1 of Trending & Connections feeds via cursor endpoint (safe offline fallback).
  Future<void> refreshFeed({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(
        isRefreshing: true,
        clearTrendingError: true,
        clearConnectionsError: true,
      );
    }
    try {
      final auth = await getFirebaseAuthOptions();
      if (auth == null) {
        state = state.copyWith(isRefreshing: false);
        return;
      }
      final dio = ref.read(dioProvider);
      final resp = await dio.get<Map<String, dynamic>>(
        '/posts/feed?tab=trending&limit=15',
        options: auth,
      );
      final data = resp.data;
      final rawItems = data?['items'];
      if (rawItems is List && rawItems.isNotEmpty) {
        final remote = rawItems
            .whereType<Map<String, dynamic>>()
            .map(_articleFromJson)
            .whereType<ArticleItem>()
            .toList();
        final existingById = <String, ArticleItem>{for (final a in state.articles) a.id: a};
        final matchedLocalIds = <String>{};
        final merged = <String, ArticleItem>{};
        for (final r in remote) {
          ArticleItem? local = existingById[r.id];
          if (local == null) {
            for (final a in state.articles) {
              if (a.id.startsWith('local-') &&
                  !matchedLocalIds.contains(a.id) &&
                  a.title.trim() == r.title.trim() &&
                  a.body.trim() == r.body.trim()) {
                local = a;
                matchedLocalIds.add(a.id);
                break;
              }
            }
          }
          merged[r.id] = local != null ? _mergeWithLocal(r, local) : r;
        }
        for (final local in state.articles) {
          if (matchedLocalIds.contains(local.id)) continue;
          merged.putIfAbsent(local.id, () => local);
        }
        state = state.copyWith(
          articles: merged.values.toList(),
          pendingLiveArticles: const [],
          trendingCursor: data?['next_cursor']?.toString(),
          trendingHasMore: (data?['has_more'] as bool?) ??
              state.previewBatchLoaded <= _extraPreviewBatches.length,
          lastSyncedAt: DateTime.now(),
          isRefreshing: false,
          clearTrendingError: true,
        );
      } else {
        state = state.copyWith(
          isRefreshing: false,
          lastSyncedAt: DateTime.now(),
        );
      }
      // Keep all 3 Connections sections dynamically synced with FastAPI DB!
      unawaited(refreshConnectionsDirectory());
    } catch (_) {
      state = state.copyWith(isRefreshing: false);
    }
  }

  /// Hydrates `Suggestions`, `Recommendations`, and `Connected` live from FastAPI.
  Future<void> refreshConnectionsDirectory() async {
    try {
      final auth = await getFirebaseAuthOptions();
      if (auth == null) return;
      final dio = ref.read(dioProvider);
      final results = await Future.wait([
        dio.get<Map<String, dynamic>>('/connections/directory?tier=suggested&limit=30', options: auth),
        dio.get<Map<String, dynamic>>('/connections/directory?tier=recommended&limit=30', options: auth),
        dio.get<Map<String, dynamic>>('/connections/directory?tier=connected&limit=30', options: auth),
      ]);
      final seenRemote = <String>{};
      final remoteProfiles = <EcosystemProfile>[];

      void absorb(Map<String, dynamic>? body, {required bool isConn, required bool isRec}) {
        final rawItems = body?['items'];
        if (rawItems is! List) return;
        for (final item in rawItems.whereType<Map<String, dynamic>>()) {
          final uid = item['user_id']?.toString();
          if (uid == null || uid.isEmpty || seenRemote.contains(uid)) continue;
          seenRemote.add(uid);
          final name = (item['display_name']?.toString() ?? '').trim();
          final persona = (item['primary_persona']?.toString() ?? '').trim();
          final headline = (item['headline']?.toString() ?? '').trim();
          remoteProfiles.add(EcosystemProfile(
            id: uid,
            name: name.isEmpty ? 'SprintX Member' : name,
            subtitle: headline.isNotEmpty ? headline : (persona.isNotEmpty ? persona : 'Builder'),
            isConnection: isConn,
            isRecommended: isRec,
            isFollowing: item['is_following'] as bool? ?? false,
            mutualLabel: (item['location']?.toString().trim().isNotEmpty ?? false)
                ? item['location'].toString().trim()
                : (isConn ? 'Connected' : 'SprintX Network'),
          ));
        }
      }

      // Absorb Connected → Recommended → Suggested so no profile ever duplicates across sections!
      absorb(results[2].data, isConn: true, isRec: false);
      absorb(results[1].data, isConn: false, isRec: true);
      absorb(results[0].data, isConn: false, isRec: false);

      if (remoteProfiles.isNotEmpty) {
        final seedLocal = state.profiles.where((p) => p.id.startsWith('u-')).toList();
        state = state.copyWith(profiles: [...seedLocal, ...remoteProfiles]);
      }
    } catch (_) {
      // Safe offline fallback preserves current directory list.
    }
  }

  /// Cursor-based infinite pagination for either `Trending Articles` or `Connections`.
  Future<void> loadMore({required bool forConnectionsTab}) async {
    if (forConnectionsTab) {
      if (state.connectionsLoadingMore || !state.connectionsHasMore) return;
      state = state.copyWith(connectionsLoadingMore: true, clearConnectionsError: true);
    } else {
      if (state.trendingLoadingMore || !state.trendingHasMore) return;
      state = state.copyWith(trendingLoadingMore: true, clearTrendingError: true);
    }

    final tabParam = forConnectionsTab ? 'connections' : 'trending';
    final cursor = forConnectionsTab ? state.connectionsCursor : state.trendingCursor;

    try {
      final auth = await getFirebaseAuthOptions();
      if (auth != null) {
        final query = StringBuffer('/posts/feed?tab=$tabParam&limit=15');
        if (cursor != null && cursor.isNotEmpty) {
          query.write('&cursor=${Uri.encodeQueryComponent(cursor)}');
        }
        if (!forConnectionsTab && state.selectedFilter != 'All') {
          query.write('&category=${Uri.encodeQueryComponent(state.selectedFilter)}');
        }
        final resp = await ref.read(dioProvider).get<Map<String, dynamic>>(
              query.toString(),
              options: auth,
            );
        final data = resp.data;
        final rawItems = data?['items'];
        if (rawItems is List && rawItems.isNotEmpty) {
          final remote = rawItems
              .whereType<Map<String, dynamic>>()
              .map(_articleFromJson)
              .whereType<ArticleItem>()
              .toList();
          final merged = <String, ArticleItem>{for (final a in state.articles) a.id: a};
          for (final r in remote) {
            final local = merged[r.id];
            merged[r.id] = local != null ? _mergeWithLocal(r, local) : r;
          }
          final hasMore = data?['has_more'] as bool? ?? false;
          final nextCursor = data?['next_cursor']?.toString();
          state = state.copyWith(
            articles: merged.values.toList(),
            trendingCursor: forConnectionsTab ? state.trendingCursor : nextCursor,
            clearTrendingCursor: !forConnectionsTab && nextCursor == null,
            trendingHasMore: forConnectionsTab ? state.trendingHasMore : hasMore,
            trendingLoadingMore: forConnectionsTab ? state.trendingLoadingMore : false,
            connectionsCursor: forConnectionsTab ? nextCursor : state.connectionsCursor,
            clearConnectionsCursor: forConnectionsTab && nextCursor == null,
            connectionsHasMore: forConnectionsTab ? hasMore : state.connectionsHasMore,
            connectionsLoadingMore: forConnectionsTab ? false : state.connectionsLoadingMore,
          );
          return;
        }
      }
    } catch (_) {
      // Fall through cleanly to local preview batches or surface retry if exhausted.
    }

    // Offline / local preview pagination fallback (allows testing endless scroll seamlessly).
    final nextIdx = state.previewBatchLoaded - 1;
    if (nextIdx >= 0 && nextIdx < _extraPreviewBatches.length) {
      final batch = _extraPreviewBatches[nextIdx];
      final merged = <String, ArticleItem>{for (final a in state.articles) a.id: a};
      for (final b in batch) {
        merged.putIfAbsent(b.id, () => b);
      }
      final nextLoaded = state.previewBatchLoaded + 1;
      final stillMore = (nextLoaded - 1) < _extraPreviewBatches.length;
      state = state.copyWith(
        articles: merged.values.toList(),
        previewBatchLoaded: nextLoaded,
        trendingHasMore: stillMore,
        connectionsHasMore: stillMore,
        trendingLoadingMore: false,
        connectionsLoadingMore: false,
      );
    } else {
      state = state.copyWith(
        trendingHasMore: forConnectionsTab ? state.trendingHasMore : false,
        connectionsHasMore: forConnectionsTab ? false : state.connectionsHasMore,
        trendingLoadingMore: false,
        connectionsLoadingMore: false,
      );
    }
  }

  /// Hydrates extra pages of the 3-tier Connections directory sheet from FastAPI.
  Future<void> loadMoreDirectory(String tier) async {
    if (state.directoryLoadingMore) return;
    state = state.copyWith(directoryLoadingMore: true);
    try {
      final auth = await getFirebaseAuthOptions();
      if (auth == null) {
        state = state.copyWith(directoryLoadingMore: false);
        return;
      }
      final resp = await ref.read(dioProvider).get<Map<String, dynamic>>(
            '/connections/directory?tier=$tier&limit=15',
            options: auth,
          );
      final rawItems = resp.data?['items'];
      if (rawItems is List && rawItems.isNotEmpty) {
        final existingIds = state.profiles.map((p) => p.id).toSet();
        final extras = <EcosystemProfile>[];
        for (final item in rawItems.whereType<Map<String, dynamic>>()) {
          final uid = item['user_id']?.toString();
          if (uid == null || existingIds.contains(uid)) continue;
          extras.add(EcosystemProfile(
            id: uid,
            name: item['display_name']?.toString() ?? 'SprintX Member',
            subtitle:
                item['headline']?.toString() ?? item['primary_persona']?.toString() ?? 'Builder',
            isConnection: tier == 'connected',
            isRecommended: tier == 'recommended',
            isFollowing: item['is_following'] as bool? ?? false,
            mutualLabel: item['location']?.toString() ?? 'SprintX Network',
          ));
        }
        if (extras.isNotEmpty) {
          state = state.copyWith(profiles: [...state.profiles, ...extras]);
        }
      }
    } catch (_) {
      // Safe offline fallback keeps seeded directory intact.
    } finally {
      state = state.copyWith(directoryLoadingMore: false);
    }
  }

  void setFilter(String chip) => state = state.copyWith(selectedFilter: chip);

  void setHomeTab(int index) => state = state.copyWith(selectedHomeTab: index);

  void setSearchQuery(String query) => state = state.copyWith(searchQuery: query);

  void setFeedSearchQuery(String query) => state = state.copyWith(feedSearchQuery: query);

  void setLocation(String location) => state = state.copyWith(selectedLocation: location);

  void toggleLike(String articleId) {
    state = state.copyWith(
      articles: state.articles.map((a) {
        if (a.id != articleId) return a;
        final next = !a.likedByMe;
        return a.copyWith(
          likedByMe: next,
          likesCount: a.likesCount + (next ? 1 : -1),
        );
      }).toList(),
    );
    if (!articleId.startsWith('art-') && !articleId.startsWith('local-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>(
                '/posts/$articleId/reactions',
                data: {'kind': 'LIKE'},
                options: auth,
              );
        } catch (_) {}
      }());
    }
  }

  void toggleRepost(String articleId) {
    state = state.copyWith(
      articles: state.articles.map((a) {
        if (a.id != articleId) return a;
        final next = !a.repostedByMe;
        return a.copyWith(
          repostedByMe: next,
          repostsCount: (a.repostsCount + (next ? 1 : -1)).clamp(0, 1 << 30),
        );
      }).toList(),
    );
    if (!articleId.startsWith('art-') && !articleId.startsWith('local-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>(
                '/posts/$articleId/reactions',
                data: {'kind': 'REPOST'},
                options: auth,
              );
        } catch (_) {}
      }());
    }
  }

  void toggleBookmark(String articleId) {
    state = state.copyWith(
      articles: state.articles
          .map((a) => a.id == articleId ? a.copyWith(bookmarkedByMe: !a.bookmarkedByMe) : a)
          .toList(),
    );
    if (!articleId.startsWith('art-') && !articleId.startsWith('local-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>(
                '/posts/$articleId/reactions',
                data: {'kind': 'BOOKMARK'},
                options: auth,
              );
        } catch (_) {}
      }());
    }
  }

  void addComment(String articleId, String author, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final nextMap = Map<String, List<String>>.from(state.commentsByArticle);
    final existing = List<String>.from(nextMap[articleId] ?? const []);
    existing.add('$author: $trimmed');
    nextMap[articleId] = existing;
    state = state.copyWith(
      commentsByArticle: nextMap,
      articles: state.articles
          .map((a) => a.id == articleId
              ? a.copyWith(
                  commentsCount: a.commentsCount + 1,
                  replyPreview:
                      '${a.commentsCount + 1} ${a.commentsCount + 1 == 1 ? 'reply' : 'replies'} · View thread',
                )
              : a)
          .toList(),
    );

    if (!articleId.startsWith('art-') && !articleId.startsWith('local-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          await ref.read(dioProvider).post<dynamic>(
                '/posts/$articleId/comments',
                data: {'body': trimmed},
                options: auth,
              );
        } catch (_) {}
      }());
    }
  }

  void publishPost({
    required String title,
    required String body,
    required String category,
    required String authorName,
    required String authorRole,
    List<ThreadImageMedia> mediaImages = const [],
    ThreadVideoMedia? videoDemo,
    ThreadDocMedia? documentAttachment,
  }) {
    final localId = 'local-${DateTime.now().millisecondsSinceEpoch}';
    final post = ArticleItem(
      id: localId,
      title: title.trim().isEmpty ? 'SprintX Update' : title.trim(),
      subtitle: body.trim().length > 90 ? '${body.trim().substring(0, 90)}...' : body.trim(),
      body: body.trim(),
      authorName: authorName,
      authorRole: authorRole,
      category: category,
      createdAt: DateTime.now(),
      likesCount: 0,
      fromConnection: true,
      mediaImages: mediaImages,
      videoDemo: videoDemo,
      documentAttachment: documentAttachment,
    );
    state = state.copyWith(articles: [post, ...state.articles]);

    // Broadcast locally so other tabs/listeners feel instant even offline, and sync to FastAPI!
    final live = ref.read(liveSyncProvider);
    unawaited(() async {
      try {
        final auth = await getFirebaseAuthOptions();
        if (auth == null) return;
        final resp = await ref.read(dioProvider).post<Map<String, dynamic>>(
              '/posts',
              data: {
                'title': post.title,
                'body': post.body,
                'category': category,
              },
              options: auth,
            );
        final created = resp.data;
        if (created != null && created['id'] != null) {
          final realId = created['id'].toString();
          state = state.copyWith(
            articles: state.articles
                .map((a) => a.id == localId
                    ? ArticleItem(
                        id: realId,
                        title: a.title,
                        subtitle: a.subtitle,
                        body: a.body,
                        authorName: a.authorName,
                        authorRole: a.authorRole,
                        category: a.category,
                        createdAt: a.createdAt,
                        fromConnection: true,
                        mediaImages: a.mediaImages,
                        videoDemo: a.videoDemo,
                        documentAttachment: a.documentAttachment,
                      )
                    : a)
                .toList(),
          );
          return;
        }
      } catch (_) {}
      // Offline preview fallback: notify local listeners cleanly.
      live.emitLocal(LiveSyncEvent(type: 'post.created', payload: {
        'id': localId,
        'title': post.title,
        'body': post.body,
        'author_display_name': authorName,
        'author_headline': authorRole,
        'category': category,
        'created_at': DateTime.now().toIso8601String(),
        'from_connection': true,
      }));
    }());
  }

  void addSprint(SprintItem sprint) {
    state = state.copyWith(sprints: [sprint, ...state.sprints]);
  }

  void toggleFollowProfile(String profileId) {
    bool nowFollowing = false;
    state = state.copyWith(
      profiles: state.profiles.map((p) {
        if (p.id != profileId) return p;
        nowFollowing = !p.isFollowing;
        return p.copyWith(isFollowing: nowFollowing);
      }).toList(),
    );
    if (!profileId.startsWith('u-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          final dio = ref.read(dioProvider);
          if (nowFollowing) {
            await dio.post<dynamic>('/users/$profileId/follow', options: auth);
          } else {
            await dio.delete<dynamic>('/users/$profileId/follow', options: auth);
          }
        } catch (_) {}
      }());
    }
  }

  void toggleConnectProfile(String profileId) {
    String? targetName;
    bool nowConnected = false;
    state = state.copyWith(
      profiles: state.profiles.map((p) {
        if (p.id != profileId) return p;
        targetName = p.name.trim().toLowerCase();
        nowConnected = !p.isConnection;
        return p.copyWith(isConnection: nowConnected);
      }).toList(),
    );
    // Keep Connection feed posts synced instantaneously with connect/disconnect!
    if (targetName != null) {
      state = state.copyWith(
        articles: state.articles
            .map((a) => a.authorName.trim().toLowerCase() == targetName
                ? a.copyWith(fromConnection: nowConnected)
                : a)
            .toList(),
      );
    }
    if (!profileId.startsWith('u-')) {
      unawaited(() async {
        try {
          final auth = await getFirebaseAuthOptions();
          if (auth == null) return;
          final dio = ref.read(dioProvider);
          if (nowConnected) {
            await dio.post<dynamic>(
              '/connections/request',
              data: {'target_user_id': profileId},
              options: auth,
            );
          } else {
            await dio.delete<dynamic>('/connections/$profileId', options: auth);
          }
        } catch (_) {}
      }());
    }
  }

  /// Finds matching profile id for quick `+` gutter follow inside `ThreadPostRow`.
  void toggleConnectByAuthorName(String authorName) {
    final target = authorName.trim().toLowerCase();
    final idx = state.profiles.indexWhere((p) => p.name.trim().toLowerCase() == target);
    if (idx != -1) {
      toggleConnectProfile(state.profiles[idx].id);
    }
  }

  bool isAuthorConnected(ArticleItem article) {
    if (article.fromConnection) return true;
    final target = article.authorName.trim().toLowerCase();
    return state.profiles.any(
      (p) => p.isConnection && p.name.trim().toLowerCase() == target,
    );
  }
}

final socialFeedProvider = NotifierProvider<SocialFeedNotifier, SocialFeedState>(
  SocialFeedNotifier.new,
);
