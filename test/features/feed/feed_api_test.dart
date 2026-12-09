import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/feed/models/feed_post.dart';
import 'package:selaras_mobile/features/feed/services/feed_api.dart';

void main() {
  group('FeedApi', () {
    test(
      'parses paginated posts and their author and interaction fields',
      () async {
        final api = FeedApi(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': '0b7c5a52-3f0e-4d1e-9a53-6d9a3f1c2b10',
                    'content': 'Progress update',
                    'image_url': null,
                    'author': {'id': 'user-1', 'name': 'Ayu'},
                    'challenge': {'id': 3, 'title': 'Reduce plastic'},
                    'like_count': 7,
                    'comment_count': 2,
                    'liked_by_me': true,
                    'is_owner': false,
                    'created_at': '2026-05-01T10:30:00Z',
                  },
                ],
                'meta': {
                  'page': 2,
                  'per_page': 10,
                  'total_items': 11,
                  'total_pages': 2,
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        );
        addTearDown(api.close);

        final page = await api.fetchPosts(page: 2);

        expect(page.page, 2);
        expect(page.totalPages, 2);
        expect(page.posts, hasLength(1));
        expect(page.posts.single.author, 'Ayu');
        expect(page.posts.single.likeCount, 7);
        expect(page.posts.single.likedByMe, isTrue);
        expect(page.posts.single.challengeTitle, 'Reduce plastic');
      },
    );

    test(
      'surfaces server authentication errors with their status code',
      () async {
        final api = FeedApi(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'detail': 'Authentication credentials were not provided.',
              }),
              401,
              headers: {'content-type': 'application/json'},
            ),
          ),
        );
        addTearDown(api.close);

        await expectLater(
          api.fetchPosts(),
          throwsA(
            isA<FeedApiException>()
                .having((error) => error.statusCode, 'statusCode', 401)
                .having(
                  (error) => error.message,
                  'message',
                  'Authentication credentials were not provided.',
                ),
          ),
        );
      },
    );

    test(
      'rejects malformed post JSON instead of silently omitting it',
      () async {
        final api = FeedApi(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'data': [{}],
                'meta': {'page': 1, 'total_pages': 1},
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        );
        addTearDown(api.close);

        await expectLater(
          api.fetchPosts(),
          throwsA(
            isA<FeedApiException>().having(
              (error) => error.message,
              'message',
              'Format data Feed tidak valid.',
            ),
          ),
        );
      },
    );
  });
}
