import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/accounts/screens/login_screen.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/feed/services/feed_api.dart';

import '../../support/fake_backend.dart';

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
  'comment_count': 0,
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
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Community Feed'));
    await tester.pumpAndSettle();
    return auth;
  }

  testWidgets('a signed-in user likes a post with the app session', (
    tester,
  ) async {
    await openFeed(tester);
    expect(find.text('Progress update'), findsOneWidget);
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

  testWidgets('a guest who taps like is taken to the app sign-in page', (
    tester,
  ) async {
    await openFeed(tester, signedIn: false);
    expect(find.text('Progress update'), findsOneWidget);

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
