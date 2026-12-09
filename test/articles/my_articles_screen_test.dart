import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/articles/data/article_api.dart';
import 'package:selaras_mobile/features/articles/models/article_draft.dart';
import 'package:selaras_mobile/features/articles/screens/article_editor_screen.dart';
import 'package:selaras_mobile/features/articles/screens/articles_screen.dart';
import 'package:selaras_mobile/features/articles/screens/my_articles_screen.dart';

import '../support/fake_backend.dart';

import 'fixtures.dart';

import 'package:selaras_mobile/core/widgets/app_states.dart';
import 'package:selaras_mobile/core/widgets/app_button.dart';

Future<void> pumpAuthor(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler, {
  bool admin = false,
  bool guest = false,
  Widget Function(ArticleApi)? home,
}) async {
  final profile = {...steven.toJson(), 'role': admin ? 'admin' : 'user'};
  final backend = FakeBackend()
    ..override = (request) =>
        request.url.path.endsWith('/me/') ? jsonResponse(profile) : null;
  final auth = AuthController(
    api: backend.api,
    store: MemorySessionStore(guest ? null : savedSession()),
  );
  await auth.restore();
  if (guest) auth.continueAsGuest();
  addTearDown(auth.dispose);
  await tester.binding.setSurfaceSize(const Size(320, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final api = ArticleApi(clientFactory: () => MockClient(handler));
  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: home?.call(api) ?? ArticlesScreen(api: api),
      ),
    ),
  );
}

http.Response? metadata(http.Request request) {
  switch (request.url.path) {
    case '/api/v1/articles/categories/':
      return jsonResponse([categoryJson]);
    case '/api/v1/articles/tags/':
      return jsonResponse([tagJson]);
  }
  return null;
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String field, String text) async {
  final finder = find.byKey(ValueKey('article-$field'));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

Future<void> selectCategory(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('article-category')));
  await tapVisible(tester, find.text('Lingkungan').last);
}

