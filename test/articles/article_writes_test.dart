import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/articles/data/article_api.dart';
import 'package:selaras_mobile/features/articles/data/article_image_picker.dart';
import 'package:selaras_mobile/features/articles/models/article.dart';
import 'package:selaras_mobile/features/articles/models/article_draft.dart';

import '../support/fake_backend.dart';
import 'fixtures.dart';

const draft = ArticleDraft(
  title: 'Panduan baru',
  summary: '',
  content: 'Isi artikel',
  categoryId: 1,
  tagIds: {2, 3},
  newTags: 'kompos, daur ulang',
  status: ArticleStatus.pending,
);

void main() {
  test(
    'uses scoped categories and parses all counts on a filtered mine response',
    () async {
      final api = ArticleApi(
        clientFactory: () => MockClient((request) async {
          expect(request.headers['Authorization'], 'Token session');
          if (request.url.path.endsWith('/categories/')) {
            expect(request.url.queryParameters, {'scope': 'form'});
            return jsonResponse([categoryJson]);
          }
          expect(request.url.path, '/api/v1/articles/mine/');
          expect(request.url.queryParameters, {'status': 'REJECTED'});
          return jsonResponse(
            mineJson(
              [ownedJson(status: 'REJECTED', note: 'Tambahkan rujukan.')],
              draft: 2,
              pending: 4,
              published: 8,
              rejected: 1,
            ),
          );
        }),
      );

      final categories = await api.fetchCategories(
        token: 'session',
        forForm: true,
      );
      expect(categories.single.id, 1);
      final mine = await api.fetchMine(
        token: 'session',
        status: ArticleStatus.rejected,
      );
      expect(mine.results.single.reviewNote, 'Tambahkan rujukan.');
      expect(mine.results.single.canManage(isAdmin: false), isTrue);
      expect(mine.counts, {
        ArticleStatus.draft: 2,
        ArticleStatus.pending: 4,
        ArticleStatus.published: 8,
        ArticleStatus.rejected: 1,
      });
      final published = OwnedArticle.fromJson(ownedJson(status: 'PUBLISHED'));
      expect(published.reviewNote, isNull);
      expect(published.canManage(isAdmin: false), isFalse);
      expect(published.canManage(isAdmin: true), isTrue);
    },
  );

  test('creates and replaces images via multipart and clears image and tags via JSON', () async {
    final requests = <http.Request>[];
    final api = ArticleApi(
      clientFactory: () => MockClient((request) async {
        requests.add(request);
        if (request.method == 'DELETE') return http.Response('', 204);
        return jsonResponse(
          ownedJson(slug: 'slug-baru', status: 'PENDING'),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );

    final upload = ArticleDraft(
      title: draft.title,
      summary: draft.summary,
      content: draft.content,
      categoryId: draft.categoryId,
      tagIds: draft.tagIds,
      newTags: draft.newTags,
      status: draft.status,
      image: ArticleImage(name: 'foto.png', bytes: pngBytes),
    );
    await api.saveArticle(upload, token: 'session');
    final updated = await api.saveArticle(
      upload,
      slug: 'slug-lama',
      token: 'session',
    );
    expect(updated.slug, 'slug-baru');
    for (final request in requests) {
      final body = latin1.decode(request.bodyBytes);
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data;'),
      );
      expect(body, contains('name="image"; filename="foto.png"'));
      expect(body, contains('name="tags[0]"\r\n\r\n2'));
      expect(body, contains('name="tags[1]"\r\n\r\n3'));
      expect(body, contains('name="status"\r\n\r\nPENDING'));
      expect(body, contains('name="new_tags"\r\n\r\nkompos, daur ulang'));
      expect(body, isNot(contains('clear_image')));
    }

    await api.saveArticle(
      const ArticleDraft(
        title: 'Panduan baru',
        summary: '',
        content: 'Isi artikel',
        categoryId: 1,
        tagIds: {},
        newTags: '',
        status: ArticleStatus.draft,
        clearImage: true,
      ),
      token: 'session',
      slug: updated.slug,
    );
    await api.deleteArticle(updated.slug, token: 'session');
    expect(jsonDecode(requests[2].body), containsPair('clear_image', true));
    expect(jsonDecode(requests[2].body), containsPair('tags', []));
    expect(requests.map((request) => '${request.method} ${request.url.path}'), [
      'POST /api/v1/articles/',
      'PUT /api/v1/articles/detail/slug-lama/',
      'PUT /api/v1/articles/detail/slug-baru/',
      'DELETE /api/v1/articles/detail/slug-baru/',
    ]);
    expect(
      requests.every(
        (request) => request.headers['Authorization'] == 'Token session',
      ),
      isTrue,
    );
  });

  test('preserves structured validation and permission errors', () async {
    final api = ArticleApi(
      clientFactory: () => MockClient(
        (request) async => request.method == 'POST'
            ? jsonResponse({
                'title': ['Judul tidak valid.'],
                'tags': {
                  '0': ['Tag tidak ditemukan.'],
                },
              }, 400)
            : jsonResponse({'detail': 'Akses ditolak.'}, 403),
      ),
    );
    await expectLater(
      api.saveArticle(draft, token: 'session'),
      throwsA(
        isA<ArticleApiException>()
            .having((error) => error.statusCode, 'status', 400)
            .having((error) => error.fieldErrors, 'fields', {
              'title': 'Judul tidak valid.',
              'tags': 'Tag tidak ditemukan.',
            }),
      ),
    );
    await expectLater(
      api.deleteArticle('tersedia', token: 'session'),
      throwsA(
        isA<ArticleApiException>()
            .having((error) => error.statusCode, 'status', 403)
            .having((error) => error.message, 'message', 'Akses ditolak.'),
      ),
    );
  });

  test('rejects oversized files and mismatched extensions before upload', () {
    expect(
      validateImageSelection(ArticleImage(name: 'foto.png', bytes: pngBytes)),
      isNull,
    );
    expect(
      validateImageSelection(ArticleImage(name: 'foto.jpg', bytes: pngBytes)),
      contains('valid'),
    );
    expect(
      validateImageSelection(
        ArticleImage(
          name: 'foto.png',
          bytes: Uint8List(ArticleImage.maxBytes + 1),
        ),
      ),
      contains('5 MB'),
    );
  });
}
