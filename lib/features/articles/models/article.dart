enum ArticleStatus {
  draft,
  pending,
  published,
  rejected,
  unknown;

  String get apiValue => name.toUpperCase();

  static ArticleStatus? fromJson(String? value) => switch (value) {
    null => null,
    'DRAFT' => draft,
    'PENDING' => pending,
    'PUBLISHED' => published,
    'REJECTED' => rejected,
    _ => unknown,
  };
}

class ArticleCategory {
  final int id;
  final String name;
  final String slug;

  const ArticleCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  factory ArticleCategory.fromJson(Map<String, dynamic> json) =>
      ArticleCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        slug: json['slug'] as String,
      );
}

class Tag {
  final int id;
  final String name;
  final String slug;

  const Tag({required this.id, required this.name, required this.slug});

  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
    id: json['id'] as int,
    name: json['name'] as String,
    slug: json['slug'] as String,
  );
}

class Article {
  final int id;
  final String title;
  final String slug;
  final String summary;
  final ArticleCategory category;
  final List<Tag> tags;
  final String authorName;
  final Uri? imageUrl;
  final DateTime? publishedAt;
  final bool readByMe;

  /// The public list serializer omits this field.
  final ArticleStatus? status;

  Article.fromJson(Map<String, dynamic> json, {Uri? baseUri})
    : id = json['id'] as int,
      title = json['title'] as String,
      slug = json['slug'] as String,
      summary = json['summary'] as String,
      category = ArticleCategory.fromJson(
        json['category'] as Map<String, dynamic>,
      ),
      tags = List.unmodifiable(
        (json['tags'] as List<dynamic>).map(
          (tag) => Tag.fromJson(tag as Map<String, dynamic>),
        ),
      ),
      authorName = json['author_name'] as String,
      imageUrl = _imageUri(json['image_url'] as String?, baseUri),
      publishedAt = switch (json['published_at'] as String?) {
        final String value => DateTime.parse(value),
        null => null,
      },
      readByMe = json['read_by_me'] as bool? ?? false,
      status = ArticleStatus.fromJson(json['status'] as String?);

  static Uri? _imageUri(String? value, Uri? baseUri) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.parse(value.trim());
    return baseUri?.resolveUri(uri) ?? uri;
  }
}

class ArticleDetail extends Article {
  final String content;
  final int readingMinutes;
  final int readsCount;
  final List<Article> relatedArticles;

  ArticleDetail.fromJson(super.json, {super.baseUri})
    : content = json['content'] as String,
      readingMinutes = json['reading_minutes'] as int,
      readsCount = json['reads_count'] as int,
      relatedArticles = List.unmodifiable(
        (json['related_articles'] as List<dynamic>).map(
          (item) =>
              Article.fromJson(item as Map<String, dynamic>, baseUri: baseUri),
        ),
      ),
      super.fromJson();
}

class ReaderStats {
  final int read;
  final int mine;

  ReaderStats.fromJson(Map<String, dynamic> json)
    : read = json['read'] as int,
      mine = json['mine'] as int;
}

class ReadingCompletion {
  final bool read;
  final bool created;
  final int totalRead;

  ReadingCompletion.fromJson(Map<String, dynamic> json)
    : read = json['read'] as bool,
      created = json['created'] as bool,
      totalRead = json['total_read'] as int;
}

class OwnedArticle extends Article {
  final String? reviewNote;

  OwnedArticle.fromJson(super.json, {super.baseUri})
    : reviewNote = json['review_note'] as String?,
      super.fromJson();

  /// The mine endpoint guarantees ownership. Members cannot modify published articles.
  bool canManage({required bool isAdmin}) =>
      isAdmin ||
      status == ArticleStatus.draft ||
      status == ArticleStatus.pending ||
      status == ArticleStatus.rejected;
}

class OwnedArticles {
  static const statuses = [
    ArticleStatus.draft,
    ArticleStatus.pending,
    ArticleStatus.published,
    ArticleStatus.rejected,
  ];

  final List<OwnedArticle> results;
  final Map<ArticleStatus, int> counts;

  OwnedArticles.fromJson(Map<String, dynamic> json, {Uri? baseUri})
    : results = List.unmodifiable(
        (json['results'] as List<dynamic>).map(
          (row) => OwnedArticle.fromJson(
            row as Map<String, dynamic>,
            baseUri: baseUri,
          ),
        ),
      ),
      counts = Map.unmodifiable({
        for (final status in statuses)
          status:
              (json['counts'] as Map<String, dynamic>)[status.apiValue] as int,
      });
}

enum ArticleReviewDecision { approve, reject }

class ManagedArticleCategory extends ArticleCategory {
  final int total;
  final int published;

  ManagedArticleCategory.fromJson(Map<String, dynamic> json)
    : total = json['total'] as int,
      published = json['published'] as int,
      super(
        id: json['id'] as int,
        name: json['name'] as String,
        slug: json['slug'] as String,
      );
}
