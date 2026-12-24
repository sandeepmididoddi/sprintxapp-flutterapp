import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    this.commentsByArticle = const {},
    this.selectedFilter = 'All',
    this.selectedHomeTab = 0,
    this.searchQuery = '',
    this.feedSearchQuery = '',
    this.selectedLocation = 'Hyderabad, India',
  });

  final List<ArticleItem> articles;
  final List<EcosystemProfile> profiles;
  final List<SprintItem> sprints;
  final Map<String, List<String>> commentsByArticle;
  final String selectedFilter;
  final int selectedHomeTab;
  final String searchQuery;
  final String feedSearchQuery;
  final String selectedLocation;

  List<ArticleItem> get filteredArticles {
    final q = feedSearchQuery.trim().toLowerCase();
    return articles.where((item) {
      if (selectedHomeTab == 1 && !item.fromConnection) return false;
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

  SocialFeedState copyWith({
    List<ArticleItem>? articles,
    List<EcosystemProfile>? profiles,
    List<SprintItem>? sprints,
    Map<String, List<String>>? commentsByArticle,
    String? selectedFilter,
    int? selectedHomeTab,
    String? searchQuery,
    String? feedSearchQuery,
    String? selectedLocation,
  }) {
    return SocialFeedState(
      articles: articles ?? this.articles,
      profiles: profiles ?? this.profiles,
      sprints: sprints ?? this.sprints,
      commentsByArticle: commentsByArticle ?? this.commentsByArticle,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      selectedHomeTab: selectedHomeTab ?? this.selectedHomeTab,
      searchQuery: searchQuery ?? this.searchQuery,
      feedSearchQuery: feedSearchQuery ?? this.feedSearchQuery,
      selectedLocation: selectedLocation ?? this.selectedLocation,
    );
  }
}

const List<ArticleItem> _initialArticles = [
  ArticleItem(
    id: 'art-1',
    title: 'AI - Innovation Massive Fund Investments',
    subtitle: 'How early-stage robotics and AI startups are raising across India & globally.',
    body:
        '1. AI is revolutionizing industries with automation and intelligence.\n'
        '2. Generative AI, robotics, and predictive analytics are reshaping technology.\n'
        '3. Ethical AI ensures transparency, fairness, and security in innovation.\n'
        '4. The future of AI promises smarter, connected startup ecosystems.',
    authorName: 'Sandeep M',
    authorRole: 'Founder @SprintX',
    category: 'AIStartups',
    rating: 4.5,
    likesCount: 48,
    fromConnection: true,
    mediaImages: [
      ThreadImageMedia(
        assetPath: 'assets/images/logo_sprintx_3d_teal.jpg',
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
        'Watch our 28-second hardware & swap-station product demo! Share milestones through '
        'structured Sprints and connect directly with mentors, accelerators, and investors.',
    authorName: 'Deepak K',
    authorRole: 'Founder @Quantum.ai',
    category: 'Founders',
    rating: 4.8,
    likesCount: 31,
    videoDemo: ThreadVideoMedia(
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
        'Clarify the core problem, validate pilot programs with early adopters, and keep '
        'financial assumptions grounded before opening your Seed Fund round.',
    authorName: 'James Ronald',
    authorRole: 'Investor VC',
    category: 'Investments',
    rating: 4.6,
    likesCount: 64,
    fromConnection: true,
    documentAttachment: ThreadDocMedia(
      fileName: 'Seed_Funding_Readiness_Deck.pdf',
      sizeLabel: '1.8 MB',
      extension: 'PDF',
    ),
  ),
];

const List<EcosystemProfile> _initialProfiles = [
  EcosystemProfile(
    id: 'u-1',
    name: 'T-Hub Innovation Center',
    subtitle: 'Hub · Hyderabad, Telangana',
    isConnection: false,
  ),
  EcosystemProfile(
    id: 'u-2',
    name: 'James Ronald',
    subtitle: 'Investor VC · Seed & Series A',
    isConnection: true,
    isFollowing: true,
  ),
  EcosystemProfile(
    id: 'u-3',
    name: 'Sandeep M',
    subtitle: 'Founder / CEO @SprintX',
    isConnection: false,
  ),
  EcosystemProfile(
    id: 'u-4',
    name: 'Jhon Walker',
    subtitle: 'Urobotics · Founder/CEO',
    isConnection: true,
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
    funding: 'Sample target placeholder — update with verified round details.',
  ),
];

class SocialFeedNotifier extends Notifier<SocialFeedState> {
  @override
  SocialFeedState build() {
    return const SocialFeedState(
      articles: _initialArticles,
      profiles: _initialProfiles,
      sprints: _initialSprints,
      commentsByArticle: {
        'art-1': ['James Ronald: Great overview of the robotics wave!'],
      },
    );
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
  }

  void toggleBookmark(String articleId) {
    state = state.copyWith(
      articles: state.articles
          .map((a) => a.id == articleId ? a.copyWith(bookmarkedByMe: !a.bookmarkedByMe) : a)
          .toList(),
    );
  }

  void addComment(String articleId, String author, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final nextMap = Map<String, List<String>>.from(state.commentsByArticle);
    final existing = List<String>.from(nextMap[articleId] ?? const []);
    existing.add('$author: $trimmed');
    nextMap[articleId] = existing;
    state = state.copyWith(commentsByArticle: nextMap);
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
    final post = ArticleItem(
      id: 'local-${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'SprintX Update' : title.trim(),
      subtitle: body.trim().length > 90 ? '${body.trim().substring(0, 90)}...' : body.trim(),
      body: body.trim(),
      authorName: authorName,
      authorRole: authorRole,
      category: category,
      likesCount: 0,
      fromConnection: true,
      mediaImages: mediaImages,
      videoDemo: videoDemo,
      documentAttachment: documentAttachment,
    );
    state = state.copyWith(articles: [post, ...state.articles]);
  }

  void addSprint(SprintItem sprint) {
    state = state.copyWith(sprints: [sprint, ...state.sprints]);
  }

  void toggleFollowProfile(String profileId) {
    state = state.copyWith(
      profiles: state.profiles
          .map((p) => p.id == profileId ? p.copyWith(isFollowing: !p.isFollowing) : p)
          .toList(),
    );
  }

  void toggleConnectProfile(String profileId) {
    state = state.copyWith(
      profiles: state.profiles
          .map((p) => p.id == profileId ? p.copyWith(isConnection: !p.isConnection) : p)
          .toList(),
    );
  }
}

final socialFeedProvider = NotifierProvider<SocialFeedNotifier, SocialFeedState>(
  SocialFeedNotifier.new,
);
