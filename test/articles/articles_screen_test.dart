import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/features/accounts/screens/login_screen.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/articles/data/article_api.dart';
import 'package:selaras_mobile/features/articles/screens/articles_screen.dart';

import '../support/fake_backend.dart';
import 'fixtures.dart';

Future<AuthController> pumpCatalog(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler, {
  bool guest = false,
}) async {
  final auth = AuthController(
    api: FakeBackend().api,
    store: MemorySessionStore(guest ? null : savedSession()),
  );
  await auth.restore();
  if (guest) auth.continueAsGuest();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  addTearDown(auth.dispose);
  await tester.binding.setSurfaceSize(const Size(320, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        routes: {AppRoutes.login: (_) => const LoginScreen()},
        home: ArticlesScreen(
          api: ArticleApi(clientFactory: () => MockClient(handler)),
        ),
      ),
    ),
  );
  return auth;
}

http.Response? catalogMetadata(http.Request request) {
  if (request.url.path.endsWith('/stats/')) {
    return jsonResponse({'read': 1, 'mine': 0});
  }
  if (request.url.path.endsWith('/categories/')) {
    return jsonResponse([categoryJson]);
  }
  if (request.url.path == '/api/v1/articles/tags/') {
    return jsonResponse([tagJson]);
  }
  return null;
}

