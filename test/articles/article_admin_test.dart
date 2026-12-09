import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:selaras_mobile/features/articles/screens/category_management_screen.dart';
import 'package:selaras_mobile/features/articles/widgets/article_theme.dart';

import '../support/fake_backend.dart';
import 'fixtures.dart';
import 'my_articles_screen_test.dart' show pumpAuthor, tapVisible, metadata;

import 'package:selaras_mobile/core/widgets/app_button.dart';

http.Response? common(http.Request request) {
  if (request.url.path.endsWith('/stats/')) {
    return jsonResponse({'mine': 0, 'read': 0});
  }
  return metadata(request);
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  if (!finder.hitTestable().evaluate().any((_) => true)) {
    await tester.scrollUntilVisible(
      finder.hitTestable(),
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
}

Future<void> tapReview(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('formats dates with Indonesian month names', () {
    expect(formatArticleDate(DateTime(2026, 8, 3)), '3 Agu 2026');
    expect(formatArticleDate(DateTime(2026, 10, 21)), '21 Okt 2026');
  });

  testWidgets('member retains My Articles and cannot access an admin route', (
    tester,
  ) async {
    final paths = <String>[];
    await pumpAuthor(tester, (request) async {
      paths.add(request.url.path);
      return common(request) ?? jsonResponse([]);
    });
    await tester.pumpAndSettle();
    expect(find.text('Artikel Saya'), findsOneWidget);
    expect(find.text('Review artikel'), findsNothing);
    expect(find.text('Kelola kategori'), findsNothing);
    expect(
      paths,
      isNot(contains('/api/v1/articles/categories/?scope=management')),
    );
  });

  testWidgets('restricted management route makes no request for a guest', (
    tester,
  ) async {
    var requests = 0;
    await pumpAuthor(
      tester,
      (_) async {
        requests++;
        return jsonResponse([]);
      },
      guest: true,
      home: (api) => CategoryManagementScreen(api: api, onChanged: () {}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Halaman ini khusus admin.'), findsOneWidget);
    expect(find.text('Tambah kategori'), findsNothing);
    expect(requests, 0);
  });

  testWidgets(
    'admin opens the pending article, validates reject note, and refreshes the queue on approve',
    (tester) async {
      final post = Completer<http.Response>();
      var reviews = 0;
      var queueGets = 0;
      var catalogGets = 0;
      var approved = false;
      await pumpAuthor(tester, (request) async {
        expect(request.headers['Authorization'], 'Token token-1');
        if (request.url.path.endsWith('/review/')) {
          reviews++;
          expect(request.method, 'POST');
          expect(jsonDecode(request.body), {
            'decision': 'approve',
            'review_note': '',
          });
          return post.future;
        }
        if (request.url.path.contains('/detail/')) {
          return jsonResponse(detailJson());
        }
        if (request.url.queryParameters['status'] == 'PENDING') {
          queueGets++;
          return jsonResponse([if (!approved) articleJson()]);
        }
        final response = common(request);
        if (response != null) return response;
        catalogGets++;
        return jsonResponse([]);
      }, admin: true);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Review artikel'));
      await tapVisible(tester, find.text('Panduan hidup hijau'));
      expect(find.byType(SelectableText), findsOneWidget);

      final reject = find.widgetWithText(OutlinedButton, 'Kembalikan');

      await tapReview(tester, reject);
      expect(
        find.text('Catatan wajib diisi jika artikel dikembalikan.'),
        findsOneWidget,
      );
      expect(reviews, 0);
      final note = find.widgetWithText(TextField, 'Catatan review');
      await tester.ensureVisible(note);
      await tester.enterText(note, List.filled(1001, 'a').join());
      await tapReview(tester, reject);
      expect(find.text('Catatan maksimal 1000 karakter.'), findsOneWidget);
      await tester.enterText(note, '');

      final publish = find.widgetWithText(FilledButton, 'Terbitkan');
      await tapReview(tester, publish);
      expect(find.text('Terbitkan artikel?'), findsOneWidget);
      await tapVisible(tester, find.text('Nggak jadi'));
      expect(reviews, 0);
      await tapReview(tester, publish);
      final submit = find.widgetWithText(AppButton, 'Terbitkan');
      await tester.tap(submit);
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();
      expect(reviews, 1);
      approved = true;
      post.complete(jsonResponse({'status': 'PUBLISHED'}));
      await tester.pumpAndSettle();
      expect(
        find.text('Tidak ada artikel yang menunggu review.'),
        findsOneWidget,
      );
      expect(queueGets, 2);
      expect(catalogGets, 2);
      expect(tester.takeException(), isNull);
    },
  );

  for (final conflict in [false, true]) {
    testWidgets(
      'rejects with a note and handles ${conflict ? 'a review conflict' : 'success'}',
      (tester) async {
        var queue = 0;
        await pumpAuthor(tester, (request) async {
          if (request.url.path.endsWith('/review/')) {
            expect(jsonDecode(request.body), {
              'decision': 'reject',
              'review_note': 'Tambahkan rujukan.',
            });
            return conflict
                ? jsonResponse({
                    'detail': 'Artikel ini tidak sedang menunggu review.',
                  }, 409)
                : jsonResponse({'status': 'REJECTED'});
          }
          if (request.url.path.contains('/detail/')) {
            return jsonResponse(detailJson());
          }
          if (request.url.queryParameters['status'] == 'PENDING') {
            return jsonResponse([if (++queue == 1) articleJson()]);
          }
          return common(request) ?? jsonResponse([]);
        }, admin: true);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Review artikel'));
        await tapVisible(tester, find.text('Panduan hidup hijau'));
        final note = find.widgetWithText(TextField, 'Catatan review');
        await scrollTo(tester, note);
        await tester.enterText(note, '  Tambahkan rujukan.  ');
        await tapReview(
          tester,
          find.widgetWithText(OutlinedButton, 'Kembalikan'),
        );
        await tapVisible(tester, find.widgetWithText(AppButton, 'Kembalikan'));
        expect(
          find.text('Tidak ada artikel yang menunggu review.'),
          findsOneWidget,
        );
        expect(
          find.text(
            conflict
                ? 'Artikel ini tidak sedang menunggu review.'
                : 'Artikel dikembalikan untuk revisi.',
          ),
          findsOneWidget,
        );
        expect(queue, 2);
      },
    );
  }

  testWidgets(
    'category create, rename and delete use scoped data and handle HTTP 409',
    (tester) async {
      var name = 'Kompos';
      var exists = false;
      var denyDelete = true;
      var managementGets = 0;
      var refreshes = 0;
      final writes = <String>[];
      await pumpAuthor(
        tester,
        (request) async {
          expect(request.headers['Authorization'], 'Token token-1');
          if (request.method == 'GET') {
            expect(request.url.queryParameters, {'scope': 'management'});
            if (++managementGets == 1) return jsonResponse({}, 503);
            return jsonResponse([
              {
                'id': 1,
                'name': 'Lingkungan',
                'slug': 'lingkungan',
                'total': 5,
                'published': 3,
              },
              if (exists)
                {
                  'id': 2,
                  'name': name,
                  'slug': 'kompos',
                  'total': 0,
                  'published': 0,
                },
            ]);
          }
          writes.add('${request.method} ${request.url.path}');
          if (request.method == 'DELETE') {
            if (denyDelete) {
              return jsonResponse({'detail': 'Masih dipakai.'}, 409);
            }
            exists = false;
            return http.Response('', 204);
          }
          final payload = jsonDecode(request.body) as Map;
          name = payload['name'] as String;
          exists = true;
          return jsonResponse({
            'id': 2,
            'name': name,
            'slug': 'kompos',
          }, request.method == 'POST' ? 201 : 200);
        },
        admin: true,
        home: (api) =>
            CategoryManagementScreen(api: api, onChanged: () => refreshes++),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('HTTP 503'), findsOneWidget);
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text('5 artikel · 3 terbit'), findsOneWidget);
      expect(find.text('Dipakai'), findsOneWidget);
      await tapVisible(tester, find.text('Tambah kategori'));
      await tapVisible(tester, find.text('Simpan'));
      expect(find.text('Nama kategori wajib diisi.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), ' Kompos ');
      await tapVisible(tester, find.text('Simpan'));
      expect(find.text('Kompos'), findsOneWidget);
      await tapVisible(tester, find.text('Ganti nama').last);
      await tester.enterText(find.byType(TextFormField), 'Kompos rumah');
      await tapVisible(tester, find.text('Simpan'));
      expect(find.text('Kompos rumah'), findsOneWidget);

      final delete = find.widgetWithText(TextButton, 'Hapus');
      await tapVisible(tester, delete);
      await tapVisible(tester, find.widgetWithText(AppButton, 'Hapus'));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Kompos rumah'), findsOneWidget);
      expect(refreshes, 2);
      denyDelete = false;
      await tapVisible(tester, delete);
      await tapVisible(tester, find.widgetWithText(AppButton, 'Hapus'));
      expect(find.text('Kompos rumah'), findsNothing);
      expect(refreshes, 3);
      expect(writes, [
        'POST /api/v1/articles/categories/',
        'PATCH /api/v1/articles/categories/2/',
        'DELETE /api/v1/articles/categories/2/',
        'DELETE /api/v1/articles/categories/2/',
      ]);
      expect(tester.takeException(), isNull);
    },
  );
}
