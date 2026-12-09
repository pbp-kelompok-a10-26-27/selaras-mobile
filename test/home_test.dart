import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/utils/rupiah.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/models/app_user.dart';
import 'package:selaras_mobile/features/home/utils/greeting.dart';

import 'support/fake_backend.dart';
import 'support/fake_home.dart';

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

Finder shortcut(String label) => find.descendant(
  of: find.byKey(const Key('shortcuts')),
  matching: find.text(label),
);

void main() {
  late FakeBackend backend;
  late FakeHome server;

  setUp(() {
    backend = FakeBackend();
    server = FakeHome(backend);
  });

  Future<void> openHome(
    WidgetTester tester, {
    Size size = const Size(420, 2600),
  }) => pumpApp(tester, backend: backend, session: savedSession(), size: size);

  test('formats money the Indonesian way', () {
    expect(rupiah('1250000.00'), 'Rp1.250.000');
    expect(rupiah(0), 'Rp0');
    expect(rupiah(999), 'Rp999');
    expect(rupiah(1000), 'Rp1.000');
    expect(rupiah(null), 'Rp0');
  });

  test('greets by the time of day', () {
    expect(greeting(DateTime(2026, 1, 1, 6)), 'Pagi');
    expect(greeting(DateTime(2026, 1, 1, 12)), 'Siang');
    expect(greeting(DateTime(2026, 1, 1, 16)), 'Sore');
    expect(greeting(DateTime(2026, 1, 1, 21)), 'Malam');
    expect(greeting(DateTime(2026, 1, 1, 2)), 'Malam');
  });

  group('member home', () {
    testWidgets('greets and shows the profile at a glance', (tester) async {
      await openHome(tester);

      expect(find.textContaining(', steven!'), findsOneWidget);
      expect(find.text('Pejuang Sepeda'), findsOneWidget);
      expect(find.text('Profil 50% lengkap'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Artikel dibaca'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('profile-card')));
      expect(title('Akun'), findsOneWidget);
    });

    testWidgets('offers the features one tap away', (tester) async {
      await openHome(tester);

      for (final (label, page) in [
        ('Artikel', 'Articles & Education'),
        ('Challenge', 'Green Challenges'),
        ('Feed', 'Community Feed'),
        ('Donasi', 'Green Donations'),
        ('Bantuan', 'Bantuan'),
        ('Buat tiket', 'Tiket baru'),
        ('Lencana', 'Lencana'),
        ('Akun', 'Akun'),
      ]) {
        await tapAndSettle(tester, shortcut(label));
        expect(title(page), findsOneWidget, reason: label);
        await back(tester);
      }
      expect(shortcut('Admin'), findsNothing);
    });

    testWidgets('gives admins a way into their dashboard', (tester) async {
      const admin = AppUser(
        id: 'u-1',
        username: 'steven',
        email: 'steven@example.com',
        displayName: 'Steven',
        role: 'admin',
      );
      backend.override = (request) => request.url.path.endsWith('/me/')
          ? jsonResponse(admin.toJson())
          : null;
      FakeHome(backend);

      await pumpApp(
        tester,
        backend: backend,
        session: const AuthSession(token: 'token-1', user: admin),
        size: const Size(420, 2600),
      );

      expect(shortcut('Admin'), findsOneWidget);
    });

    testWidgets('lists what needs attention and takes you there', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('1 tiket masih berjalan'), findsOneWidget);
      expect(find.text('2 donasi nunggu verifikasi'), findsOneWidget);
      expect(find.text('1 challenge belum check-in'), findsOneWidget);

      await tapAndSettle(tester, find.text('1 tiket masih berjalan'));
      expect(title('Bantuan'), findsOneWidget);
    });

    testWidgets('shows the challenges followed with their progress', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('Bawa botol sendiri'), findsOneWidget);
      expect(find.text('2 dari 7 check-in'), findsOneWidget);
      expect(find.text('3 hari lagi'), findsOneWidget);
      expect(find.text('Belum check-in hari ini'), findsOneWidget);
      expect(find.text('Selesai 🎉'), findsNothing);
      expect(find.text('Target tercapai'), findsOneWidget);

      await tapAndSettle(tester, find.text('Bawa botol sendiri'));
      await tapAndSettle(tester, find.text('Buka Challenge'));
      expect(title('Green Challenges'), findsOneWidget);
    });

    testWidgets('keeps recently read articles within reach', (tester) async {
      await openHome(tester);

      expect(find.text('Terakhir kamu baca'), findsOneWidget);
      await tapAndSettle(tester, find.text('Cara bikin kompos'));
      expect(find.text('Ringkasan Cara bikin kompos'), findsOneWidget);
      await tapAndSettle(tester, find.text('Buka Artikel'));
      expect(title('Articles & Education'), findsOneWidget);
    });

    testWidgets('shows reading ideas, campaigns and community goals', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('Hemat air di rumah'), findsOneWidget);
      expect(find.text('Rp1.250.000 dari Rp5.000.000'), findsOneWidget);
      expect(find.text('Baca bareng'), findsOneWidget);
      expect(find.text('150 dari 200 artikel'), findsOneWidget);
      expect(find.text('Bagianmu: 3'), findsOneWidget);

      await tapAndSettle(tester, find.text('Bersihkan Sungai Ciliwung'));
      await tapAndSettle(tester, find.text('Buka Donasi'));
      expect(title('Green Donations'), findsOneWidget);
    });

    testWidgets('nudges a new member to start', (tester) async {
      server.data = emptyHome();
      await openHome(tester);

      expect(find.text('Belum ikut challenge nih'), findsOneWidget);
      expect(find.text('Belum ada bacaan'), findsOneWidget);
      expect(find.text('Perlu kamu cek'), findsNothing);
      await tapAndSettle(tester, find.text('Cari challenge'));
      expect(title('Green Challenges'), findsOneWidget);
    });

    testWidgets('keeps the shortcuts when loading fails, and retries', (
      tester,
    ) async {
      server.broken = true;
      await openHome(tester);

      expect(find.text('Server lagi sibuk.'), findsOneWidget);
      expect(shortcut('Feed'), findsOneWidget);

      server.broken = false;
      await tapAndSettle(tester, find.text('Coba lagi'));
      expect(find.text('Bawa botol sendiri'), findsOneWidget);
    });

    testWidgets('refreshes when you come back to it', (tester) async {
      await openHome(tester);
      final before = server.calls;
      server.data = emptyHome();

      await tapAndSettle(tester, shortcut('Feed'));
      await back(tester);

      expect(server.calls, before + 1);
      expect(find.text('Belum ikut challenge nih'), findsOneWidget);
    });
  });

  testWidgets('guests browse public content and are invited in', (
    tester,
  ) async {
    await pumpApp(
      tester,
      backend: backend,
      guest: true,
      size: const Size(420, 2600),
    );

    expect(find.text('Masuk biar progresmu kesimpan'), findsOneWidget);
    expect(find.text('Hemat air di rumah'), findsOneWidget);
    expect(find.text('Terakhir kamu baca'), findsNothing);
    expect(backend.requests.last.headers.containsKey('Authorization'), isFalse);
  });

  group('layout', () {
    testWidgets('survives a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openHome(tester, size: const Size(320, 4000));

      expect(tester.takeException(), isNull);
    });

    testWidgets('uses the width of a tablet', (tester) async {
      await openHome(tester, size: const Size(1024, 1400));

      final first = tester.getTopLeft(shortcut('Artikel'));
      final last = tester.getTopLeft(shortcut('Akun'));
      expect(last.dy, first.dy);
      expect(tester.takeException(), isNull);
    });
  });
}
