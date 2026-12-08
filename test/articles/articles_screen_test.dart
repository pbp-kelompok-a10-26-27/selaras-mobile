import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/articles/data/article_api.dart';
import 'package:selaras_mobile/features/articles/screens/articles_screen.dart';

import '../support/fake_backend.dart';
import 'fixtures.dart';

Future<void> pumpCatalog(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler,
) async {
  final auth = AuthController(
    api: FakeBackend().api,
    store: MemorySessionStore(savedSession()),
  );
  await auth.restore();
  addTearDown(auth.dispose);
  await tester.binding.setSurfaceSize(const Size(320, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: ArticlesScreen(
          api: ArticleApi(clientFactory: () => MockClient(handler)),
        ),
      ),
    ),
  );
}

http.Response? taxonomy(http.Request request) {
  if (request.url.path.endsWith('/categories/')) {
    return jsonResponse([categoryJson]);
  }
  if (request.url.path.endsWith('/tags/')) return jsonResponse([tagJson]);
  return null;
}

void main() {
  testWidgets('shows the catalog, applies slug filters, resets and refreshes', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    await pumpCatalog(tester, (request) async {
      expect(request.headers['Authorization'], 'Token token-1');
      final lookup = taxonomy(request);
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
      final lookup = taxonomy(request);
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
      final lookup = taxonomy(request);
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
}
