import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/core/widgets/user_avatar.dart';
import 'package:selaras_mobile/features/accounts/screens/login_screen.dart';
import 'package:selaras_mobile/features/feed/models/feed_post.dart';
import 'package:selaras_mobile/features/feed/screens/post_composer_screen.dart';
import 'package:selaras_mobile/features/feed/services/feed_api.dart';

import '../../support/fake_backend.dart';

const _id = '0b7c5a52-3f0e-4d1e-9a53-6d9a3f1c2b10';

Map<String, dynamic> post({
  String id = _id,
  String content = 'Seminggu naik sepeda ke kampus',
  List<String> images = const [],
  int likes = 3,
  int comments = 0,
  bool liked = false,
  bool owner = false,
  String? challenge,
}) => {
  'id': id,
  'content': content,
  'image_url': images.isEmpty ? null : images.first,
  'images': images,
  'author': {
    'id': 'u-2',
    'name': 'Ayu Lestari',
    'username': 'ayu',
    'avatar_url': '',
  },
  'challenge': challenge == null ? null : {'id': 1, 'title': challenge},
  'like_count': likes,
  'comment_count': comments,
  'liked_by_me': liked,
  'is_owner': owner,
  'created_at': '2026-12-01T10:30:00+07:00',
};

XFile photo(String name) =>
    XFile.fromData(Uint8List.fromList([1, 2, 3]), name: name, path: name);

/// A small feed server that remembers what it was asked.
class FakeFeed {
  final List<http.Request> requests = [];
  List<Map<String, dynamic>> posts = [post()];
  List<Map<String, dynamic>> comments = [];
  Completer<void>? holdLike;
  bool likeFails = false;
  bool createFails = false;

  http.Request? last(String method, String suffix) => requests.lastWhere(
    (r) => r.method == method && r.url.path.endsWith(suffix),
    orElse: () => http.Request('NONE', Uri()),
  );

  Iterable<http.Request> sent(String method, String suffix) =>
      requests.where((r) => r.method == method && r.url.path.endsWith(suffix));

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    if (path.endsWith('/like/')) {
      if (holdLike != null) await holdLike!.future;
      if (likeFails) return jsonResponse({'detail': 'Server lagi sibuk.'}, 500);
      final id = path.split('/').reversed.elementAt(2);
      final index = posts.indexWhere((p) => p['id'] == id);
      final liking = request.method == 'POST';
      var count = posts[index]['like_count'] as int;
      if (posts[index]['liked_by_me'] != liking) count += liking ? 1 : -1;
      posts[index] = {
        ...posts[index],
        'liked_by_me': liking,
        'like_count': count,
      };
      return jsonResponse({
        'data': {'post_id': id, 'liked': liking, 'like_count': count},
      }, liking ? 201 : 200);
    }
    if (path.endsWith('/comments/')) {
      if (request.method == 'POST') {
        final content = (jsonDecode(request.body) as Map)['content'];
        final comment = {
          'id': 'c${comments.length + 1}',
          'content': content,
          'author': {
            'id': 'u-1',
            'name': 'steven',
            'username': 'steven',
            'avatar_url': '',
          },
          'created_at': '2026-12-02T10:00:00+07:00',
          'replies': <Object>[],
        };
        comments.add(comment);
        return jsonResponse({'data': comment}, 201);
      }
      return jsonResponse({
        'data': comments,
        'meta': {'page': 1, 'total_pages': 1},
      });
    }
    if (request.method == 'DELETE') {
      posts.removeWhere((p) => path.contains(p['id'] as String));
      return http.Response('', 204);
    }
    if (request.method == 'POST') {
      if (createFails) {
        return jsonResponse({
          'content': ['Isi postingan tidak valid.'],
        }, 400);
      }
      final created = post(
        id: 'new-post',
        content: _field(request, 'content'),
        owner: true,
        likes: 0,
      );
      posts.insert(0, created);
      return jsonResponse(created, 201);
    }
    return jsonResponse({
      'data': posts,
      'meta': {'page': 1, 'total_pages': 1},
    });
  }

  /// A text field of a multipart body.
  String _field(http.Request request, String name) {
    final body = request.body;
    final marker = 'name="$name"';
    final start = body.indexOf(marker);
    if (start < 0) return '';
    final from = body.indexOf('\r\n\r\n', start) + 4;
    return body.substring(from, body.indexOf('\r\n', from));
  }
}

