import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/notifications/data/notification_api.dart';
import 'package:selaras_mobile/features/notifications/models/app_notification.dart';
import 'package:selaras_mobile/features/notifications/state/inbox_controller.dart';
import 'package:selaras_mobile/features/notifications/state/unread_controller.dart';
import 'package:selaras_mobile/features/notifications/utils/day_group.dart';
import 'package:selaras_mobile/features/notifications/utils/notification_target.dart';

import 'support/fake_backend.dart';
import 'support/fake_notifications.dart';

void main() {
  late FakeBackend backend;
  late FakeNotifications server;

  setUp(() {
    backend = FakeBackend();
    server = FakeNotifications(backend);
  });

  Future<AuthController> signedIn() async {
    final auth = AuthController(
      api: backend.api,
      store: MemorySessionStore(savedSession()),
    );
    await auth.restore();
    return auth;
  }

  Future<InboxController> inbox({UnreadController? unread}) async {
    final auth = await signedIn();
    final controller = InboxController(auth, unread ?? UnreadController(auth));
    await controller.load();
    return controller;
  }

  List<FakeNote> many(int count) => [
    for (var i = 0; i < count; i++) FakeNote(id: 'n-$i', title: 'Kabar $i'),
  ];

  group('api', () {
    test('reads a page with the unread total', () async {
      final api = NotificationApi(backend.api);

      final page = await api.list('token-1', NotificationFilter.all);

      expect(page.items.map((n) => n.id), ['n-like', 'n-badge', 'n-removed']);
      expect(page.unread, 2);
      expect(page.total, 3);
      expect(page.hasMore, isFalse);
      final first = page.items.first;
      expect(first.actorName, 'Budi Santoso');
      expect(first.kindLabel, 'Postingan disukai');
      expect(first.isRead, isFalse);
      expect(first.createdAt.isUtc, isFalse);
    });

    test('asks for unread ones and a later page', () async {
      server.notes.insertAll(0, many(25));

      await NotificationApi(backend.api)
          .list('token-1', NotificationFilter.unread, page: 2);

      expect(server.calls.last, 'GET ?show=unread&page=2');
    });

    test('counts, marks one and marks all', () async {
      final api = NotificationApi(backend.api);

      expect(await api.unreadCount('token-1'), 2);
      expect(await api.markRead('token-1', 'n-like'), 1);
      await api.markAll('token-1');

      expect(server.unread, 0);
      expect(server.calls, [
        'GET unread-count/',
        'POST n-like/read/',
        'POST read-all/',
      ]);
    });
  });

  group('links', () {
    void expectTarget(String url, String route, String label) {
      final target = notificationTarget(url);
      expect(target?.route, route, reason: url);
      expect(target?.label, label, reason: url);
    }

    test('open the matching page of the app', () {
      expectTarget('/feed/abc/#comment-1', AppRoutes.feed, 'Buka Feed');
      expectTarget(
        '/accounts/profile/#badges',
        AppRoutes.badges,
        'Lihat lencana',
      );
      expectTarget('/accounts/profile/', AppRoutes.accounts, 'Buka akun');
      expectTarget('/challenges/x/', AppRoutes.challenges, 'Buka Challenge');
      expectTarget('/donations/history/', AppRoutes.donations, 'Buka Donasi');
      expectTarget(
        '/articles/browse/?status=PENDING',
        AppRoutes.articles,
        'Buka Artikel',
      );
      expectTarget('/helpdesk/', AppRoutes.helpdesk, 'Buka Bantuan');
    });

    test('ignore anything that is not a page of ours', () {
      for (final url in [
        '',
        '/',
        '/unknown/',
        '//evil.example/feed/',
        '/\\evil.example/feed/',
        'https://evil.example/feed/',
        'javascript:alert(1)',
      ]) {
        expect(notificationTarget(url), isNull, reason: url);
      }
    });
  });

  test('groups by calendar day', () {
    final now = DateTime(2026, 12, 10, 0, 30);

    expect(dayGroup(DateTime(2026, 12, 10, 0, 1), now: now), 'Hari ini');
    expect(dayGroup(DateTime(2026, 12, 9, 23, 59), now: now), 'Kemarin');
    expect(dayGroup(DateTime(2026, 12, 4), now: now), '7 hari terakhir');
    expect(dayGroup(DateTime(2026, 12, 3), now: now), 'Lebih lama');
  });

  group('unread badge', () {
    testWidgets('counts for a signed-in user and checks again each minute', (
      tester,
    ) async {
      final unread = UnreadController(await signedIn());
      await tester.pump();
      expect(unread.count, 2);

      server.notes.add(FakeNote(id: 'n-new', title: 'Baru'));
      await tester.pump(UnreadController.interval);
      expect(unread.count, 3);

      unread.pause();
      server.notes.add(FakeNote(id: 'n-newer', title: 'Lebih baru'));
      await tester.pump(UnreadController.interval * 2);
      expect(unread.count, 3);

      unread.resume();
      await tester.pump();
      expect(unread.count, 4);
      unread.dispose();
    });

    testWidgets('clears and stops asking after signing out', (tester) async {
      final auth = await signedIn();
      final unread = UnreadController(auth);
      await tester.pump();

      await auth.logout();
      final asked = server.calls.length;
      await tester.pump(UnreadController.interval * 2);

      expect(unread.count, 0);
      expect(server.calls.length, asked);
      unread.dispose();
    });

    testWidgets('a failed background check never signs the user out', (
      tester,
    ) async {
      final auth = await signedIn();
      await tester.pump();
      backend.token = 'dicabut';

      final unread = UnreadController(auth);
      await tester.pump();

      expect(unread.count, 0);
      expect(auth.isSignedIn, isTrue);
      unread.dispose();
    });
  });

  group('inbox', () {
    test('loads and shares the unread total', () async {
      final auth = await signedIn();
      final unread = UnreadController(auth);

      final box = InboxController(auth, unread);
      await box.load();

      expect(box.loaded, isTrue);
      expect(box.items, hasLength(3));
      expect(unread.count, 2);
      expect(box.hasNew, isFalse);
    });

    test('notices notifications that arrived after loading', () async {
      final auth = await signedIn();
      final unread = UnreadController(auth);
      final box = InboxController(auth, unread);
      await box.load();

      server.notes.insert(0, FakeNote(id: 'n-new', title: 'Baru'));
      await unread.refresh();
      expect(box.hasNew, isTrue);

      await box.load();
      expect(box.hasNew, isFalse);
      expect(box.items.first.id, 'n-new');
    });

    test('still offers new arrivals after reading an older one', () async {
      final auth = await signedIn();
      final unread = UnreadController(auth);
      final box = InboxController(auth, unread);
      await box.load();
      server.notes.insert(0, FakeNote(id: 'n-new', title: 'Baru'));
      await unread.refresh();

      await box.markRead(box.items.first);

      expect(box.hasNew, isTrue);
      expect(unread.count, 2);
    });

    test('keeps a failure and what was already shown', () async {
      final box = await inbox();
      server.broken = true;

      await box.load();

      expect(box.error, 'Server lagi sibuk.');
      expect(box.items, hasLength(3));
    });

    test('filters to unread', () async {
      final box = await inbox();

      await box.setFilter(NotificationFilter.unread);

      expect(box.items.map((n) => n.id), ['n-like', 'n-badge']);
    });

    test('marks one read at once, before the server answers', () async {
      final auth = await signedIn();
      final unread = UnreadController(auth);
      final box = InboxController(auth, unread);
      await box.load();

      final saving = box.markRead(box.items.first);
      expect(box.items.first.isRead, isTrue);
      expect(unread.count, 1);

      expect(await saving, isNull);
      expect(server.unread, 1);
      expect(unread.count, 1);
    });

    test('puts it back when marking fails', () async {
      final auth = await signedIn();
      final unread = UnreadController(auth);
      final box = InboxController(auth, unread);
      await box.load();
      server.rejectMark = true;

      final error = await box.markRead(box.items.first);

      expect(error, 'Lagi nggak bisa disimpan.');
      expect(box.items.first.isRead, isFalse);
      expect(unread.count, 2);
    });

    test('marks all read, or puts them all back', () async {
      final auth = await signedIn();
      final unread = UnreadController(auth);
      final box = InboxController(auth, unread);
      await box.load();

      server.rejectMark = true;
      expect(await box.markAll(), 'Lagi nggak bisa disimpan.');
      expect(box.items.where((n) => !n.isRead), hasLength(2));
      expect(unread.count, 2);

      server.rejectMark = false;
      expect(await box.markAll(), isNull);
      expect(box.items.where((n) => !n.isRead), isEmpty);
      expect(unread.count, 0);
    });

    test('loads further pages without repeating any', () async {
      server
        ..notes.clear()
        ..notes.addAll(many(5))
        ..pageSize = 2;
      final box = await inbox();

      server.notes.insert(0, FakeNote(id: 'n-new', title: 'Baru'));
      await box.loadMore();
      await box.loadMore();

      final ids = box.items.map((n) => n.id).toList();
      expect(ids, ['n-0', 'n-1', 'n-2', 'n-3', 'n-4']);
      expect(box.hasMore, isFalse);
    });

    test('skips nothing when unread ones were read between pages', () async {
      server
        ..notes.clear()
        ..notes.addAll(many(5))
        ..pageSize = 2;
      final box = await inbox();
      await box.setFilter(NotificationFilter.unread);

      await box.markRead(box.items[0]);
      await box.markRead(box.items[1]);
      while (box.hasMore) {
        await box.loadMore();
      }

      expect(box.items.map((n) => n.id), ['n-0', 'n-1', 'n-2', 'n-3', 'n-4']);
    });
  });
}
