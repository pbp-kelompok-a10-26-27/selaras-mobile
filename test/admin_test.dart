import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';

import 'support/fake_admin.dart';
import 'support/fake_backend.dart';
import 'support/fake_home.dart';

import 'package:selaras_mobile/features/articles/screens/article_review_screen.dart';

Finder title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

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

Finder section(String key) => find.byKey(Key('section-$key'));

Finder input(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(TextField),
  matchRoot: true,
);

Finder shortcut(String label) => find.descendant(
  of: find.byKey(const Key('shortcuts')),
  matching: find.text(label),
);

void main() {
  late FakeBackend backend;
  late FakeAdmin server;

  setUp(() {
    backend = FakeBackend();
    FakeHome(backend);
    server = FakeAdmin(backend);
  });

  Future<void> openDashboard(
    WidgetTester tester, {
    Size size = const Size(420, 2600),
  }) async {
    await pumpApp(tester, backend: backend, session: adminSession, size: size);
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byKey(const Key('shortcuts')),
        matching: find.text('Admin'),
      ),
    );
  }

  Future<void> openSection(WidgetTester tester, String key) async {
    await openDashboard(tester);
    await tapAndSettle(tester, section(key));
  }

  group('access', () {
    testWidgets('is on Beranda for admins', (tester) async {
      await pumpApp(tester, backend: backend, session: adminSession);

      await tapAndSettle(tester, shortcut('Admin'));

      expect(title('Dashboard Admin'), findsOneWidget);
      expect(find.text('Perlu tindakan'), findsOneWidget);
    });

    testWidgets('is not offered to members', (tester) async {
      backend = FakeBackend();
      FakeHome(backend);
      await pumpApp(tester, backend: backend, session: savedSession());

      expect(shortcut('Admin'), findsNothing);

      Navigator.of(tester.element(find.byKey(const Key('home-screen'))))
          .pushNamed(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      expect(find.text('Khusus admin'), findsOneWidget);
      expect(
        backend.requests.where((r) => r.url.path.endsWith('/overview/')),
        isEmpty,
      );
    });
  });

  group('overview', () {
    testWidgets('shows what needs action and the week', (tester) async {
      await openDashboard(tester);

      expect(title('Dashboard Admin'), findsOneWidget);
      expect(find.text('Tiket belum diambil'), findsOneWidget);
      expect(find.text('Rp 150.000 menunggu'), findsOneWidget);
      expect(find.text('Pengguna baru'), findsOneWidget);
      expect(find.text('Rp 250.000'), findsOneWidget);

      await tapAndSettle(tester, find.text('Tiket belum diambil'));
      expect(title('Tiket Bantuan'), findsOneWidget);
      expect(server.queryOf('helpdesk/tickets/')['assignment'], 'unassigned');
    });

    testWidgets('leads to every section', (tester) async {
      await openDashboard(tester);

      for (final (key, page) in [
        ('users', 'Pengguna'),
        ('tickets', 'Tiket Bantuan'),
        ('programs', 'Challenge & Lencana'),
        ('articles', 'Artikel'),
        ('donations', 'Donasi'),
        ('feeds', 'Moderasi Feed'),
      ]) {
        await tapAndSettle(tester, section(key));
        expect(title(page), findsOneWidget, reason: key);
        await back(tester);
      }
    });
  });

  group('articles', () {
    testWidgets('reviews waiting articles without leaving the app', (
      tester,
    ) async {
      await openSection(tester, 'articles');
      await tapAndSettle(tester, find.text('Review artikel'));
      expect(find.byType(ArticleReviewScreen), findsOneWidget);
    });
  });

  group('tickets', () {
    testWidgets('filters, sorts and searches the list', (tester) async {
      await openSection(tester, 'tickets');

      expect(find.text('Poin challenge hilang'), findsOneWidget);
      expect(find.text('Prioritas tinggi aktif'), findsOneWidget);

      await tapAndSettle(tester, find.text('Status: Semua'));
      await tapAndSettle(tester, find.text('Diproses'));
      expect(server.queryOf('helpdesk/tickets/')['status'], 'in_progress');

      await tapAndSettle(tester, find.text('Urutkan: Terbaru'));
      await tapAndSettle(tester, find.text('Terlama'));
      expect(server.queryOf('helpdesk/tickets/')['sort'], 'created_at');

      await tester.enterText(input('admin-search'), 'poin');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(server.queryOf('helpdesk/tickets/')['search'], 'poin');
    });

    testWidgets('takes a ticket, replies and finishes it', (tester) async {
      await openSection(tester, 'tickets');
      await tapAndSettle(tester, find.text('Poin challenge hilang'));

      expect(find.text('Tolong dicek ya, kak.'), findsOneWidget);
      expect(find.text('budi@example.com'), findsOneWidget);
      expect(find.byKey(const Key('reply-input')), findsNothing);

      await tapAndSettle(tester, find.text('Ambil tiket ini'));
      expect(server.writes.last, startsWith('POST helpdesk/tickets/'));
      expect(find.text('Koordinator: Steven'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('reply-input')),
        'Udah kami cek, ya.',
      );
      await tester.pump();
      await tapAndSettle(tester, find.byTooltip('Kirim balasan'));
      expect(server.writes.last, contains('"message":"Udah kami cek, ya."'));
      expect(find.text('Udah kami cek, ya.'), findsOneWidget);

      await tapAndSettle(tester, find.text('Ubah status'));
      await tapAndSettle(tester, find.text('Selesai').last);
      expect(server.writes.last, contains('"status":"resolved"'));
    });

    testWidgets('confirms before deleting', (tester) async {
      await openSection(tester, 'tickets');
      await tapAndSettle(tester, find.text('Poin challenge hilang'));

      await tapAndSettle(tester, find.byTooltip('Hapus tiket'));
      await tapAndSettle(tester, find.text('Nggak jadi'));
      expect(server.writes, isEmpty);

      await tapAndSettle(tester, find.byTooltip('Hapus tiket'));
      await tapAndSettle(tester, find.text('Ya, hapus'));
      expect(server.writes.single, startsWith('DELETE helpdesk/tickets/'));
      expect(title('Tiket Bantuan'), findsOneWidget);
    });
  });

  group('programs', () {
    testWidgets('creates a challenge after checking the form', (tester) async {
      await openSection(tester, 'programs');
      expect(find.text('Bawa botol sendiri'), findsOneWidget);

      await tapAndSettle(tester, find.text('Challenge baru'));
      await tapAndSettle(tester, find.text('Simpan'));
      expect(find.text('Judulnya diisi dulu, ya.'), findsOneWidget);
      expect(server.writes, isEmpty);

      await tester.enterText(input('form-title'), 'Hemat listrik');
      await tester.enterText(input('form-description'), 'Matikan lampu.');
      await tapAndSettle(tester, find.text('Simpan'));

      expect(server.writes.single, startsWith('POST challenges/'));
      expect(server.writes.single, contains('"title":"Hemat listrik"'));
      expect(server.writes.single, contains('"goal_type":"check_in"'));
      expect(server.writes.single, contains('"goal_target":null'));
      expect(title('Challenge & Lencana'), findsOneWidget);
    });

    testWidgets('asks for a target when the goal counts something', (
      tester,
    ) async {
      await openSection(tester, 'programs');
      await tapAndSettle(tester, find.text('Bawa botol sendiri'));

      await tapAndSettle(tester, find.text('Check-in harian'));
      await tapAndSettle(tester, find.text('Artikel dibaca'));
      await tapAndSettle(tester, find.text('Simpan'));
      expect(
        find.text('Isi angka yang harus dicapai peserta.'),
        findsOneWidget,
      );

      await tester.enterText(input('form-target'), '10');
      await tapAndSettle(tester, find.text('Simpan'));
      expect(server.writes.single, startsWith('PATCH challenges/bawa-botol/'));
      expect(server.writes.single, contains('"goal_target":10'));
      expect(server.writes.single, contains('"start_date":"2026-12-01"'));
    });

    testWidgets('explains why something cannot be deleted', (tester) async {
      await openSection(tester, 'programs');
      await tapAndSettle(tester, find.text('Bawa botol sendiri'));
      server.failure = jsonResponse({
        'detail': 'Challenge ini sudah ada pesertanya.',
      }, 409);

      await tapAndSettle(tester, find.byTooltip('Hapus'));
      await tapAndSettle(tester, find.text('Ya, hapus'));

      expect(find.text('Challenge ini sudah ada pesertanya.'), findsOneWidget);
      expect(title('Ubah challenge'), findsOneWidget);
    });

    testWidgets('shows the server\'s complaint next to its field', (
      tester,
    ) async {
      await openSection(tester, 'programs');
      await tapAndSettle(tester, find.text('Lencana'));
      expect(find.text('Pejuang Sepeda'), findsOneWidget);

      await tapAndSettle(tester, find.text('Lencana baru'));
      await tester.enterText(input('form-title'), 'Pejuang Sepeda');
      await tester.enterText(input('form-description'), 'Gowes.');
      server.failure = jsonResponse({
        'name': ['Lencana dengan nama ini sudah ada.'],
      }, 400);
      await tapAndSettle(tester, find.text('Simpan'));

      expect(find.text('Lencana dengan nama ini sudah ada.'), findsOneWidget);
    });

    testWidgets('edits a community goal', (tester) async {
      await openSection(tester, 'programs');
      await tapAndSettle(tester, find.text('Target bareng'));
      await tapAndSettle(tester, find.text('Baca bareng'));

      await tester.enterText(input('form-target'), '300');
      await tapAndSettle(tester, find.text('Simpan'));

      expect(server.writes.single, startsWith('PATCH goals/3/'));
      expect(server.writes.single, contains('"target":300'));
    });
  });

  group('users', () {
    testWidgets('lists accounts with their numbers', (tester) async {
      await openSection(tester, 'users');

      expect(find.text('Budi'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);

      await tapAndSettle(tester, find.text('Peran: Semua'));
      await tapAndSettle(tester, find.text('Admin').last);
      expect(server.queryOf('users/')['role'], 'admin');
    });

    testWidgets('changes a role and deactivates after confirming', (
      tester,
    ) async {
      await openSection(tester, 'users');
      await tapAndSettle(tester, find.text('Budi'));
      expect(find.text('Bersihkan Sungai'), findsOneWidget);
      expect(find.text('Rp 75.000'), findsWidgets);

      await tapAndSettle(tester, find.text('Jadikan admin'));
      await tapAndSettle(tester, find.text('Ya, jadikan admin'));
      expect(server.writes.last, 'PATCH users/u-2/ {"role":"admin"}');
      expect(find.text('Jadikan pengguna biasa'), findsOneWidget);

      await tapAndSettle(tester, find.text('Nonaktifkan akun'));
      await tapAndSettle(tester, find.text('Ya, nonaktifkan'));
      expect(server.writes.last, 'PATCH users/u-2/ {"is_active":false}');
      expect(find.text('Aktifkan akun'), findsOneWidget);
    });

    testWidgets('protects accounts the server guards', (tester) async {
      server.member['guard'] = 'Kamu nggak bisa ubah akunmu sendiri.';
      await openSection(tester, 'users');
      await tapAndSettle(tester, find.text('Budi'));

      expect(find.text('Kamu nggak bisa ubah akunmu sendiri.'), findsOneWidget);
      expect(find.text('Nonaktifkan akun'), findsNothing);
    });
  });

  testWidgets('articles and donations are readable', (tester) async {
    await openSection(tester, 'articles');
    expect(find.text('Cara bikin kompos'), findsOneWidget);
    expect(find.text('Menunggu review'), findsOneWidget);

    await back(tester);
    await tapAndSettle(tester, section('donations'));
    expect(find.text('Bersihkan Sungai'), findsOneWidget);
    expect(find.text('Rp 1.250.000 dari Rp 5.000.000'), findsOneWidget);
    expect(find.text('3 donasi menunggu'), findsOneWidget);
  });

  testWidgets('removes posts and comments with a reason', (tester) async {
    await openSection(tester, 'feeds');
    expect(find.text('Jual follower murah!'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Hapus postingan'));
    await tester.enterText(input('remove-reason'), 'Spam');
    await tapAndSettle(tester, find.text('Hapus sekarang'));
    expect(server.writes.last, 'DELETE feeds/posts/post-1/ {"reason":"Spam"}');
    expect(find.text('Jual follower murah!'), findsNothing);

    await tapAndSettle(tester, find.text('Komentar'));
    await tapAndSettle(tester, find.byTooltip('Hapus komentar'));
    await tapAndSettle(tester, find.text('Hapus sekarang'));
    expect(server.writes.last, 'DELETE feeds/comments/comment-1/ {}');
  });

  testWidgets('an expired session returns to sign in', (tester) async {
    await openDashboard(tester);
    backend.token = 'revoked';

    await tapAndSettle(tester, section('users'));

    expect(find.text('Selamat datang lagi!'), findsOneWidget);
  });

  testWidgets('every page survives a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openDashboard(tester, size: const Size(320, 4000));

    for (final key in [
      'users',
      'tickets',
      'programs',
      'articles',
      'donations',
      'feeds',
    ]) {
      await tapAndSettle(tester, section(key));
      expect(tester.takeException(), isNull, reason: key);
      await back(tester);
    }
  });
}
