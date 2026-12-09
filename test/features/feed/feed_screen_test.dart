import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/accounts/screens/login_screen.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/feed/services/feed_api.dart';

import '../../support/fake_backend.dart';

import 'package:selaras_mobile/core/widgets/user_avatar.dart';

// The server identifies posts with UUIDs
const _postId = '0b7c5a52-3f0e-4d1e-9a53-6d9a3f1c2b10';

Map<String, dynamic> _post({bool liked = false}) => {
  'id': _postId,
  'content': 'Progress update',
  'image_url': null,
  'images': <String>[],
  'author': {'id': 'u-2', 'name': 'Ayu'},
  'challenge': null,
  'like_count': liked ? 1 : 0,
  'comment_count': 1,
  'liked_by_me': liked,
  'is_owner': false,
  'created_at': '2026-12-01T10:30:00+07:00',
};

void main() {
  late List<http.Request> requests;
  var rejectToken = false;

  setUp(() {
    requests = [];
    rejectToken = false;
    FeedApi.defaultClientFactory = () => MockClient((request) async {
      requests.add(request);
      if (rejectToken && request.headers.containsKey('Authorization')) {
        return jsonResponse({'detail': 'Token tidak valid.'}, 401);
      }
      if (request.url.path.endsWith('/like/')) {
        return jsonResponse({
          'data': {'post_id': _postId, 'liked': true, 'like_count': 1},
        }, 201);
      }
      if (request.url.path.endsWith('/comments/')) {
        return jsonResponse({
          'data': [
            {
              'id': 'c1',
              'content': 'Semangat ya!',
              'author': {
                'id': 'u-3',
                'name': 'Budi Santoso',
                'username': 'budi',
                'avatar_url': '',
              },
              'created_at': '2026-12-01T11:00:00+07:00',
              'replies': [
                {
                  'id': 'c2',
                  'content': 'Setuju banget',
                  'author': {
                    'id': 'u-4',
                    'name': 'Sari',
                    'username': 'sari',
                    'avatar_url': '',
                  },
                  'created_at': '2026-12-01T11:05:00+07:00',
                },
              ],
            },
          ],
          'meta': {'page': 1, 'total_pages': 1},
        });
      }
      return jsonResponse({
        'data': [_post()],
        'meta': {'page': 1, 'total_pages': 1},
      });
    });
  });

  tearDown(() => FeedApi.defaultClientFactory = http.Client.new);

  Future<AuthController> openFeed(
    WidgetTester tester, {
    bool signedIn = true,
  }) async {
    final auth = await pumpApp(
      tester,
      session: signedIn ? savedSession() : null,
      guest: !signedIn,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('shortcuts')),
        matching: find.text('Feed'),
      ),
    );
    await tester.pumpAndSettle();
    return auth;
  }

  testWidgets('a signed-in user likes a post with the app session', (
    tester,
  ) async {
    await openFeed(tester);
    expect(
      find.textContaining('Progress update', findRichText: true),
      findsOneWidget,
    );
    // Loading with the token is what makes liked/own posts correct
    expect(requests.single.headers['Authorization'], 'Token token-1');
    // No second sign-in or sign-out inside the feed
    expect(find.text('Masuk'), findsNothing);
    expect(find.text('Keluar'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/api/v1/feed/posts/$_postId/like/');
    expect(requests.last.headers['Authorization'], 'Token token-1');
  });

  testWidgets('comments show who wrote them, replies included', (tester) async {
    await openFeed(tester);

    await tester.tap(find.text('Lihat 1 komentar'));
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('@budi'), findsOneWidget);
    expect(find.text('Semangat ya!'), findsOneWidget);
    // The reply reads the same way, below its comment
    expect(find.text('Sari'), findsOneWidget);
    expect(find.text('@sari'), findsOneWidget);
    expect(find.text('Setuju banget'), findsOneWidget);
    // The post, the composer bar and the two comments
    expect(find.byType(UserAvatar), findsNWidgets(4));
  });

  testWidgets('a guest who taps like is taken to the app sign-in page', (
    tester,
  ) async {
    await openFeed(tester, signedIn: false);
    expect(
      find.textContaining('Progress update', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(requests.where((r) => r.method != 'GET'), isEmpty);
  });

  testWidgets('a rejected token ends the session and asks to sign in', (
    tester,
  ) async {
    rejectToken = true;
    final auth = await openFeed(tester);

    expect(auth.isSignedIn, isFalse);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('Sesi kamu udah habis.'), findsOneWidget);
  });
}
