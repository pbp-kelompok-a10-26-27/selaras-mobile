import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';
import 'support/fake_notifications.dart';

Finder title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Finder tab(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Finder tile(String id) => find.byKey(Key('notification-$id'));

Finder unreadDot(String id) => find.descendant(
  of: tile(id),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.label == 'Belum dibaca',
  ),
);

/// The number on the bell, if it shows one.
String? badge(WidgetTester tester) {
  final label = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.byKey(const Key('unread-badge')),
  );
  return label.evaluate().isEmpty
      ? null
      : tester.widget<Text>(label.first).data;
}

void main() {
  late FakeBackend backend;
  late FakeNotifications server;

  setUp(() {
    backend = FakeBackend();
    server = FakeNotifications(backend);
  });

  Future<void> openInbox(
    WidgetTester tester, {
    Size size = const Size(420, 2000),
  }) async {
    await pumpApp(
      tester,
      backend: backend,
      session: savedSession(),
      size: size,
    );
    await tapAndSettle(tester, tab('Notifikasi'));
  }

  group('bell badge', () {
    testWidgets('shows the unread count on every tab', (tester) async {
      await pumpApp(tester, backend: backend, session: savedSession());
      expect(badge(tester), '2');

      await tapAndSettle(tester, tab('Bantuan'));
      expect(badge(tester), '2');
    });

    testWidgets('stops at 99+ and is hidden at zero', (tester) async {
      server.notes.addAll([
        for (var i = 0; i < 120; i++) FakeNote(id: 'x$i', title: 'x'),
      ]);
      await openInbox(tester);
      expect(badge(tester), '99+');

      await tapAndSettle(tester, find.text('Tandai semua dibaca'));
      await tapAndSettle(tester, find.text('Ya, tandai'));
      expect(badge(tester), isNull);
    });

    testWidgets('guests are not asked about', (tester) async {
      await pumpApp(tester, backend: backend, guest: true);

      expect(badge(tester), isNull);
      expect(server.calls, isEmpty);
    });
  });

  group('inbox', () {
    testWidgets('lists notifications grouped by day', (tester) async {
      await openInbox(tester);

      expect(title('Notifikasi'), findsOneWidget);
      expect(find.text('2 belum dibaca'), findsOneWidget);
      expect(find.text('Hari ini'), findsWidgets);
      expect(find.text('Lebih lama'), findsOneWidget);
      expect(find.text('Budi menyukai postinganmu'), findsOneWidget);
      expect(find.text('5 menit lalu'), findsOneWidget);
      expect(unreadDot('n-like'), findsOneWidget);
      expect(unreadDot('n-removed'), findsNothing);
    });

    testWidgets('opening one marks it read and shows all of it', (
      tester,
    ) async {
      await openInbox(tester);

      await tapAndSettle(tester, tile('n-like'));

      expect(find.text('Postingan disukai'), findsOneWidget);
      expect(find.text('Dari Budi Santoso'), findsOneWidget);
      expect(server.calls, contains('POST n-like/read/'));
      expect(badge(tester), '1');

      await tapAndSettle(tester, find.text('Buka Feed'));
      expect(title('Community Feed'), findsOneWidget);
      await back(tester);
      expect(title('Notifikasi'), findsOneWidget);
      expect(unreadDot('n-like'), findsNothing);
    });

    testWidgets('a badge notification opens the badges page', (tester) async {
      await openInbox(tester);

      await tapAndSettle(tester, tile('n-badge'));
      await tapAndSettle(tester, find.text('Lihat lencana'));

      expect(title('Lencana'), findsOneWidget);
    });

    testWidgets('offers no button when there is nowhere to go', (tester) async {
      await openInbox(tester);

      await tapAndSettle(tester, tile('n-removed'));

      expect(find.text('Alasan: spam'), findsWidgets);
      expect(find.textContaining('Buka '), findsNothing);
      expect(server.calls.where((c) => c.startsWith('POST')), isEmpty);
    });

    testWidgets('swiping marks read without opening', (tester) async {
      await openInbox(tester);

      await tester.drag(tile('n-like'), const Offset(-320, 0));
      await tester.pumpAndSettle();

      expect(server.calls, contains('POST n-like/read/'));
      expect(tile('n-like'), findsOneWidget);
      expect(unreadDot('n-like'), findsNothing);
      expect(find.text('Dari Budi Santoso'), findsNothing);
    });

    testWidgets('holding offers the same without a swipe', (tester) async {
      await openInbox(tester);

      await tester.longPress(tile('n-like'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Tandai dibaca'));

      expect(server.calls, contains('POST n-like/read/'));
    });

    testWidgets('says so when marking fails and keeps it unread', (
      tester,
    ) async {
      await openInbox(tester);
      server.rejectMark = true;

      await tester.drag(tile('n-like'), const Offset(-320, 0));
      await tester.pumpAndSettle();

      expect(find.text('Lagi nggak bisa disimpan.'), findsOneWidget);
      expect(unreadDot('n-like'), findsOneWidget);
      expect(badge(tester), '2');
    });

    testWidgets('asks before marking everything', (tester) async {
      await openInbox(tester);

      await tapAndSettle(tester, find.text('Tandai semua dibaca'));
      await tapAndSettle(tester, find.text('Nggak jadi'));
      expect(server.unread, 2);

      await tapAndSettle(tester, find.text('Tandai semua dibaca'));
      await tapAndSettle(tester, find.text('Ya, tandai'));

      expect(server.unread, 0);
      expect(find.text('Semua udah kebaca'), findsOneWidget);
      expect(find.text('Tandai semua dibaca'), findsNothing);
    });

    testWidgets('switches to unread only, and says when none are left', (
      tester,
    ) async {
      await openInbox(tester);

      await tapAndSettle(tester, find.text('Belum dibaca'));
      expect(tile('n-removed'), findsNothing);
      expect(tile('n-like'), findsOneWidget);

      await tapAndSettle(tester, find.text('Tandai semua dibaca'));
      await tapAndSettle(tester, find.text('Ya, tandai'));
      expect(find.text('Udah kebaca semua'), findsOneWidget);
    });

    testWidgets('loads more', (tester) async {
      server.pageSize = 2;
      await openInbox(tester);
      expect(tile('n-removed'), findsNothing);

      await tapAndSettle(tester, find.text('Muat lagi'));

      expect(tile('n-removed'), findsOneWidget);
      expect(find.text('Muat lagi'), findsNothing);
    });

    testWidgets('offers new arrivals without moving the list', (tester) async {
      await openInbox(tester);
      server.notes.insert(0, FakeNote(id: 'n-new', title: 'Ada yang baru'));

      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(tile('n-new'), findsNothing);
      expect(badge(tester), '3');
      // It sits under the filter, covering nothing
      expect(
        tester.getTopLeft(find.text('Ada notifikasi baru')).dy,
        greaterThan(tester.getBottomLeft(find.text('Semua')).dy),
      );

      await tapAndSettle(tester, find.text('Ada notifikasi baru'));
      expect(tile('n-new'), findsOneWidget);
      expect(find.text('Ada notifikasi baru'), findsNothing);
    });

    testWidgets('explains an empty inbox', (tester) async {
      server.notes.clear();
      await openInbox(tester);

      expect(find.text('Belum ada notifikasi'), findsOneWidget);
    });

    testWidgets('recovers from a failed load', (tester) async {
      server.broken = true;
      await openInbox(tester);
      expect(find.text('Notifikasinya belum kebuka'), findsOneWidget);

      server.broken = false;
      await tapAndSettle(tester, find.text('Coba lagi'));

      expect(tile('n-like'), findsOneWidget);
    });

    testWidgets('asks guests to sign in', (tester) async {
      await pumpApp(tester, backend: backend, guest: true);
      await tapAndSettle(tester, tab('Notifikasi'));

      expect(find.text('Masuk dulu, yuk'), findsOneWidget);
      expect(server.calls, isEmpty);
    });

    testWidgets('a rejected session returns to sign in', (tester) async {
      await openInbox(tester);
      backend.token = 'dicabut';

      await tapAndSettle(tester, find.text('Belum dibaca'));

      expect(find.text('Selamat datang lagi!'), findsOneWidget);
      expect(find.textContaining('Sesi kamu udah habis'), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('wide screens read beside the list', (tester) async {
      await openInbox(tester, size: const Size(1100, 800));
      expect(find.text('Pilih notifikasi di sebelah kiri'), findsOneWidget);

      await tapAndSettle(tester, tile('n-like'));

      expect(
        find.descendant(
          of: find.byKey(const Key('inbox-detail-pane')),
          matching: find.text('Dari Budi Santoso'),
        ),
        findsOneWidget,
      );
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('survives a small phone with large text', (tester) async {
      await openInbox(tester);
      // Changed after Home has left: its own grid overflows when this tight
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        tile('n-like'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tapAndSettle(tester, tile('n-like'));
      expect(tester.takeException(), isNull);
    });
  });
}
