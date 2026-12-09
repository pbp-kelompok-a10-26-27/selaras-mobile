import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/constants/api_endpoints.dart';
import 'package:selaras_mobile/features/articles/data/article_api.dart';

import '../support/fake_backend.dart';
import 'fixtures.dart';

void main() {
  test('uses configured endpoints, DRF token and encoded filters', () async {
    final requests = <http.Request>[];
    final api = ArticleApi(
      clientFactory: () => MockClient((request) async {
        requests.add(request);
        final path = request.url.path;
        if (path.endsWith('/categories/')) return jsonResponse([categoryJson]);
        if (path.endsWith('/tags/')) return jsonResponse([tagJson]);
        return jsonResponse([articleJson(title: 'Café & kompos')]);
      }),
    );

    final articles = await api.fetchArticles(
      token: 'session',
      search: ' Café & kompos ',
      category: 'lingkungan',
      tag: 'daur-ulang',
    );
    final categories = await api.fetchCategories(token: 'session');
    final tags = await api.fetchTags();
    final listRequest = requests.first;
    expect(listRequest.url.origin, Uri.parse(ApiEndpoints.articles).origin);
    expect(listRequest.url.path, '/api/v1/articles/');
    expect(listRequest.url.queryParameters, {
      'search': 'Café & kompos',
      'category': 'lingkungan',
      'tag': 'daur-ulang',
    });
    expect(requests[1].url.path, '/api/v1/articles/categories/');
    expect(requests[2].url.path, '/api/v1/articles/tags/');
    expect(requests[2].url.hasQuery, isFalse);
    expect(listRequest.headers['Authorization'], 'Token session');
    expect(requests[1].headers['Authorization'], 'Token session');
    expect(requests[2].headers['Authorization'], isNull);
    expect(articles.single.title, 'Café & kompos');
    expect(categories.single.name, 'Lingkungan');
    expect(tags.single.name, 'Daur ulang');
  });

  test('reports a DRF validation message and HTTP status', () async {
    final api = ArticleApi(
      clientFactory: () => MockClient(
        (_) async => jsonResponse({
          'tag': ['Tag tidak ditemukan.'],
        }, 400),
      ),
    );
    await expectLater(
      api.fetchArticles(tag: 'missing'),
      throwsA(
        isA<ArticleApiException>()
            .having((error) => error.statusCode, 'status', 400)
            .having(
              (error) => error.message,
              'message',
              'Tag tidak ditemukan.',
            ),
      ),
    );
  });

  test(
    'reports network failures, non-JSON errors and malformed success payloads',
    () async {
      final offline = ArticleApi(
        clientFactory: () =>
            MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        offline.fetchArticles(),
        throwsA(
          isA<ArticleApiException>().having(
            (error) => error.statusCode,
            'status',
            isNull,
          ),
        ),
      );
      for (final response in [
        http.Response('<html>Bad gateway</html>', 502),
        http.Response('invalid json', 200),
        jsonResponse({'results': []}),
        jsonResponse([
          {'id': 1},
        ]),
      ]) {
        final api = ArticleApi(
          clientFactory: () => MockClient((_) async => response),
        );
        await expectLater(
          api.fetchArticles(),
          throwsA(
            isA<ArticleApiException>().having(
              (error) => error.statusCode,
              'status',
              response.statusCode == 502 ? 502 : null,
            ),
          ),
        );
      }
    },
  );

  test(
    'uses reserved-slug detail route and handles both finished statuses',
    () async {
      final requests = <http.Request>[];
      final api = ArticleApi(
        clientFactory: () => MockClient((request) async {
          requests.add(request);
          switch ((request.method, request.url.path)) {
            case ('GET', '/api/v1/articles/detail/finished/'):
              return jsonResponse(detailJson(slug: 'finished'));
            case ('GET', '/api/v1/articles/stats/'):
              return jsonResponse({'read': 4, 'mine': 2});
            case ('POST', '/api/v1/articles/detail/finished/'):
              final created = requests.length == 3;
              return jsonResponse({
                'read': true,
                'created': created,
                'total_read': 4,
              }, created ? 201 : 200);
            default:
              return jsonResponse({}, 404);
          }
        }),
      );
      // The article named "finished" is resolved using the explicit detail URL.
      expect((await api.fetchDetail('finished')).slug, 'finished');
      final stats = await api.fetchStats(token: 'session');
      expect((stats.read, stats.mine), (4, 2));

      final first = await api.markFinished('detail', token: 'session');
      expect((first.read, first.created, first.totalRead), (true, true, 4));
      final second = await api.markFinished('detail', token: 'session');
      expect(second.created, isFalse);
      expect(requests.map((request) => request.method), [
        'GET',
        'GET',
        'POST',
        'POST',
      ]);
      expect(requests.first.headers['Authorization'], isNull);
      expect(
        requests
            .skip(1)
            .every(
              (request) => request.headers['Authorization'] == 'Token session',
            ),
        isTrue,
      );
    },
  );
}