Finder card(String id) => find.byKey(Key('post-$id'));

void main() {
  late FakeFeed feed;

  setUp(() {
    feed = FakeFeed();
    FeedApi.defaultClientFactory = () => MockClient(feed.handle);
  });

  tearDown(() {
    FeedApi.defaultClientFactory = http.Client.new;
    PostComposerScreen.photoPicker = pickPhotosFromGallery;
  });

  group('FeedPost', () {
    test('keeps every photo, in order', () {
      final parsed = FeedPost.fromJson(
        post(images: ['https://x/1.png', 'https://x/2.png']),
      );

      expect(parsed.images, ['https://x/1.png', 'https://x/2.png']);
      expect(parsed.imageUrl, 'https://x/1.png');
    });

    test('falls back to the single photo of an older server', () {
      final json = post()
        ..remove('images')
        ..['image_url'] = 'https://x/1.png';

      expect(FeedPost.fromJson(json).images, ['https://x/1.png']);
    });

    test('has no photos when there are none', () {
      final json = post()..remove('images');

      expect(FeedPost.fromJson(json).images, isEmpty);
    });
  });

  group('FeedApi.createPost', () {
    test('sends the text and every photo as the images field', () async {
      final api = FeedApi();
      addTearDown(api.close);

      final created = await api.createPost(
        content: 'Halo hijau',
        token: 'token-1',
        images: [photo('a.png'), photo('b.png')],
      );

      final request = feed.last('POST', '/posts/')!;
      expect(request.headers['Authorization'], 'Token token-1');
      expect(request.headers['content-type'], startsWith('multipart/'));
      expect(RegExp('name="images"').allMatches(request.body), hasLength(2));
      expect(request.body, contains('filename="a.png"'));
      expect(request.body, contains('filename="b.png"'));
      expect(request.body, contains('Halo hijau'));
      expect(created.id, 'new-post');
    });

    test('posts text alone without a photo part', () async {
      final api = FeedApi();
      addTearDown(api.close);

      await api.createPost(content: 'Cuma teks', token: 'token-1');

      expect(feed.last('POST', '/posts/')!.body, isNot(contains('images')));
    });
  });

  Future<void> openFeed(WidgetTester tester, {bool signedIn = true}) async {
    await pumpApp(
      tester,
      session: signedIn ? savedSession() : null,
      guest: !signedIn,
      size: const Size(420, 2400),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(AppRoutes.feed);
    await tester.pumpAndSettle();
  }

  Future<void> openComposer(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('feed-composer-bar')));
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('composer-text')), text);
    await tester.pump();
  }

  group('writing a post, like Twitter', () {
    testWidgets('starts from a bar at the top of the feed', (tester) async {
      await openFeed(tester);

      final bar = find.byKey(const Key('feed-composer-bar'));
      expect(bar, findsOneWidget);
      expect(
        find.descendant(
          of: bar,
          matching: find.text('Apa kabar hijau hari ini?'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bar, matching: find.byType(UserAvatar)),
        findsOneWidget,
      );
      // Above the first post
      expect(
        tester.getTopLeft(bar).dy,
        lessThan(tester.getTopLeft(card(_id)).dy),
      );
    });

    testWidgets('a guest is taken to sign in instead', (tester) async {
      await openFeed(tester, signedIn: false);

      await openComposer(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(PostComposerScreen), findsNothing);
    });

    testWidgets('opens a full page with who you are and a keyboard ready', (
      tester,
    ) async {
      await openFeed(tester);

      await openComposer(tester);

      expect(find.byType(PostComposerScreen), findsOneWidget);
      expect(find.text('Apa kabar hijau hari ini?'), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('composer-text')),
      );
      expect(field.autofocus, isTrue);
      expect(find.byType(UserAvatar), findsWidgets);
    });

    testWidgets('can only post once something is written', (tester) async {
      await openFeed(tester);
      await openComposer(tester);
      Finder postButton() => find.byKey(const Key('composer-post'));

      expect(tester.widget<FilledButton>(postButton()).onPressed, isNull);

      await write(tester, '   ');
      expect(tester.widget<FilledButton>(postButton()).onPressed, isNull);

      await write(tester, 'Halo');
      expect(tester.widget<FilledButton>(postButton()).onPressed, isNotNull);
    });

    testWidgets('counts down near the limit and stops at it', (tester) async {
      await openFeed(tester);
      await openComposer(tester);

      await write(tester, 'a' * 100);
      expect(find.byKey(const Key('composer-remaining')), findsNothing);

      await write(tester, 'a' * 1950);
      expect(
        tester.widget<Text>(find.byKey(const Key('composer-remaining'))).data,
        '50',
      );

      await write(tester, 'a' * 2300);
      final text = tester.widget<TextField>(
        find.byKey(const Key('composer-text')),
      );
      expect(text.controller!.text.length, 2000);
    });

    testWidgets('posts, closes, and shows it first in the feed', (
      tester,
    ) async {
      await openFeed(tester);
      await openComposer(tester);
      await write(tester, 'Pertama kali bawa tumbler');

      await tester.tap(find.byKey(const Key('composer-post')));
      await tester.pumpAndSettle();

      final sent = feed.last('POST', '/posts/')!;
      expect(sent.headers['Authorization'], 'Token token-1');
      expect(sent.body, contains('Pertama kali bawa tumbler'));
      expect(find.byType(PostComposerScreen), findsNothing);
      expect(card('new-post'), findsOneWidget);
      expect(
        tester.getTopLeft(card('new-post')).dy,
        lessThan(tester.getTopLeft(card(_id)).dy),
      );
      expect(find.text('Postinganmu udah tayang!'), findsOneWidget);
    });

    testWidgets('attaches several photos, shows them, and lets you remove '
        'one', (tester) async {
      PostComposerScreen.photoPicker = () async => [
        photo('a.png'),
        photo('b.png'),
      ];
      await openFeed(tester);
      await openComposer(tester);

      await tester.tap(find.byKey(const Key('composer-add-photo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('composer-photo-0')), findsOneWidget);
      expect(find.byKey(const Key('composer-photo-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('composer-remove-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('composer-photo-1')), findsNothing);

      // A photo alone is not enough: the server wants some words
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('composer-post')))
            .onPressed,
        isNull,
      );
      await write(tester, 'Foto kebun');
      await tester.tap(find.byKey(const Key('composer-post')));
      await tester.pumpAndSettle();

      final body = feed.last('POST', '/posts/')!.body;
      expect(RegExp('name="images"').allMatches(body), hasLength(1));
      expect(body, contains('filename="b.png"'));
    });

    testWidgets('keeps at most ten photos and says so', (tester) async {
      PostComposerScreen.photoPicker = () async => [
        for (var i = 0; i < 12; i++) photo('f$i.png'),
      ];
      await openFeed(tester);
      await openComposer(tester);

      await tester.tap(find.byKey(const Key('composer-add-photo')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('composer-photo-9')), findsOneWidget);
      expect(find.byKey(const Key('composer-photo-10')), findsNothing);
      expect(find.text('Maksimal 10 foto per postingan.'), findsOneWidget);
    });

    testWidgets('adding more later keeps the first ones', (tester) async {
      var round = 0;
      PostComposerScreen.photoPicker = () async => [photo('r${round++}.png')];
      await openFeed(tester);
      await openComposer(tester);

      await tester.tap(find.byKey(const Key('composer-add-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('composer-add-photo')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('composer-photo-1')), findsOneWidget);
    });

    testWidgets('a refused post stays open with the text and says why', (
      tester,
    ) async {
      feed.createFails = true;
      await openFeed(tester);
      await openComposer(tester);
      await write(tester, 'Halo');

      await tester.tap(find.byKey(const Key('composer-post')));
      await tester.pumpAndSettle();

      expect(find.byType(PostComposerScreen), findsOneWidget);
      expect(find.text('Isi postingan tidak valid.'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('composer-text')))
            .controller!
            .text,
        'Halo',
      );

      feed.createFails = false;
      await tester.tap(find.byKey(const Key('composer-post')));
      await tester.pumpAndSettle();
      expect(find.byType(PostComposerScreen), findsNothing);
    });

    testWidgets('cannot be sent twice while it is being sent', (tester) async {
      await openFeed(tester);
      await openComposer(tester);
      await write(tester, 'Halo');

      await tester.tap(find.byKey(const Key('composer-post')));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('composer-post')))
            .onPressed,
        isNull,
      );
      await tester.pumpAndSettle();

      expect(feed.sent('POST', '/posts/'), hasLength(1));
    });

    testWidgets('closing with nothing written just closes', (tester) async {
      await openFeed(tester);
      await openComposer(tester);

      await tester.tap(find.byKey(const Key('composer-close')));
      await tester.pumpAndSettle();

      expect(find.byType(PostComposerScreen), findsNothing);
    });

    testWidgets('closing with a draft asks before throwing it away', (
      tester,
    ) async {
      await openFeed(tester);
      await openComposer(tester);
      await write(tester, 'Belum selesai');

      await tester.tap(find.byKey(const Key('composer-close')));
      await tester.pumpAndSettle();
      expect(find.text('Buang postingan ini?'), findsOneWidget);

      // Keep writing
      await tester.tap(find.text('Lanjut nulis'));
      await tester.pumpAndSettle();
      expect(find.byType(PostComposerScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('composer-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang'));
      await tester.pumpAndSettle();
      expect(find.byType(PostComposerScreen), findsNothing);
      expect(feed.sent('POST', '/posts/'), isEmpty);
    });

    testWidgets('the system back button asks too', (tester) async {
      await openFeed(tester);
      await openComposer(tester);
      await write(tester, 'Belum selesai');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Buang postingan ini?'), findsOneWidget);
    });
  });

  group('a post, like Instagram', () {
    testWidgets('shows who, the photo, the actions, likes and caption', (
      tester,
    ) async {
      feed.posts = [
        post(
          images: ['https://x/1.png'],
          likes: 17,
          comments: 4,
          challenge: '7 Hari Tanpa Plastik',
        ),
      ];
      await openFeed(tester);

      final c = card(_id);
      expect(
        find.descendant(of: c, matching: find.text('Ayu Lestari')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: c, matching: find.textContaining('@ayu')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: c, matching: find.byType(UserAvatar)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('post-image-$_id')), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.byIcon(Icons.mode_comment_outlined), findsOneWidget);
      expect(find.text('17 suka'), findsOneWidget);
      expect(
        find.textContaining(
          'Seminggu naik sepeda ke kampus',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Lihat semua 4 komentar'), findsOneWidget);
      expect(find.text('7 Hari Tanpa Plastik'), findsOneWidget);
    });

    testWidgets('a post with no photo has none of the photo space', (
      tester,
    ) async {
      await openFeed(tester);

      expect(find.byKey(const Key('post-image-$_id')), findsNothing);
    });

    testWidgets('says how many photos, and swipes between them', (
      tester,
    ) async {
      feed.posts = [
        post(images: ['https://x/1.png', 'https://x/2.png', 'https://x/3.png']),
      ];
      await openFeed(tester);
      expect(find.text('1/3'), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('post-image-$_id')),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('2/3'), findsOneWidget);
    });

    testWidgets('a single photo shows no counter', (tester) async {
      feed.posts = [
        post(images: ['https://x/1.png']),
      ];
      await openFeed(tester);

      expect(find.text('1/1'), findsNothing);
    });

    testWidgets('long captions fold until "selengkapnya"', (tester) async {
      final long = 'Cerita panjang ${'sekali ' * 60}selesai';
      feed.posts = [post(content: long)];
      await openFeed(tester);

      expect(find.text('selengkapnya'), findsOneWidget);
      await tester.tap(find.text('selengkapnya'));
      await tester.pumpAndSettle();
      expect(find.text('selengkapnya'), findsNothing);
    });

    testWidgets('invites the first comment on a quiet post', (tester) async {
      await openFeed(tester);

      expect(find.text('Tambah komentar…'), findsOneWidget);
      expect(find.textContaining('Lihat semua'), findsNothing);
    });

    testWidgets('says "Lihat 1 komentar" for exactly one', (tester) async {
      feed.posts = [post(comments: 1)];
      await openFeed(tester);

      expect(find.text('Lihat 1 komentar'), findsOneWidget);
    });
  });

  group('liking', () {
    testWidgets('responds at once, before the server has answered', (
      tester,
    ) async {
      feed.holdLike = Completer<void>();
      await openFeed(tester);
      expect(find.text('3 suka'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.text('4 suka'), findsOneWidget);

      feed.holdLike!.complete();
      await tester.pumpAndSettle();
      expect(find.text('4 suka'), findsOneWidget);
      expect(feed.last('POST', '/like/'), isNotNull);
    });

    testWidgets('tapping again takes the like back', (tester) async {
      feed.posts = [post(liked: true, likes: 3)];
      await openFeed(tester);

      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.text('2 suka'), findsOneWidget);
      expect(feed.sent('DELETE', '/like/'), hasLength(1));
    });

    testWidgets('goes back and says so when the server fails', (tester) async {
      feed.likeFails = true;
      await openFeed(tester);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.text('3 suka'), findsOneWidget);
      expect(find.text('Server lagi sibuk.'), findsOneWidget);
    });

    testWidgets('a quick second tap is not sent while one is on its way', (
      tester,
    ) async {
      feed.holdLike = Completer<void>();
      await openFeed(tester);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();
      feed.holdLike!.complete();
      await tester.pumpAndSettle();

      expect(feed.sent('POST', '/like/'), hasLength(1));
      expect(feed.sent('DELETE', '/like/'), isEmpty);
    });

    testWidgets('double-tapping the photo likes it with a heart burst', (
      tester,
    ) async {
      feed.posts = [
        post(images: ['https://x/1.png']),
      ];
      await openFeed(tester);
      final image = find.byKey(const Key('post-image-$_id'));

      await tester.tap(image);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(image);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('like-burst')), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('like-burst')), findsNothing);
      expect(find.text('4 suka'), findsOneWidget);
    });

    testWidgets('double-tapping a post already liked does not unlike it', (
      tester,
    ) async {
      feed.posts = [
        post(images: ['https://x/1.png'], liked: true),
      ];
      await openFeed(tester);
      final image = find.byKey(const Key('post-image-$_id'));

      await tester.tap(image);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(image);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(feed.sent('DELETE', '/like/'), isEmpty);
      expect(feed.sent('POST', '/like/'), isEmpty);
    });

    testWidgets('a guest who likes is sent to sign in', (tester) async {
      await openFeed(tester, signedIn: false);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(feed.sent('POST', '/like/'), isEmpty);
    });
  });

  group('commenting and deleting', () {
    testWidgets('opens the comments from the link, and a new comment counts', (
      tester,
    ) async {
      feed.posts = [post(comments: 1)];
      await openFeed(tester);

      await tester.tap(find.text('Lihat 1 komentar'));
      await tester.pumpAndSettle();
      expect(find.text('Komentar'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Mantap!');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(find.text('Mantap!'), findsOneWidget);

      Navigator.of(tester.element(find.text('Komentar'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Lihat semua 2 komentar'), findsOneWidget);
    });

    testWidgets('the comment icon opens the comments too', (tester) async {
      await openFeed(tester);

      await tester.tap(find.byIcon(Icons.mode_comment_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Komentar'), findsOneWidget);
    });

    testWidgets('an owner can delete their post after confirming', (
      tester,
    ) async {
      feed.posts = [post(owner: true)];
      await openFeed(tester);

      await tester.tap(find.byKey(const Key('post-menu-$_id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus postingan').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(card(_id), findsNothing);
      expect(feed.sent('DELETE', '/$_id/'), hasLength(1));
    });

    testWidgets('only the owner is offered the menu', (tester) async {
      await openFeed(tester);

      expect(find.byKey(const Key('post-menu-$_id')), findsNothing);
    });

    testWidgets('an empty feed invites the first post', (tester) async {
      feed.posts = [];
      await openFeed(tester);

      expect(find.text('Feed masih sepi'), findsOneWidget);
      expect(find.byKey(const Key('feed-composer-bar')), findsOneWidget);
    });
  });
}
