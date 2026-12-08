import 'dart:typed_data';

import 'article.dart';

class ArticleImage {
  static const maxBytes = 5 * 1024 * 1024;
  static const extensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];

  final String name;
  final Uint8List bytes;

  const ArticleImage({required this.name, required this.bytes});
}

class ArticleDraft {
  final String title;
  final String summary;
  final String content;
  final int categoryId;
  final Set<int> tagIds;
  final String newTags;
  final ArticleStatus status;
  final ArticleImage? image;
  final bool clearImage;

  const ArticleDraft({
    required this.title,
    required this.summary,
    required this.content,
    required this.categoryId,
    required this.tagIds,
    required this.newTags,
    required this.status,
    this.image,
    this.clearImage = false,
  });

  Map<String, Object> toJson() => {
    'title': title,
    'summary': summary,
    'content': content,
    'category': categoryId,
    'tags': tagIds.toList(),
    'new_tags': newTags,
    'status': status.apiValue,
    if (clearImage) 'clear_image': true,
  };
}
