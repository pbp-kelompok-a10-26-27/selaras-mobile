import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/network/api_check.dart';
import 'package:selaras_mobile/core/widgets/app_button.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/main.dart';

import 'support/fake_backend.dart';

const home = 'Welcome to SELARAS Mobile';

Finder field(String key) => find.byKey(Key(key));
Finder button(String label) => find.widgetWithText(AppButton, label);

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openAccount(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  await tapAndSettle(tester, find.text('Akun Saya'));
}

Future<void> openSettings(WidgetTester tester) =>
    tapAndSettle(tester, find.text('Pengaturan'));

void main() {
  late FakeBackend backend;

  setUp(() {
    backend = FakeBackend();
    ApiCheck.clientFactory = () =>
        MockClient((_) async => jsonResponse({'detail': 'no token'}, 401));
  });
  tearDown(() => ApiCheck.clientFactory = http.Client.new);

  group('sign in', () {
    testWidgets('is the first page and leads home', (tester) async {
      final auth = await pumpApp(tester, backend: backend);
      expect(find.text('Selamat datang lagi!'), findsOneWidget);

      await tester.enterText(field('login-username'), '  steven ');
      await tester.enterText(field('login-password'), backend.password);
      await tapAndSettle(tester, button('Masuk'));

      expect(backend.bodyOf(0)['username'], 'steven');
      expect(auth.isSignedIn, isTrue);
      expect(find.text(home), findsOneWidget);
      expect(find.text('Masuk sebagai steven'), findsOneWidget);
      expect(find.text('Kamu udah masuk'), findsOneWidget);
    });

    testWidgets('checks the fields before calling the server', (tester) async {
      await pumpApp(tester, backend: backend);
      await tapAndSettle(tester, button('Masuk'));

      expect(find.text('Isi username kamu.'), findsOneWidget);
      expect(find.text('Isi kata sandi kamu.'), findsOneWidget);
      expect(backend.requests, isEmpty);

      await tester.enterText(field('login-username'), 'steven');
      await tester.pumpAndSettle();
      expect(find.text('Isi username kamu.'), findsNothing);
    });

    testWidgets('shows a rejected password, then clears it', (tester) async {
      await pumpApp(tester, backend: backend);
      await tester.enterText(field('login-username'), 'steven');
      await tester.enterText(field('login-password'), 'salah');
      await tapAndSettle(tester, button('Masuk'));

      expect(find.text('Nama pengguna atau kata sandi salah.'), findsOneWidget);

      await tester.enterText(field('login-password'), 'lagi');
      await tester.pumpAndSettle();
      expect(find.text('Nama pengguna atau kata sandi salah.'), findsNothing);
    });

    testWidgets('submits from the keyboard and reports an outage', (
      tester,
    ) async {
      backend.offline = true;
      await pumpApp(tester, backend: backend);
      await tester.enterText(field('login-username'), 'steven');
      await tester.enterText(field('login-password'), 'x');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.textContaining('Nggak bisa nyambung'), findsOneWidget);
    });

    testWidgets('can show and hide the password', (tester) async {
      await pumpApp(tester, backend: backend);
      TextField input() => tester.widget(
        find.descendant(
          of: field('login-password'),
          matching: find.byType(TextField),
        ),
      );
      expect(input().obscureText, isTrue);
      await tapAndSettle(tester, find.byTooltip('Tampilkan kata sandi'));
      expect(input().obscureText, isFalse);
      await tapAndSettle(tester, find.byTooltip('Sembunyikan kata sandi'));
      expect(input().obscureText, isTrue);
    });

    testWidgets('can be skipped to browse as a guest', (tester) async {
      final auth = await pumpApp(tester, backend: backend);
      await tapAndSettle(tester, find.text('Jelajahi dulu tanpa akun'));

      expect(auth.status, AuthStatus.guest);
      expect(find.text('Kamu lagi mampir sebagai tamu'), findsOneWidget);

      // A guest can still sign in later and lands back home
      await tapAndSettle(tester, find.text('Masuk'));
      expect(find.text('Jelajahi dulu tanpa akun'), findsNothing);
      await tester.enterText(field('login-username'), 'steven');
      await tester.enterText(field('login-password'), backend.password);
      await tapAndSettle(tester, button('Masuk'));
      expect(find.text('Masuk sebagai steven'), findsOneWidget);
    });

    testWidgets('explains an expired session', (tester) async {
      await pumpApp(tester, backend: backend, session: savedSession('expired'));
      expect(find.textContaining('Sesi kamu udah habis'), findsOneWidget);
    });

    testWidgets('a stored session opens home directly', (tester) async {
      await pumpApp(tester, backend: backend, session: savedSession());
      expect(find.text(home), findsOneWidget);
      expect(find.text('Selamat datang lagi!'), findsNothing);
    });

    testWidgets('shows a splash while the session loads', (tester) async {
      final auth = AuthController(
        api: backend.api,
        store: MemorySessionStore(),
      );
      await tester.pumpWidget(SelarasApp(auth: _Stalled(auth)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('register', () {
    Future<void> open(WidgetTester tester) async {
      await tapAndSettle(tester, find.text('Daftar sekarang'));
      expect(find.text('Halo, salam kenal!'), findsOneWidget);
    }

    Future<void> fill(WidgetTester tester) async {
      await tester.enterText(field('register-username'), 'budi');
      await tester.enterText(field('register-email'), 'budi@ui.ac.id');
      await tester.enterText(field('register-password'), 'Hijau-sekali-9');
      await tester.enterText(field('register-confirm'), 'Hijau-sekali-9');
    }

    testWidgets('creates the account and signs in', (tester) async {
      final auth = await pumpApp(tester, backend: backend);
      await open(tester);
      await fill(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('Kekuatan: Kuat'), findsOneWidget);

      await tapAndSettle(tester, button('Buat akun'));

      expect(backend.bodyOf(0), {
        'username': 'budi',
        'email': 'budi@ui.ac.id',
        'password': 'Hijau-sekali-9',
        'password_confirm': 'Hijau-sekali-9',
      });
      expect(auth.isSignedIn, isTrue);
      expect(find.text(home), findsOneWidget);
      expect(find.text('Yeay, akunmu udah jadi!'), findsOneWidget);
    });

    testWidgets('puts server errors on their fields', (tester) async {
      backend.override = (_) => jsonResponse({
        'username': ['Pengguna dengan username itu sudah ada.'],
        'password': ['Kata sandi ini terlalu umum.'],
      }, 400);
      await pumpApp(tester, backend: backend);
      await open(tester);
      await fill(tester);
      await tapAndSettle(tester, button('Buat akun'));

      expect(find.textContaining('sudah ada'), findsOneWidget);
      expect(find.textContaining('terlalu umum'), findsOneWidget);
    });

    testWidgets('blocks weak input locally', (tester) async {
      await pumpApp(tester, backend: backend);
      await open(tester);
      await tester.enterText(field('register-username'), 'budi santoso');
      await tester.enterText(field('register-email'), 'budi');
      await tester.enterText(field('register-password'), '12345678');
      await tester.enterText(field('register-confirm'), '87654321');
      await tester.pumpAndSettle();
      // The mismatch shows while typing
      expect(find.text('Kedua kata sandi tidak sama.'), findsOneWidget);

      await tapAndSettle(tester, button('Buat akun'));
      expect(find.textContaining('tanpa spasi'), findsOneWidget);
      expect(find.text('Format email belum benar.'), findsOneWidget);
      expect(find.text('Jangan cuma angka.'), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('"Masuk" returns to sign in', (tester) async {
      await pumpApp(tester, backend: backend);
      await open(tester);
      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Masuk'));
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
      expect(find.byTooltip('Kembali'), findsNothing);
    });
  });

  group('forgot password', () {
    testWidgets('sends a link, then waits before resending', (tester) async {
      await pumpApp(tester, backend: backend);
      await tapAndSettle(tester, find.text('Lupa kata sandi?'));

      await tapAndSettle(tester, button('Kirim tautan'));
      expect(find.text('Isi alamat email kamu.'), findsOneWidget);

      await tester.enterText(field('reset-email'), 'budi@ui.ac.id');
      await tapAndSettle(tester, button('Kirim tautan'));

      expect(backend.paths, ['POST password/reset/']);
      expect(find.text('Cek kotak masuk kamu'), findsOneWidget);
      expect(find.text('Kirim ulang dalam 30 detik'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Kirim ulang dalam 29 detik'), findsOneWidget);
      for (var i = 0; i < 29; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tapAndSettle(tester, button('Kirim ulang tautan'));
      expect(backend.requests, hasLength(2));
      expect(find.text('Kirim ulang dalam 30 detik'), findsOneWidget);

      await tapAndSettle(tester, button('Kembali ke halaman masuk'));
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
    });
  });

  group('account', () {
    testWidgets('shows the profile and changes the password', (tester) async {
      final auth = await pumpApp(
        tester,
        backend: backend,
        session: savedSession(),
      );
      await openAccount(tester);
      expect(find.text('@steven'), findsWidgets);
      expect(find.text('steven@example.com'), findsOneWidget);
      await openSettings(tester);
      expect(find.text('1 November 2026'), findsOneWidget);

      await tapAndSettle(tester, find.text('Ganti kata sandi'));
      AppButton save() => tester.widget(button('Simpan kata sandi'));
      expect(save().onPressed, isNull);

      await tester.enterText(field('change-current'), 'salah');
      await tester.enterText(field('change-new'), 'Daun-baru-2026');
      await tester.enterText(field('change-confirm'), 'Daun-baru-2026');
      await tester.pumpAndSettle();
      expect(save().onPressed, isNotNull);

      await tapAndSettle(tester, button('Simpan kata sandi'));
      expect(find.text('Kata sandi lama salah.'), findsOneWidget);

      await tester.enterText(field('change-current'), backend.password);
      await tapAndSettle(tester, button('Simpan kata sandi'));
      expect(find.text('Sip, kata sandimu udah diganti'), findsOneWidget);
      expect(auth.token, 'token-2');

      await tapAndSettle(tester, button('Selesai'));
      expect(find.text('@steven'), findsWidgets);
    });

    testWidgets('a revoked token during a change returns to sign in', (
      tester,
    ) async {
      await pumpApp(tester, backend: backend, session: savedSession());
      await openAccount(tester);
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Ganti kata sandi'));
      backend.token = 'revoked-elsewhere';

      await tester.enterText(field('change-current'), 'x');
      await tester.enterText(field('change-new'), 'Daun-baru-2026');
      await tester.enterText(field('change-confirm'), 'Daun-baru-2026');
      await tapAndSettle(tester, button('Simpan kata sandi'));

      expect(find.textContaining('Sesi kamu udah habis'), findsOneWidget);
    });

    testWidgets('logs out after confirming', (tester) async {
      final auth = await pumpApp(
        tester,
        backend: backend,
        session: savedSession(),
      );
      await openAccount(tester);
      await openSettings(tester);

      await tapAndSettle(tester, button('Keluar'));
      expect(find.text('Mau keluar dulu?'), findsOneWidget);
      await tapAndSettle(tester, button('Nggak jadi'));
      expect(auth.isSignedIn, isTrue);

      await tapAndSettle(tester, button('Keluar'));
      await tapAndSettle(tester, button('Ya, keluar'));
      expect(auth.status, AuthStatus.signedOut);
      expect(backend.paths.last, 'POST logout/');
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
      expect(find.text('Kamu udah keluar'), findsOneWidget);
    });

    testWidgets('logs out from the home card', (tester) async {
      await pumpApp(tester, backend: backend, session: savedSession());
      await tapAndSettle(tester, find.text('Keluar'));
      await tapAndSettle(tester, button('Ya, keluar'));
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
    });

    testWidgets('logs out from the drawer', (tester) async {
      await pumpApp(tester, backend: backend, session: savedSession());
      await openAccount(tester);
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.text('Hai, steven'), findsOneWidget);

      await tapAndSettle(
        tester,
        find.descendant(of: find.byType(Drawer), matching: find.text('Keluar')),
      );
      await tapAndSettle(tester, button('Ya, keluar'));
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
    });

    testWidgets('invites a guest to sign in', (tester) async {
      await pumpApp(tester, backend: backend, guest: true);
      await openAccount(tester);
      expect(find.text('Kamu belum masuk'), findsOneWidget);

      await tapAndSettle(tester, button('Buat akun'));
      expect(find.text('Halo, salam kenal!'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Masuk'));
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
    });

    testWidgets('module checks send the token once signed in', (tester) async {
      final sent = <String?>[];
      ApiCheck.clientFactory = () => MockClient((request) async {
        sent.add(request.headers['Authorization']);
        return jsonResponse({'detail': 'admins only'}, 403);
      });
      await pumpApp(tester, backend: backend, session: savedSession());
      await tapAndSettle(tester, find.text('Dashboard'));

      expect(sent, contains('Token token-1'));
      expect(find.textContaining('has no access'), findsOneWidget);
    });
  });

  group('layout', () {
    for (final size in const [Size(320, 568), Size(1200, 800)]) {
      testWidgets('auth pages fit a ${size.width.toInt()}px screen', (
        tester,
      ) async {
        // Any overflow fails the test
        await pumpApp(tester, backend: backend, size: size);
        await tapAndSettle(tester, find.text('Daftar sekarang'));
        await tapAndSettle(tester, find.widgetWithText(TextButton, 'Masuk'));
        await tapAndSettle(tester, find.text('Lupa kata sandi?'));
        await tester.enterText(field('reset-email'), 'budi@ui.ac.id');
        await tapAndSettle(tester, button('Kirim tautan'));
        expect(find.text('Cek kotak masuk kamu'), findsOneWidget);
      });
    }

    testWidgets('large text does not overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, backend: backend, size: const Size(360, 740));
      await tapAndSettle(tester, find.text('Daftar sekarang'));
      expect(find.text('Halo, salam kenal!'), findsOneWidget);
    });

    testWidgets('the keyboard folds the illustration away', (tester) async {
      await pumpApp(tester, backend: backend, size: const Size(390, 760));
      const tagline = 'GAYA HIDUP BERKELANJUTAN';
      expect(find.text(tagline), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(find.text(tagline), findsNothing);
    });

    testWidgets('animations run without errors', (tester) async {
      tester.view.physicalSize = const Size(420, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = AuthController(
        api: backend.api,
        store: MemorySessionStore(),
      );
      await auth.restore();
      await tester.pumpWidget(SelarasApp(auth: auth));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.tap(button('Masuk')); // shake and shimmer
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.tap(find.text('Lupa kata sandi?')); // pinging step
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox()); // stop the loops
    });
  });
}

/// A controller that never finishes restoring.
class _Stalled extends AuthController {
  _Stalled(AuthController base) : super(api: base.api, store: base.store);

  @override
  Future<void> restore() async {}
}
