import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/features/articles/screens/article_detail_screen.dart';
import 'package:selaras_mobile/features/challenges/screens/challenge_detail_screen.dart';

import 'support/fake_backend.dart';
import 'support/fake_home.dart';

const _wait = Duration(milliseconds: 400);

void main() {
  late FakeBackend backend;
  late FakeHome server;

  setUp(() {
    backend = FakeBackend();
    server = FakeHome(backend);
  });

  Future<void> openSearch(WidgetTester tester, {bool guest = false}) async {
    await pumpApp(
      tester,
      backend: backend,
      session: guest ? null : savedSession(),
      guest: guest,
      size: const Size(420, 2000),
    );
    await tester.tap(find.byKey(const Key('home-search')));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('search-field')), text);
    await tester.pump();
  }

  Future<void> typeAndWait(WidgetTester tester, String text) async {
    await type(tester, text);
    await tester.pump(_wait);
    await tester.pumpAndSettle();
  }

  group('debounce', () {
    testWidgets('asks once the typing pauses, not at every letter', (
      tester,
    ) async {
      await openSearch(tester);

      for (final text in ['ko', 'kom', 'komp', 'kompo']) {
        await type(tester, text);
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(server.searches, isEmpty);

      await tester.pump(_wait);
      await tester.pumpAndSettle();

      expect(server.searches, ['kompo']);
    });

    testWidgets('does not ask for a single letter', (tester) async {
      await openSearch(tester);

      await typeAndWait(tester, 'k');

      expect(server.searches, isEmpty);
    });

    testWidgets('does not ask again for the same words', (tester) async {
      await openSearch(tester);

      await typeAndWait(tester, 'kompos');
      await typeAndWait(tester, 'kompos ');
      await typeAndWait(tester, ' kompos');

      expect(server.searches, ['kompos']);
    });

    testWidgets('asking again after a different search works', (tester) async {
      await openSearch(tester);

      await typeAndWait(tester, 'kompos');
      await typeAndWait(tester, 'plastik');

      expect(server.searches, ['kompos', 'plastik']);
      expect(find.text('Seminggu tanpa plastik'), findsOneWidget);
      expect(find.text('Kompos untuk pemula'), findsNothing);
    });

    testWidgets('clearing cancels what was about to be asked', (tester) async {
      await openSearch(tester);

      await type(tester, 'kompos');
      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pump(_wait);
      await tester.pumpAndSettle();

      expect(server.searches, isEmpty);
    });

    testWidgets('leaving the page cancels it too', (tester) async {
      await openSearch(tester);

      await type(tester, 'kompos');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pump(_wait);
      await tester.pumpAndSettle();

      expect(server.searches, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('results', () {
    testWidgets('lists articles by title and challenges by name', (
      tester,
    ) async {
      await openSearch(tester);

      await typeAndWait(tester, 'kompos');

      expect(find.text('Artikel yang cocok'), findsOneWidget);
      expect(find.text('Kompos untuk pemula'), findsOneWidget);
      expect(find.text('Kompos'), findsOneWidget);
      expect(find.text('Challenge yang cocok'), findsNothing);

      await typeAndWait(tester, 'plastik');
      expect(find.text('Challenge yang cocok'), findsOneWidget);
      expect(find.text('Seminggu tanpa plastik'), findsOneWidget);
      expect(find.text('3 hari lagi'), findsOneWidget);
      expect(find.text('Artikel yang cocok'), findsNothing);
    });

    testWidgets('keeps offering the pages that match, above them', (
      tester,
    ) async {
      await openSearch(tester);

      await typeAndWait(tester, 'artikel');

      // The Artikel page itself is still there to jump to
      expect(find.text('Hasil'), findsOneWidget);
      expect(find.text('Baca dan tulis artikel hijau'), findsOneWidget);
    });

    testWidgets('opens an article, and back is Beranda', (tester) async {
      await openSearch(tester);
      await typeAndWait(tester, 'kompos');

      await tester.tap(find.text('Kompos untuk pemula'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ArticleDetailScreen>(find.byType(ArticleDetailScreen))
            .slug,
        'kompos-untuk-pemula',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Akses cepat'), findsOneWidget);
    });

    testWidgets('opens a challenge', (tester) async {
      await openSearch(tester);
      await typeAndWait(tester, 'plastik');

      await tester.tap(find.text('Seminggu tanpa plastik'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ChallengeDetailScreen>(find.byType(ChallengeDetailScreen))
            .slug,
        'tanpa-plastik',
      );
    });

    testWidgets('guests can search content too', (tester) async {
      await openSearch(tester, guest: true);

      await typeAndWait(tester, 'kompos');

      expect(find.text('Kompos untuk pemula'), findsOneWidget);
      expect(server.searches.single, 'kompos');
      expect(
        backend.requests
            .where((r) => r.url.path.endsWith('/search/'))
            .single
            .headers
            .containsKey('Authorization'),
        isFalse,
      );
    });

    testWidgets('says nothing was found only when everything came back empty', (
      tester,
    ) async {
      await openSearch(tester);

      await type(tester, 'zzzzzz');
      expect(find.text('Nggak ketemu'), findsNothing);
      await tester.pump(_wait);
      await tester.pumpAndSettle();

      expect(find.text('Nggak ketemu'), findsOneWidget);
    });

    testWidgets('clearing brings back the suggestions', (tester) async {
      await openSearch(tester);
      await typeAndWait(tester, 'kompos');

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('Artikel yang cocok'), findsNothing);
      expect(find.text('Yang sering dicari'), findsOneWidget);
    });
  });

  group('waiting and failing', () {
    testWidgets('shows that it is looking while it waits', (tester) async {
      server.holdSearch['kompos'] = Completer<void>();
      await openSearch(tester);

      await type(tester, 'kompos');
      expect(find.byKey(const Key('search-loading')), findsOneWidget);
      await tester.pump(_wait);
      expect(find.byKey(const Key('search-loading')), findsOneWidget);

      server.holdSearch['kompos']!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search-loading')), findsNothing);
      expect(find.text('Kompos untuk pemula'), findsOneWidget);
    });

    testWidgets('a slow answer to an old search does not replace the new', (
      tester,
    ) async {
      final slow = server.holdSearch['kompos'] = Completer<void>();
      await openSearch(tester);

      await type(tester, 'kompos');
      await tester.pump(_wait);
      await typeAndWait(tester, 'plastik');
      expect(find.text('Seminggu tanpa plastik'), findsOneWidget);

      slow.complete();
      await tester.pumpAndSettle();

      expect(find.text('Seminggu tanpa plastik'), findsOneWidget);
      expect(find.text('Kompos untuk pemula'), findsNothing);
    });

    testWidgets('says so when the server cannot be reached, and retries', (
      tester,
    ) async {
      server.searchBroken = true;
      await openSearch(tester);

      await typeAndWait(tester, 'kompos');

      expect(find.text('Pencarian lagi sibuk.'), findsOneWidget);
      expect(find.text('Nggak ketemu'), findsNothing);

      server.searchBroken = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Pencarian lagi sibuk.'), findsNothing);
      expect(find.text('Kompos untuk pemula'), findsOneWidget);
    });

    testWidgets('pages still work when the server does not', (tester) async {
      server.searchBroken = true;
      await openSearch(tester);

      await typeAndWait(tester, 'donasi');

      expect(find.text('Dukung kampanye lingkungan'), findsOneWidget);
    });
  });

  group('trending on the search page', () {
    testWidgets('is offered before anything is typed', (tester) async {
      await openSearch(tester);

      expect(find.text('Lagi ramai'), findsOneWidget);
      expect(find.text('Feed terpopuler'), findsOneWidget);
      expect(find.text('Seminggu naik sepeda ke kampus'), findsOneWidget);
    });

    testWidgets('goes away while searching', (tester) async {
      await openSearch(tester);

      await typeAndWait(tester, 'kompos');

      expect(find.text('Lagi ramai'), findsNothing);
      expect(find.text('Feed terpopuler'), findsNothing);
    });
  });
}
