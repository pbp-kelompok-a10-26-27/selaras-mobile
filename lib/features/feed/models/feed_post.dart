class FeedPost {
  const FeedPost({
    required this.id,
    required this.content,
    required this.author,
    required this.likeCount,
    required this.commentCount,
    required this.likedByMe,
    required this.isOwner,
    required this.createdAt,
    this.authorUsername = '',
    this.authorAvatarUrl = '',
    this.images = const [],
    this.imageUrl,
    this.challengeTitle,
  });

  final String id;
  final String content;
  final String author;

  /// Every photo of the post, in order.
  final List<String> images;

  /// Empty when the server does not send them.
  final String authorUsername;
  final String authorAvatarUrl;
  final int likeCount;
  final int commentCount;
  final bool likedByMe;
  final bool isOwner;
  final DateTime createdAt;
  final String? imageUrl;
  final String? challengeTitle;

  factory FeedPost.fromJson(Map<String, dynamic> json) {
    final author = json['author'];
    final challenge = json['challenge'];
    if (json['id'] is! String ||
        json['content'] is! String ||
        author is! Map<String, dynamic> ||
        author['name'] is! String ||
        json['like_count'] is! int ||
        json['comment_count'] is! int ||
        json['liked_by_me'] is! bool ||
        json['is_owner'] is! bool ||
        json['created_at'] is! String ||
        (json['image_url'] != null && json['image_url'] is! String) ||
        (challenge != null && challenge is! Map<String, dynamic>) ||
        (challenge is Map<String, dynamic> && challenge['title'] is! String)) {
      throw const FormatException(
        'Post Feed memiliki format yang tidak valid.',
      );
    }
    final images = [
      for (final url in json['images'] as List<dynamic>? ?? const [])
        if (url is String) url,
    ];
    // An older server sends only the first photo
    if (images.isEmpty && json['image_url'] is String) {
      images.add(json['image_url'] as String);
    }
    return FeedPost(
      id: json['id'] as String,
      content: json['content'] as String,
      author: author['name'] as String,
      authorUsername: author['username'] as String? ?? '',
      authorAvatarUrl: author['avatar_url'] as String? ?? '',
      images: images,
      likeCount: json['like_count'] as int,
      commentCount: json['comment_count'] as int,
      likedByMe: json['liked_by_me'] as bool,
      isOwner: json['is_owner'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      imageUrl: json['image_url'] as String?,
      challengeTitle: challenge is Map<String, dynamic>
          ? challenge['title'] as String?
          : null,
    );
  }

  FeedPost copyWith({
    int? likeCount,
    int? commentCount,
    bool? likedByMe,
    bool? isOwner,
  }) {
    return FeedPost(
      id: id,
      content: content,
      author: author,
      authorUsername: authorUsername,
      authorAvatarUrl: authorAvatarUrl,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      likedByMe: likedByMe ?? this.likedByMe,
      isOwner: isOwner ?? this.isOwner,
      createdAt: createdAt,
      images: images,
      imageUrl: imageUrl,
      challengeTitle: challengeTitle,
    );
  }
}

class FeedComment {
  const FeedComment({
    required this.id,
    required this.content,
    required this.author,
    required this.createdAt,
    this.authorUsername = '',
    this.authorAvatarUrl = '',
    this.replies = const [],
  });

  final String id;
  final String content;
  final String author;

  /// Empty when the server does not send them.
  final String authorUsername;
  final String authorAvatarUrl;
  final DateTime createdAt;
  final List<FeedComment> replies;

  factory FeedComment.fromJson(Map<String, dynamic> json) {
    final author = json['author'];
    final replies = json['replies'];
    if (json['id'] is! String ||
        json['content'] is! String ||
        author is! Map<String, dynamic> ||
        author['name'] is! String ||
        json['created_at'] is! String ||
        (replies != null && replies is! List<dynamic>)) {
      throw const FormatException(
        'Komentar Feed memiliki format yang tidak valid.',
      );
    }
    return FeedComment(
      id: json['id'] as String,
      content: json['content'] as String,
      author: author['name'] as String,
      authorUsername: author['username'] as String? ?? '',
      authorAvatarUrl: author['avatar_url'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      replies: replies is List<dynamic>
          ? replies
                .whereType<Map<String, dynamic>>()
                .map(FeedComment.fromJson)
                .toList()
          : const [],
    );
  }
}

class FeedPage {
  const FeedPage({
    required this.posts,
    required this.page,
    required this.totalPages,
  });

  final List<FeedPost> posts;
  final int page;
  final int totalPages;
}

class FeedApiException implements Exception {
  const FeedApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
