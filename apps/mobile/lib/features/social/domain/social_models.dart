import 'dart:typed_data';

enum SprintStage {
  ideation('IDEATION', 0.25),
  mvp('MVP', 0.50),
  seedFund('SEED FUND', 0.75),
  ready('READY', 1.0);

  const SprintStage(this.label, this.progress);
  final String label;
  final double progress;
}

class ThreadImageMedia {
  const ThreadImageMedia({
    this.bytes,
    this.assetPath,
    this.caption,
  });

  final Uint8List? bytes;
  final String? assetPath;
  final String? caption;
}

class ThreadVideoMedia {
  const ThreadVideoMedia({
    required this.fileName,
    required this.durationSeconds,
    this.title,
    this.localPath,
    this.contentUri,
  });

  final String fileName;
  final int durationSeconds; // enforced <= 30s in feed preview
  final String? title;
  final String? localPath;
  final String? contentUri; // Android content:// URI or future https:// S3/CDN URL

  bool get hasRealSource =>
      (localPath != null && localPath!.isNotEmpty) ||
      (contentUri != null && contentUri!.isNotEmpty);
}

class ThreadDocMedia {
  const ThreadDocMedia({
    required this.fileName,
    required this.sizeLabel,
    required this.extension,
    this.bytes,
  });

  final String fileName;
  final String sizeLabel;
  final String extension;
  final Uint8List? bytes;
}

class ArticleItem {
  const ArticleItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.authorName,
    required this.authorRole,
    required this.category,
    this.authorUserId,
    this.createdAt,
    this.rating = 4.5,
    this.likesCount = 12,
    this.commentsCount = 0,
    this.repostsCount = 0,
    this.likedByMe = false,
    this.bookmarkedByMe = false,
    this.repostedByMe = false,
    this.fromConnection = false,
    this.isVerifiedAuthor = true,
    this.replyPreview,
    this.mediaImages = const [],
    this.videoDemo,
    this.documentAttachment,
  });

  final String id;
  final String title;
  final String subtitle;
  final String body;
  final String authorName;
  final String authorRole;
  final String category;
  final String? authorUserId;
  final DateTime? createdAt;
  final double rating;
  final int likesCount;
  final int commentsCount;
  final int repostsCount;
  final bool likedByMe;
  final bool bookmarkedByMe;
  final bool repostedByMe;
  final bool fromConnection;
  final bool isVerifiedAuthor;
  final String? replyPreview;
  final List<ThreadImageMedia> mediaImages;
  final ThreadVideoMedia? videoDemo;
  final ThreadDocMedia? documentAttachment;

  String get relativeTimeLabel {
    final ts = createdAt;
    if (ts == null) return '2m';
    final diff = DateTime.now().difference(ts.toLocal());
    if (diff.inSeconds < 45) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${diff.inDays ~/ 7}w';
  }

  ArticleItem copyWith({
    int? likesCount,
    int? commentsCount,
    int? repostsCount,
    bool? likedByMe,
    bool? bookmarkedByMe,
    bool? repostedByMe,
    bool? fromConnection,
    String? replyPreview,
  }) {
    return ArticleItem(
      id: id,
      title: title,
      subtitle: subtitle,
      body: body,
      authorName: authorName,
      authorRole: authorRole,
      category: category,
      authorUserId: authorUserId,
      createdAt: createdAt,
      rating: rating,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      repostsCount: repostsCount ?? this.repostsCount,
      likedByMe: likedByMe ?? this.likedByMe,
      bookmarkedByMe: bookmarkedByMe ?? this.bookmarkedByMe,
      repostedByMe: repostedByMe ?? this.repostedByMe,
      fromConnection: fromConnection ?? this.fromConnection,
      isVerifiedAuthor: isVerifiedAuthor,
      replyPreview: replyPreview ?? this.replyPreview,
      mediaImages: mediaImages,
      videoDemo: videoDemo,
      documentAttachment: documentAttachment,
    );
  }
}

class EcosystemProfile {
  const EcosystemProfile({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.isConnection,
    this.isFollowing = false,
    this.isRecommended = false,
    this.isVerified = true,
    this.mutualLabel = '',
  });

  final String id;
  final String name;
  final String subtitle;
  final bool isConnection;
  final bool isFollowing;
  final bool isRecommended;
  final bool isVerified;
  final String mutualLabel;

  EcosystemProfile copyWith({
    bool? isConnection,
    bool? isFollowing,
    bool? isRecommended,
    bool? isVerified,
  }) {
    return EcosystemProfile(
      id: id,
      name: name,
      subtitle: subtitle,
      isConnection: isConnection ?? this.isConnection,
      isFollowing: isFollowing ?? this.isFollowing,
      isRecommended: isRecommended ?? this.isRecommended,
      isVerified: isVerified ?? this.isVerified,
      mutualLabel: mutualLabel,
    );
  }
}

class SprintItem {
  const SprintItem({
    required this.id,
    required this.dayLabel,
    required this.monthLabel,
    required this.title,
    required this.stage,
    required this.problem,
    required this.solution,
    required this.prototype,
    required this.marketResearch,
    required this.pilotPrograms,
    required this.funding,
    this.pitchdeckLocked = true,
  });

  final String id;
  final String dayLabel;
  final String monthLabel;
  final String title;
  final SprintStage stage;
  final String problem;
  final String solution;
  final String prototype;
  final String marketResearch;
  final String pilotPrograms;
  final String funding;
  final bool pitchdeckLocked;
}
