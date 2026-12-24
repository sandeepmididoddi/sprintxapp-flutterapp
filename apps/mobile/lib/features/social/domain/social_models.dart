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
  });

  final String fileName;
  final int durationSeconds; // enforced <= 30s
  final String? title;
}

class ThreadDocMedia {
  const ThreadDocMedia({
    required this.fileName,
    required this.sizeLabel,
    required this.extension,
  });

  final String fileName;
  final String sizeLabel;
  final String extension;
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
    this.rating = 4.5,
    this.likesCount = 12,
    this.likedByMe = false,
    this.bookmarkedByMe = false,
    this.fromConnection = false,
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
  final double rating;
  final int likesCount;
  final bool likedByMe;
  final bool bookmarkedByMe;
  final bool fromConnection;
  final List<ThreadImageMedia> mediaImages;
  final ThreadVideoMedia? videoDemo;
  final ThreadDocMedia? documentAttachment;

  ArticleItem copyWith({
    int? likesCount,
    bool? likedByMe,
    bool? bookmarkedByMe,
  }) {
    return ArticleItem(
      id: id,
      title: title,
      subtitle: subtitle,
      body: body,
      authorName: authorName,
      authorRole: authorRole,
      category: category,
      rating: rating,
      likesCount: likesCount ?? this.likesCount,
      likedByMe: likedByMe ?? this.likedByMe,
      bookmarkedByMe: bookmarkedByMe ?? this.bookmarkedByMe,
      fromConnection: fromConnection,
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
  });

  final String id;
  final String name;
  final String subtitle;
  final bool isConnection;
  final bool isFollowing;

  EcosystemProfile copyWith({bool? isConnection, bool? isFollowing}) {
    return EcosystemProfile(
      id: id,
      name: name,
      subtitle: subtitle,
      isConnection: isConnection ?? this.isConnection,
      isFollowing: isFollowing ?? this.isFollowing,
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