void main() {
  testWidgets('shows the catalog, applies slug filters, resets and refreshes', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    await pumpCatalog(tester, (request) async {
      expect(request.headers['Authorization'], 'Token token-1');
      final lookup = catalogMetadata(request);
      if (lookup != null) return lookup;
      queries.add(request.url.queryParameters);
      return jsonResponse(
        request.url.queryParameters.containsKey('tag') ? [] : [articleJson()],
      );
    });
    await tester.pumpAndSettle();

    expect(find.text('Panduan hidup hijau'), findsOneWidget);
    expect(
      find.text('Langkah sederhana untuk mengurangi sampah.'),
      findsOneWidget,
    );
    expect(find.textContaining('Rani'), findsOneWidget);
    expect(find.text('Lingkungan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Filter kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lingkungan').last);
    await tester.pumpAndSettle();
    expect(queries.last, {'category': 'lingkungan'});

    await tester.tap(find.byTooltip('Filter tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daur ulang'));
    await tester.pumpAndSettle();
    expect(queries.last, {'category': 'lingkungan', 'tag': 'daur-ulang'});
    expect(find.text('Tidak ada artikel yang cocok.'), findsOneWidget);

    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(queries.last, isEmpty);
    expect(find.text('Panduan hidup hijau'), findsOneWidget);

    final beforeRefresh = queries.length;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 430));
    await tester.pumpAndSettle();
    expect(queries, hasLength(beforeRefresh + 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('debounces search and ignores superseded responses', (
    tester,
  ) async {
    final first = Completer<http.Response>();
    final second = Completer<http.Response>();
    final searches = <String?>[];
    await pumpCatalog(tester, (request) async {
      final lookup = catalogMetadata(request);
      if (lookup != null) return lookup;
      final search = request.url.queryParameters['search'];
      searches.add(search);
      if (search == null) return first.future;
      if (search == 'kompos') return second.future;
      return jsonResponse([articleJson(title: 'Artikel terbaru')]);
    });
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'kom');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'kompos');
    first.complete(jsonResponse([articleJson(title: 'Artikel lama')]));
    await tester.pump(const Duration(milliseconds: 349));
    expect(searches, [null]);
    expect(find.text('Artikel lama'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(searches, [null, 'kompos']);

    await tester.enterText(find.byType(TextField), 'daun');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Artikel terbaru'), findsOneWidget);
    second.complete(jsonResponse([articleJson(title: 'Artikel kompos')]));
    await tester.pumpAndSettle();
    expect(find.text('Artikel kompos'), findsNothing);
    expect(find.text('Artikel terbaru'), findsOneWidget);
  });

  testWidgets('shows an error and retries the current article request', (
    tester,
  ) async {
    var attempts = 0;
    await pumpCatalog(tester, (request) async {
      final lookup = catalogMetadata(request);
      if (lookup != null) return lookup;
      if (++attempts == 1) throw http.ClientException('offline');
      return jsonResponse([articleJson()]);
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Panduan hidup hijau'), findsOneWidget);
  });

  testWidgets('opens details, retries loading, and follows a related article', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var detailAttempts = 0;
    await pumpCatalog(tester, (request) async {
      final metadata = catalogMetadata(request);
      if (metadata != null) return metadata;
      switch (request.url.path) {
        case '/api/v1/articles/detail/panduan-hidup-hijau/':
          if (++detailAttempts == 1) return pending.future;
          return jsonResponse(
            detailJson(
              related: [
                {
                  ...articleJson(title: 'Kompos di rumah'),
                  'slug': 'tags',
                  'read_by_me': false,
                },
              ],
            ),
          );
        case '/api/v1/articles/detail/tags/':
          return jsonResponse(
            detailJson(slug: 'tags', title: 'Artikel kompos lengkap'),
          );
        default:
          return jsonResponse([articleJson()]);
      }
    });
    await openArticle(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(
      jsonResponse({'detail': 'Artikel belum dapat dimuat.'}, 404),
    );
    await tester.pumpAndSettle();
    expect(find.text('Artikel belum dapat dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan hidup hijau'), findsOneWidget);
    expect(find.text('Lingkungan'), findsOneWidget);
    expect(find.text('Daur ulang'), findsOneWidget);
    expect(find.textContaining('Rani'), findsOneWidget);
    expect(find.textContaining('4 menit baca'), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      detailJson()['content'],
    );
    await revealInReader(tester, 'Kompos di rumah');
    await tester.tap(find.text('Kompos di rumah'));
    await tester.pumpAndSettle();
    expect(find.text('Artikel kompos lengkap'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Artikel terkait'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'guards pending and repeated submissions and refreshes catalog statistics',
    (tester) async {
      final pending = Completer<http.Response>();
      var posts = 0;
      var statsGets = 0;
      var read = false;
      await pumpCatalog(tester, (request) async {
        expect(request.headers['Authorization'], 'Token token-1');
        switch (request.url.path) {
          case '/api/v1/articles/stats/':
            statsGets++;
            return jsonResponse({'read': read ? 3 : 2, 'mine': 5});
          case '/api/v1/articles/detail/panduan-hidup-hijau/':
            return jsonResponse(detailJson(read: read));
          case '/api/v1/articles/panduan-hidup-hijau/finished/':
            expect(request.method, 'POST');
            posts++;
            return pending.future;
          default:
            return catalogMetadata(request) ??
                jsonResponse([
                  {...articleJson(), 'read_by_me': false},
                ]);
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('2 artikel dibaca'), findsOneWidget);
      expect(find.text('5 artikel milikmu'), findsOneWidget);
      await openArticle(tester);
      await tester.pumpAndSettle();
      await revealInReader(tester, 'Selesai membaca');
      await tester.tap(find.text('Selesai membaca'));
      await tester.tap(find.text('Selesai membaca'));
      await tester.pumpAndSettle();
      expect(posts, 1);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await openArticle(tester);
      await tester.pumpAndSettle();
      await revealInReader(tester, 'Menyimpan…');
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      read = true;
      pending.complete(
        jsonResponse({'read': true, 'created': true, 'total_read': 3}, 201),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sudah dibaca'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(statsGets, 2);
      expect(find.text('3 artikel dibaca'), findsOneWidget);
      expect(find.text('Sudah dibaca'), findsOneWidget);
      await openArticle(tester);
      await tester.pumpAndSettle();
      await revealInReader(tester, 'Sudah dibaca');
      expect(posts, 1);
    },
  );

  testWidgets(
    'keeps the article open after a failed write and shows success after retry',
    (tester) async {
      var posts = 0;
      await pumpCatalog(tester, (request) async {
        if (request.method == 'POST') {
          if (++posts == 1) throw http.ClientException('offline');
          return jsonResponse({
            'read': true,
            'created': false,
            'total_read': 1,
          });
        }
        if (request.url.path.contains('/detail/')) {
          return jsonResponse(detailJson());
        }
        return catalogMetadata(request) ?? jsonResponse([articleJson()]);
      });
      await openArticle(tester);
      await tester.pumpAndSettle();
      await revealInReader(tester, 'Selesai membaca');
      await tester.tap(find.text('Selesai membaca'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
      await revealInReader(tester, 'Selesai membaca');
      await tester.tap(find.text('Selesai membaca'));
      await tester.pumpAndSettle();
      expect(find.text('Artikel ditandai sudah dibaca.'), findsOneWidget);
      expect(find.text('Sudah dibaca'), findsOneWidget);
      expect(posts, 2);
    },
  );

  testWidgets(
    'guest reads articles and opens the existing login without posting',
    (tester) async {
      final requests = <http.Request>[];
      await pumpCatalog(tester, (request) async {
        requests.add(request);
        if (request.url.path.contains('/detail/')) {
          return jsonResponse(detailJson());
        }
        return catalogMetadata(request) ?? jsonResponse([articleJson()]);
      }, guest: true);
      await openArticle(tester);
      await tester.pumpAndSettle();
      await revealInReader(tester, 'Selesai membaca');
      await tester.tap(find.text('Selesai membaca'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        requests.every(
          (request) =>
              request.method == 'GET' &&
              request.headers['Authorization'] == null &&
              !request.url.path.endsWith('/stats/'),
        ),
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Selesai membaca'), findsOneWidget);
    },
  );

  testWidgets(
    'stats errors are retryable and session changes clear prior reading state',
    (tester) async {
      var statsGets = 0;
      final auth = await pumpCatalog(tester, (request) async {
        if (request.url.path.endsWith('/stats/')) {
          if (++statsGets == 1) return jsonResponse({}, 503);
          return jsonResponse({'read': 8, 'mine': 2});
        }
        return catalogMetadata(request) ??
            jsonResponse([
              {
                ...articleJson(),
                'read_by_me': request.headers['Authorization'] != null,
              },
            ]);
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('HTTP 503'), findsOneWidget);
      await tester.tap(find.text('Muat ulang statistik'));
      await tester.pumpAndSettle();
      expect(find.text('8 artikel dibaca'), findsOneWidget);
      expect(find.text('Sudah dibaca'), findsOneWidget);
      await auth.logout();
      auth.continueAsGuest();
      await tester.pumpAndSettle();
      expect(find.text('Statistik bacaan'), findsNothing);
      expect(find.text('Sudah dibaca'), findsNothing);
      expect(statsGets, 2);
    },
  );

  testWidgets(
    'expires a rejected token and ignores old stats arriving after sign-out',
    (tester) async {
      final privateStats = Completer<http.Response>();
      final detailTokens = <String?>[];
      var posts = 0;
      final auth = await pumpCatalog(tester, (request) async {
        final token = request.headers['Authorization'];
        if (request.url.path.endsWith('/stats/')) return privateStats.future;
        if (request.method == 'POST') {
          posts++;
          return jsonResponse({'detail': 'Token tidak valid.'}, 401);
        }
        if (request.url.path.contains('/detail/')) {
          detailTokens.add(token);
          return jsonResponse(detailJson());
        }
        return catalogMetadata(request) ?? jsonResponse([articleJson()]);
      });
      // Stats are still loading, so advance the route without waiting for idle.
      await tester.pump();
      final title = find.text('Panduan hidup hijau');
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await revealInReader(tester, 'Selesai membaca');
      await tester.tap(find.text('Selesai membaca'));
      await tester.pumpAndSettle();

      expect(posts, 1);
      expect(auth.status, AuthStatus.signedOut);
      expect(detailTokens, ['Token token-1', null]);
      expect(find.textContaining('Sesi kamu sudah berakhir.'), findsOneWidget);
      privateStats.complete(jsonResponse({'read': 99, 'mine': 90}));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Statistik bacaan'), findsNothing);
      expect(find.text('99 artikel dibaca'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> openArticle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  final title = find.text('Panduan hidup hijau');
  await tester.ensureVisible(title);
  await tester.tap(title);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> revealInReader(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
}
