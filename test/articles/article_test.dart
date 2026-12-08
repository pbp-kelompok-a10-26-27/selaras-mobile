import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/features/articles/models/article.dart';

import 'fixtures.dart';

void main() {
  test('maps the public serializer, nested taxonomy and publication time', () {
    final article = Article.fromJson(articleJson());
    expect(article.id, 3);
    expect(article.title, 'Panduan hidup hijau');
    expect(article.slug, 'panduan-hidup-hijau');
    expect(article.summary, 'Langkah sederhana untuk mengurangi sampah.');
    expect(article.category.name, 'Lingkungan');
    expect(article.tags.single.id, 2);
    expect(article.tags.single.slug, 'daur-ulang');
    expect(article.authorName, 'Rani');
    expect(article.publishedAt, DateTime.utc(2026, 11, 20, 10));
    expect(article.imageUrl, isNull);
    expect(article.status, isNull);
    expect(article.readByMe, isTrue);
  });

  test('maps an optional status and resolves relative image URLs', () {
    final article = Article.fromJson({
      ...articleJson(),
      'image_url': '/media/articles/cover.png',
      'published_at': null,
      'status': 'PENDING',
      'tags': [],
    }, baseUri: Uri.parse('https://example.test/api/v1/articles/'));
    expect(article.status, ArticleStatus.pending);
    expect(article.publishedAt, isNull);
    expect(article.tags, isEmpty);
    expect(
      article.imageUrl.toString(),
      'https://example.test/media/articles/cover.png',
    );
    expect(ArticleStatus.fromJson('FUTURE_STATUS'), ArticleStatus.unknown);
  });

  test('maps detail fields and related articles with the list model', () {
    final detail = ArticleDetail.fromJson(
      detailJson(
        related: [
          {
            ...articleJson(),
            'slug': 'kompos',
            'image_url': '/media/articles/cover.png',
          },
        ],
      ),
      baseUri: Uri.parse('https://example.test/api/v1/articles/'),
    );
    expect(detail.content, contains('\n\n'));
    expect(detail.readingMinutes, 4);
    expect(detail.readsCount, 11);
    expect(detail.readByMe, isFalse);
    expect(detail.relatedArticles.single.slug, 'kompos');
    expect(detail.relatedArticles.single.readByMe, isTrue);
    expect(
      detail.relatedArticles.single.imageUrl.toString(),
      'https://example.test/media/articles/cover.png',
    );
  });
}
