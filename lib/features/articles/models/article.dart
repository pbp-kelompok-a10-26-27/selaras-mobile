enum ArticleStatus {
  draft,
  pending,
  published,
  rejected,
  unknown;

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