void main() {
  testWidgets(
    'opens My Articles, handles filters, retries, refreshes and keeps member permissions',
    (tester) async {
      final filters = <String?>[];
      final delayed = Completer<http.Response>();
      await pumpAuthor(tester, (request) async {
        if (!request.url.path.endsWith('/mine/')) {
          if (request.url.path.endsWith('/stats/')) {
            return jsonResponse({'read': 2, 'mine': 2});
          }
          return metadata(request) ?? jsonResponse([]);
        }
        expect(request.headers['Authorization'], 'Token token-1');
        final status = request.url.queryParameters['status'];
        filters.add(status);
        if (filters.length == 1) return jsonResponse({}, 503);
        if (status == 'PENDING') return delayed.future;
        return jsonResponse(
          mineJson(
            [
              if (status == null)
                ownedJson(title: 'Artikel terbit', status: 'PUBLISHED'),
              ownedJson(
                title: 'Artikel perlu revisi',
                status: 'REJECTED',
                note: 'Tambahkan rujukan.',
              ),
            ],
            published: 1,
            rejected: 1,
          ),
        );
      });
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Artikel Saya'));
      expect(find.textContaining('HTTP 503'), findsOneWidget);
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text('Terbit (1)'), findsOneWidget);
      expect(find.text('Perlu revisi (1)'), findsOneWidget);
      expect(find.text('Draf (0)'), findsOneWidget);
      expect(find.text('Menunggu review (0)'), findsOneWidget);
      final publishedCard = find.ancestor(
        of: find.text('Artikel terbit'),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(of: publishedCard, matching: find.text('Edit')),
        findsNothing,
      );
      expect(
        find.descendant(of: publishedCard, matching: find.text('Hapus')),
        findsNothing,
      );

      await tester.tap(find.text('Menunggu review (0)'));
      await tester.pump();
      expect(find.byType(AppListSkeleton), findsOneWidget);
      // Choose a newer filter while the old request is still pending.
      await tapVisible(tester, find.text('Perlu revisi (1)'));
      expect(filters.last, 'REJECTED');
      expect(find.text('Tambahkan rujukan.'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      delayed.complete(jsonResponse(mineJson([])));
      await tester.pumpAndSettle();
      expect(find.text('Artikel perlu revisi'), findsOneWidget);
      final before = filters.length;
      // Pull-to-refresh only starts from the very top of the list
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 450));
      await tester.pumpAndSettle();
      expect(filters, hasLength(before + 1));
      expect(filters.last, 'REJECTED');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'validates the form, shows backend field errors and prevents duplicate create',
    (tester) async {
      final pending = Completer<http.Response>();
      var posts = 0;
      var formCategories = 0;
      var mineGets = 0;
      var statsGets = 0;
      var created = false;
      await pumpAuthor(tester, (request) async {
        if (request.method == 'POST') {
          final body = jsonDecode(request.body) as Map;
          expect(body['status'], 'PENDING');
          expect(body['category'], 1);
          expect(body['tags'], [2]);
          expect(body['new_tags'], 'kompos');
          if (++posts == 1) {
            return jsonResponse({
              'title': ['Judul ditolak server.'],
            }, 400);
          }
          return pending.future;
        }
        if (request.url.path.endsWith('/mine/')) {
          mineGets++;
          return jsonResponse(
            mineJson([
              if (created)
                ownedJson(title: 'Panduan kompos', status: 'PENDING'),
            ], pending: created ? 1 : 0),
          );
        }
        if (request.url.path.endsWith('/stats/')) {
          statsGets++;
          return jsonResponse({'read': 0, 'mine': created ? 1 : 0});
        }
        if (request.url.queryParameters['scope'] == 'form') formCategories++;
        return metadata(request) ?? jsonResponse([]);
      });
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Artikel Saya'));
      expect(find.text('Kamu belum punya artikel.'), findsOneWidget);
      await tapVisible(tester, find.text('Buat artikel'));
      expect(formCategories, 1);
      final submit = find.text('Kirim untuk review');
      expect(find.text('Terbitkan'), findsNothing);
      await tapVisible(tester, submit);
      expect(find.text('Judul wajib diisi.'), findsOneWidget);
      expect(find.text('Isi artikel wajib diisi.'), findsOneWidget);
      expect(find.text('Pilih kategori artikel.'), findsOneWidget);
      expect(posts, 0);

      await enter(tester, 'title', 'Panduan kompos');
      await enter(tester, 'content', 'Isi lengkap artikel');
      await selectCategory(tester);
      await tapVisible(tester, find.text('Daur ulang'));
      await enter(tester, 'new_tags', 'Kompos, kompos');
      await tapVisible(tester, submit);
      expect(find.text('Nama tag baru tidak boleh berulang.'), findsOneWidget);
      expect(posts, 0);

      await enter(tester, 'new_tags', 'kompos');
      await tapVisible(tester, submit);
      expect(find.text('Judul ditolak server.'), findsOneWidget);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(posts, 2);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Kirim untuk review'),
            )
            .onPressed,
        isNull,
      );
      created = true;
      pending.complete(
        jsonResponse(
          ownedJson(title: 'Panduan kompos', status: 'PENDING'),
          201,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Menunggu review (1)'), findsOneWidget);
      expect(find.text('Panduan kompos'), findsOneWidget);
      expect(mineGets, 2);
      expect(statsGets, 2);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 artikel milikmu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'admin edits published article and deletes using the refreshed slug',
    (tester) async {
      var slug = 'lama';
      var name = 'Judul lama';
      var deleted = false;
      var deny = true;
      var deletes = 0;
      final mutations = <String>[];
      await pumpAuthor(
        tester,
        (request) async {
          if (request.method == 'PUT') {
            mutations.add('PUT ${request.url.path}');
            expect(
              jsonDecode(request.body),
              containsPair('status', 'PUBLISHED'),
            );
            expect(jsonDecode(request.body), containsPair('clear_image', true));
            // The existing tag need not be present in the public tag lookup.
            expect(jsonDecode(request.body), containsPair('tags', [9]));
            slug = 'baru';
            name = 'Judul baru';
            return jsonResponse(
              ownedJson(slug: slug, title: name, status: 'PUBLISHED'),
            );
          }
          if (request.method == 'DELETE') {
            deletes++;
            mutations.add('DELETE ${request.url.path}');
            if (deny) return jsonResponse({'detail': 'Akses ditolak.'}, 403);
            deleted = true;
            return http.Response('', 204);
          }
          if (request.url.path.endsWith('/mine/')) {
            return jsonResponse(
              mineJson([
                if (!deleted)
                  ownedJson(slug: slug, title: name, status: 'PUBLISHED'),
              ], published: deleted ? 0 : 1),
            );
          }
          if (request.url.path.contains('/detail/')) {
            return jsonResponse({
              ...detailJson(slug: slug, title: name),
              'tags': [
                {'id': 9, 'name': 'Tag lama', 'slug': 'tag-lama'},
              ],
              'image_url': '/media/foto.png',
            });
          }
          return metadata(request) ?? jsonResponse([]);
        },
        admin: true,
        home: (api) => MyArticlesScreen(api: api, onChanged: () {}),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Edit'));
      expect(find.text('Judul lama'), findsOneWidget);
      expect(find.text('Tag lama'), findsOneWidget);
      expect(find.text(detailJson()['content'] as String), findsOneWidget);
      await enter(tester, 'title', 'Judul baru');
      await tapVisible(tester, find.text('Hapus gambar'));
      await tapVisible(tester, find.text('Terbitkan'));
      expect(find.text('Judul baru'), findsOneWidget);
      expect(mutations, ['PUT /api/v1/articles/detail/lama/']);

      await tapVisible(tester, find.widgetWithText(TextButton, 'Hapus'));
      expect(find.text('Hapus artikel?'), findsOneWidget);
      await tapVisible(tester, find.text('Nggak jadi'));
      expect(deletes, 0);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Hapus'));
      await tapVisible(tester, find.widgetWithText(AppButton, 'Hapus'));
      expect(find.text('Akses ditolak.'), findsOneWidget);
      expect(find.text('Judul baru'), findsOneWidget);

      deny = false;
      await tapVisible(tester, find.widgetWithText(TextButton, 'Hapus'));
      await tapVisible(tester, find.widgetWithText(AppButton, 'Hapus'));
      expect(mutations, [
        'PUT /api/v1/articles/detail/lama/',
        'DELETE /api/v1/articles/detail/baru/',
        'DELETE /api/v1/articles/detail/baru/',
      ]);
      expect(find.text('Kamu belum punya artikel.'), findsOneWidget);
      expect(find.text('Terbit (0)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'supports file selection, canceling selection, and saving a draft',
    (tester) async {
      var picks = 0;
      var posts = 0;
      await pumpAuthor(
        tester,
        (request) async {
          if (request.method == 'POST') {
            posts++;
            expect(
              request.headers['content-type'],
              startsWith('multipart/form-data'),
            );
            expect(
              latin1.decode(request.bodyBytes),
              contains('name="image"; filename="pengganti.png"'),
            );
            expect(
              latin1.decode(request.bodyBytes),
              contains('name="status"\r\n\r\nDRAFT'),
            );
            return jsonResponse({
              'image': ['Gambar tidak lolos validasi server.'],
            }, 400);
          }
          return metadata(request) ?? jsonResponse([]);
        },
        home: (api) => ArticleEditorScreen(
          api: api,
          pickImage: () async {
            picks++;
            return ArticleImage(
              name: picks == 1 ? 'lokal.png' : 'pengganti.png',
              bytes: pngBytes,
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      await enter(tester, 'title', 'Draf dengan gambar');
      await enter(tester, 'content', 'Isi artikel');
      await selectCategory(tester);
      await tapVisible(tester, find.text('Pilih gambar'));
      expect(find.text('Batalkan pilihan'), findsOneWidget);
      final preview = find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is MemoryImage,
      );
      expect(preview, findsOneWidget);
      await tapVisible(tester, find.text('Batalkan pilihan'));
      expect(find.text('Batalkan pilihan'), findsNothing);
      expect(preview, findsNothing);
      await tapVisible(tester, find.text('Pilih gambar'));
      expect(preview, findsOneWidget);
      await tapVisible(tester, find.text('Simpan draf'));
      expect(find.text('Gambar tidak lolos validasi server.'), findsOneWidget);
      expect(picks, 2);
      expect(posts, 1);
    },
  );

  testWidgets(
    'guest catalog does not expose My Articles or request private data',
    (tester) async {
      final paths = <String>[];
      await pumpAuthor(tester, (request) async {
        paths.add(request.url.path);
        return metadata(request) ?? jsonResponse([]);
      }, guest: true);
      await tester.pumpAndSettle();
      expect(find.text('Artikel Saya'), findsNothing);
      expect(paths, isNot(contains('/api/v1/articles/mine/')));
    },
  );
}
