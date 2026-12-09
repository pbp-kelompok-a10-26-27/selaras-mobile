import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/constants/app_colors.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/core/network/api_check.dart';
import 'package:selaras_mobile/core/widgets/app_button.dart';
import 'package:selaras_mobile/core/widgets/app_select_field.dart';
import 'package:selaras_mobile/features/accounts/data/avatar_picker.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/main.dart';

import 'support/fake_backend.dart';
import 'support/fake_profile.dart';

Finder field(String key) => find.byKey(Key(key));
Finder button(String label) => find.widgetWithText(AppButton, label);
final Finder dropdown = find.byType(AppSelectField<int?>);

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Finder inside(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

Future<void> openSettings(WidgetTester tester) =>
    tapAndSettle(tester, find.text('Pengaturan'));

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

class _FakePicker extends AvatarPicker {
  Uint8List? result;
  Object? failure;
  final List<AvatarSource> asked = [];

  @override
  Future<Uint8List?> pick(AvatarSource source) async {
    asked.add(source);
    if (failure != null) throw failure!;
    return result;
  }
}

/// Image decoding is real async work, which the test clock does not advance.
Future<void> settleImages(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  late FakeBackend backend;
  late FakeProfile profile;
  late _FakePicker picker;
  final original = AvatarPicker.instance;

  setUp(() {
    backend = FakeBackend();
    profile = FakeProfile(backend);
    AvatarPicker.instance = picker = _FakePicker();
    ApiCheck.clientFactory = () =>
        MockClient((_) async => jsonResponse({'detail': 'no token'}, 401));
  });
  tearDown(() {
    AvatarPicker.instance = original;
    ApiCheck.clientFactory = http.Client.new;
  });

  Future<void> openAccount(
    WidgetTester tester, {
    Size size = const Size(420, 3200),
  }) async {
    await pumpApp(
      tester,
      backend: backend,
      session: savedSession(),
      size: size,
    );
    // The bottom bar is the way to the account page
    await tapAndSettle(tester, find.text('Akun').last);
  }

  group('account page', () {
    testWidgets('shows who is signed in and how complete the profile is', (
      tester,
    ) async {
      await openAccount(tester);

      expect(find.text('@steven'), findsWidgets);
      expect(find.text('steven@example.com'), findsOneWidget);
      expect(find.text('Profilmu 25% lengkap'), findsOneWidget);
    });

    testWidgets('shows ticket numbers, impact and badges', (tester) async {
      await openAccount(tester);

      expect(find.text('Tiket dibuat'), findsOneWidget);
      expect(find.text('Dampakmu'), findsOneWidget);
      expect(find.text('Artikel dibaca'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('7 hari'), findsOneWidget);
      expect(find.text('Tunas Baru'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
    });

    testWidgets('offers a retry when the data does not arrive', (tester) async {
      profile.broken = true;
      await openAccount(tester);

      expect(find.text('Datanya belum kebuka'), findsOneWidget);
      // The rest of the page still works
      await openSettings(tester);
      expect(find.text('Ganti kata sandi'), findsOneWidget);
      await tapAndSettle(tester, find.text('Aktivitas'));

      profile.broken = false;
      await tapAndSettle(tester, button('Coba lagi'));
      expect(find.text('Datanya belum kebuka'), findsNothing);
      expect(find.text('Profilmu 25% lengkap'), findsOneWidget);
    });

    testWidgets('copies the username', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await openAccount(tester);

      await tapAndSettle(tester, find.byTooltip('Salin username'));

      expect(copied, 'steven');
      expect(find.text('Username kesalin'), findsOneWidget);
    });

    testWidgets('celebrates a complete profile', (tester) async {
      profile
        ..firstName = 'Steven'
        ..lastName = 'Dy'
        ..bio = 'Halo';
      await openAccount(tester);

      expect(find.text('Profilmu udah lengkap. Mantap!'), findsOneWidget);
    });
  });

  group('account page interactions', () {
    testWidgets('keeps activity and settings on their own tabs', (
      tester,
    ) async {
      await openAccount(tester);
      expect(find.text('Dampakmu'), findsOneWidget);
      expect(find.text('Ganti kata sandi'), findsNothing);

      await openSettings(tester);

      expect(find.text('Ganti kata sandi'), findsOneWidget);
      expect(find.text('1 November 2026'), findsOneWidget);
      expect(find.text('Dampakmu'), findsNothing);

      // Coming back from a page lands on the same tab
      await tapAndSettle(tester, find.text('Ganti kata sandi'));
      await back(tester);
      expect(find.text('1 November 2026'), findsOneWidget);
    });

    testWidgets('offers four quick actions', (tester) async {
      await openAccount(tester);

      await tapAndSettle(tester, find.text('Kata sandi'));
      expect(find.text('Kata sandi saat ini'), findsOneWidget);
      await back(tester);

      await tapAndSettle(tester, find.text('Lencana'));
      expect(title('Lencana'), findsOneWidget);
      await back(tester);

      await tapAndSettle(tester, find.text('Ganti foto'));
      expect(find.text('Pilih dari galeri'), findsOneWidget);
    });

    testWidgets('folds the header into a compact bar on scroll', (
      tester,
    ) async {
      await openAccount(tester, size: const Size(390, 700));
      expect(find.byKey(const Key('compact-title')), findsNothing);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(inside('compact-title', 'steven'), findsOneWidget);
    });

    testWidgets('an impact tile opens its module', (tester) async {
      await openAccount(tester);

      await tapAndSettle(tester, find.text('Artikel dibaca'));

      expect(title('Articles & Education'), findsOneWidget);
    });

    testWidgets('a badge opens its details right there', (tester) async {
      await openAccount(tester);

      await tapAndSettle(tester, find.text('Pejuang Sepeda'));
      expect(find.text('Lencana Pejuang Sepeda'), findsOneWidget);
      await tapAndSettle(tester, button('Pasang di samping nama'));

      expect(profile.featured, 2);
    });

    testWidgets('runs its animations without errors', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = AuthController(
        api: backend.api,
        store: MemorySessionStore(savedSession()),
      );
      await auth.restore();
      await tester.pumpWidget(SelarasApp(auth: auth));
      Future<void> frames() async {
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await frames();
      await tester.tap(find.text('Akun').last);
      await frames();
      expect(find.text('12'), findsOneWidget, reason: 'counted all the way');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await frames();
      await tester.tap(find.text('Pengaturan'));
      await frames();

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('finishing touches', () {
    testWidgets('account pages share one header colour', (tester) async {
      await openAccount(tester);
      Color? header() =>
          tester.widget<AppBar>(find.byType(AppBar).last).backgroundColor;

      for (final shortcut in ['Edit profil', 'Lencana', 'Kata sandi']) {
        await tapAndSettle(tester, find.text(shortcut));
        if (shortcut != 'Kata sandi') {
          expect(header(), AppColors.secondary700, reason: shortcut);
        }
        await back(tester);
      }
    });

    testWidgets('name fields are not cluttered with counters', (tester) async {
      await openAccount(tester);
      await tapAndSettle(tester, find.text('Edit profil'));

      expect(find.textContaining('/150'), findsNothing);
      expect(find.text('0/200'), findsOneWidget, reason: 'the bio keeps it');
    });

    testWidgets('keeps the ticket numbers in one row on a small phone', (
      tester,
    ) async {
      await openAccount(tester);
      // Shrunk after Home has left: its own grid overflows this narrow
      tester.view.physicalSize = const Size(320, 3200);
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('Tiket dibuat')).dy,
        tester.getTopLeft(find.text('Terjawab')).dy,
      );
    });
  });

  group('edit profile', () {
    Future<void> open(WidgetTester tester) async {
      await openAccount(tester);
      await tapAndSettle(tester, find.text('Edit profil'));
    }

    AppButton save(WidgetTester tester) => tester.widget(button('Simpan'));

    testWidgets('saves changes and returns with a confirmation', (
      tester,
    ) async {
      await open(tester);
      expect(save(tester).onPressed, isNull, reason: 'nothing changed yet');

      await tester.enterText(field('profile-first-name'), 'Steven');
      await tester.enterText(field('profile-bio'), 'Suka sepedaan.');
      await tester.pumpAndSettle();
      expect(save(tester).onPressed, isNotNull);

      await tapAndSettle(tester, button('Simpan'));

      expect(profile.firstName, 'Steven');
      expect(profile.bio, 'Suka sepedaan.');
      expect(find.text('Sip, profilmu udah kesimpan'), findsOneWidget);
      // Back on the account page, with fresh numbers
      expect(find.text('Profilmu 75% lengkap'), findsOneWidget);
    });

    testWidgets('previews the profile while typing', (tester) async {
      await open(tester);
      expect(inside('profile-preview', '25% lengkap'), findsOneWidget);

      await tester.enterText(field('profile-first-name'), 'Budi');
      await tester.enterText(field('profile-bio'), 'Rajin menanam.');
      await tester.pumpAndSettle();

      expect(inside('profile-preview', 'Budi'), findsOneWidget);
      expect(inside('profile-preview', 'Rajin menanam.'), findsOneWidget);
      expect(inside('profile-preview', '75% lengkap'), findsOneWidget);
      expect(find.text('2 perubahan belum disimpan'), findsOneWidget);
    });

    testWidgets('puts both names on one line when there is room', (
      tester,
    ) async {
      await openAccount(tester, size: const Size(600, 3200));
      await tapAndSettle(tester, find.text('Edit profil'));

      expect(
        tester.getTopLeft(field('profile-first-name')).dy,
        tester.getTopLeft(field('profile-last-name')).dy,
      );
    });

    testWidgets('opens on the field a completion step asks for', (
      tester,
    ) async {
      await openAccount(tester);

      await tapAndSettle(tester, find.text('Isi nama depan'));

      final input = tester.widget<TextField>(
        find.descendant(
          of: field('profile-first-name'),
          matching: find.byType(TextField),
        ),
      );
      expect(input.focusNode?.hasFocus, isTrue);
    });

    testWidgets('can put the saved values back', (tester) async {
      await open(tester);
      await tester.enterText(field('profile-first-name'), 'Salah ketik');
      await tester.pumpAndSettle();

      await tapAndSettle(tester, button('Balikin'));

      expect(find.text('Salah ketik'), findsNothing);
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('asks before throwing changes away', (tester) async {
      await open(tester);
      await tester.enterText(field('profile-first-name'), 'Steven');
      await tester.pumpAndSettle();

      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.text('Buang perubahan?'), findsOneWidget);
      await tapAndSettle(tester, button('Lanjut edit'));
      expect(field('profile-first-name'), findsOneWidget);

      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, button('Buang'));
      expect(field('profile-first-name'), findsNothing);
      expect(profile.firstName, isEmpty);
    });

    testWidgets('leaves at once when nothing changed', (tester) async {
      await open(tester);

      await tapAndSettle(tester, find.byType(BackButton));

      expect(find.text('Buang perubahan?'), findsNothing);
      expect(field('profile-first-name'), findsNothing);
    });

    testWidgets('catches a bad email before sending', (tester) async {
      await open(tester);
      await tester.enterText(field('profile-email'), 'bukan-email');
      await tester.pumpAndSettle();

      await tapAndSettle(tester, button('Simpan'));

      expect(find.text('Format email belum benar.'), findsOneWidget);
      expect(backend.paths, isNot(contains('PATCH me/')));
    });

    testWidgets('puts server errors on their field', (tester) async {
      await open(tester);
      profile.rejectUpdate = {
        'email': ['Email ini sudah terdaftar.'],
      };
      await tester.enterText(field('profile-email'), 'dipakai@example.com');
      await tester.pumpAndSettle();

      await tapAndSettle(tester, button('Simpan'));

      expect(find.text('Email ini sudah terdaftar.'), findsOneWidget);
      expect(field('profile-email'), findsOneWidget);
    });
  });

  group('profile photo', () {
    Future<void> openPhotoSheet(WidgetTester tester) async {
      await openAccount(tester);
      await tapAndSettle(tester, find.byTooltip('Ganti foto profil'));
    }

    testWidgets('crops a gallery photo and uploads it', (tester) async {
      picker.result = await tester.runAsync(twoTonePng);
      await openPhotoSheet(tester);
      expect(find.text('Hapus foto'), findsNothing, reason: 'no photo yet');

      await tester.tap(find.text('Pilih dari galeri'));
      await settleImages(tester);
      expect(find.text('Atur fotomu'), findsOneWidget);

      await tester.tap(button('Pakai foto ini'));
      await settleImages(tester);

      expect(picker.asked, [AvatarSource.gallery]);
      expect(backend.paths, contains('POST me/avatar/'));
      expect(find.text('Foto barumu udah kepasang'), findsOneWidget);
      expect(find.text('Atur fotomu'), findsNothing);
    });

    testWidgets('can cancel on the crop page', (tester) async {
      picker.result = await tester.runAsync(twoTonePng);
      await openPhotoSheet(tester);
      await tester.tap(find.text('Ambil dari kamera'));
      await settleImages(tester);

      await tapAndSettle(tester, button('Batal'));

      expect(picker.asked, [AvatarSource.camera]);
      expect(backend.paths, isNot(contains('POST me/avatar/')));
    });

    testWidgets('can zoom with buttons and start over', (tester) async {
      picker.result = await tester.runAsync(twoTonePng);
      await openPhotoSheet(tester);
      await tester.tap(find.text('Pilih dari galeri'));
      await settleImages(tester);
      double zoom() => tester.widget<Slider>(find.byType(Slider)).value;
      expect(zoom(), 1);

      await tapAndSettle(tester, find.byTooltip('Perbesar'));
      expect(zoom(), greaterThan(1));

      await tapAndSettle(tester, find.byTooltip('Atur ulang'));
      expect(zoom(), 1);
    });

    testWidgets('does nothing when no photo is chosen', (tester) async {
      await openPhotoSheet(tester);

      await tapAndSettle(tester, find.text('Pilih dari galeri'));

      expect(find.text('Atur fotomu'), findsNothing);
    });

    testWidgets('explains when the camera cannot be used', (tester) async {
      picker.failure = PlatformException(code: 'camera_access_denied');
      await openPhotoSheet(tester);

      await tapAndSettle(tester, find.text('Ambil dari kamera'));

      expect(find.text('Fotonya belum bisa diambil'), findsOneWidget);
    });

    testWidgets('removes the photo after asking', (tester) async {
      profile.avatarUrl = 'http://127.0.0.1:8000/media/avatars/lama.png';
      await openPhotoSheet(tester);

      await tapAndSettle(tester, find.text('Hapus foto'));
      expect(find.text('Hapus foto profil?'), findsOneWidget);
      await tapAndSettle(tester, button('Hapus'));

      expect(backend.paths, contains('DELETE me/avatar/'));
      expect(find.text('Foto profil udah dihapus'), findsOneWidget);
    });
  });

  group('badges', () {
    Future<void> open(WidgetTester tester) async {
      await openAccount(tester);
      await tapAndSettle(tester, find.text('Lihat semua'));
    }

    testWidgets('lists earned and locked badges, and filters them', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Pejuang Sepeda'), findsOneWidget);
      expect(find.text('Hemat Air'), findsOneWidget);
      expect(find.text('Dapetin di “Mandi Lima Menit”'), findsOneWidget);

      await tapAndSettle(tester, find.text('Belum dapet'));
      expect(find.text('Pejuang Sepeda'), findsNothing);
      expect(find.text('Hemat Air'), findsOneWidget);

      await tapAndSettle(tester, find.text('Udah dapet'));
      expect(find.text('Pejuang Sepeda'), findsOneWidget);
      expect(find.text('Hemat Air'), findsNothing);
    });

    testWidgets('shows how the name looks with the badge', (tester) async {
      await open(tester);

      expect(inside('badge-showcase', 'steven'), findsOneWidget);
      expect(inside('badge-showcase', 'Tunas Baru'), findsOneWidget);
    });

    testWidgets('a locked badge points to the challenges', (tester) async {
      await open(tester);

      await tapAndSettle(tester, find.text('Hemat Air'));
      expect(find.text('Lencana Hemat Air'), findsOneWidget);
      await tapAndSettle(tester, button('Cari challenge'));

      expect(title('Green Challenges'), findsOneWidget);
    });

    testWidgets('adds columns as the screen gets wider', (tester) async {
      await open(tester);
      double top(String name) => tester.getTopLeft(find.text(name).last).dy;
      expect(top('Pejuang Sepeda'), top('Tunas Baru'));
      expect(top('Hemat Air'), greaterThan(top('Tunas Baru')));

      tester.view.physicalSize = const Size(900, 3200);
      await tester.pumpAndSettle();
      expect(top('Hemat Air'), top('Pejuang Sepeda'));
    });

    testWidgets('picks the featured badge from the dropdown, with undo', (
      tester,
    ) async {
      await open(tester);

      await tapAndSettle(tester, dropdown);
      await tapAndSettle(tester, find.text('Pejuang Sepeda').last);

      expect(profile.featured, 2);
      expect(find.text('Lencana kepasang'), findsOneWidget);

      await tapAndSettle(tester, find.text('Batalkan'));
      expect(profile.featured, 1);
    });

    testWidgets('can feature a badge from its details', (tester) async {
      await open(tester);

      await tapAndSettle(tester, find.text('Pejuang Sepeda'));
      expect(find.text('Lencana Pejuang Sepeda'), findsOneWidget);
      await tapAndSettle(tester, button('Pasang di samping nama'));

      expect(profile.featured, 2);
    });

    testWidgets('can hide the featured badge', (tester) async {
      await open(tester);

      await tapAndSettle(tester, dropdown);
      await tapAndSettle(tester, find.text('Nggak usah ditampilin'));

      expect(profile.featured, isNull);
      expect(find.text('Lencana disembunyiin'), findsOneWidget);
    });

    testWidgets('keeps the old choice when saving fails', (tester) async {
      await open(tester);
      profile.broken = true;

      await tapAndSettle(tester, dropdown);
      await tapAndSettle(tester, find.text('Pejuang Sepeda').last);

      expect(find.text('Server lagi bermasalah.'), findsOneWidget);
      expect(profile.featured, 1);
    });
  });

  group('when the session ends', () {
    void expectSignIn() {
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
      expect(find.textContaining('Sesi kamu udah habis'), findsOneWidget);
    }

    testWidgets('saving the profile returns to sign in', (tester) async {
      await openAccount(tester);
      await tapAndSettle(tester, find.text('Edit profil'));
      await tester.enterText(field('profile-bio'), 'Halo');
      await tester.pumpAndSettle();
      backend.token = 'dicabut';

      await tapAndSettle(tester, button('Simpan'));

      expectSignIn();
    });

    testWidgets('choosing a badge returns to sign in', (tester) async {
      await openAccount(tester);
      await tapAndSettle(tester, find.text('Lihat semua'));
      backend.token = 'dicabut';

      await tapAndSettle(tester, dropdown);
      await tapAndSettle(tester, find.text('Pejuang Sepeda').last);

      expectSignIn();
    });

    testWidgets('uploading a photo returns to sign in', (tester) async {
      picker.result = await tester.runAsync(twoTonePng);
      await openAccount(tester);
      await tapAndSettle(tester, find.byTooltip('Ganti foto profil'));
      await tester.tap(find.text('Pilih dari galeri'));
      await settleImages(tester);
      backend.token = 'dicabut';

      await tester.tap(button('Pakai foto ini'));
      await settleImages(tester);

      expectSignIn();
    });
  });

  testWidgets('the badge change can be undone after leaving the page', (
    tester,
  ) async {
    await openAccount(tester);
    await tapAndSettle(tester, find.text('Lihat semua'));
    await tapAndSettle(tester, dropdown);
    await tapAndSettle(tester, find.text('Pejuang Sepeda').last);

    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.text('Batalkan'));

    expect(profile.featured, 1);
  });

  group('layout', () {
    testWidgets('fits a small phone with large text', (tester) async {
      await openAccount(tester);
      // The home grid is not part of this module, so it is taken off the stack
      // before the screen shrinks. Any overflow from here on fails the test.
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamedAndRemoveUntil(AppRoutes.accounts, (_) => false);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(320, 6000);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      await tapAndSettle(tester, find.text('Lihat semua'));
      await tapAndSettle(tester, find.byType(BackButton));
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Aktivitas'));
      await tapAndSettle(tester, find.text('Edit profil'));
      expect(field('profile-bio'), findsOneWidget);
    });

    testWidgets('splits into two panes on a wide screen', (tester) async {
      await openAccount(tester, size: const Size(1200, 900));

      final identity = tester.getRect(
        find.byKey(const Key('account-identity')),
      );
      final content = tester.getRect(find.byKey(const Key('account-content')));
      expect(identity.right, lessThanOrEqualTo(content.left));
      expect(content.width, lessThanOrEqualTo(560));
    });

    testWidgets('keeps a readable column between phone and tablet', (
      tester,
    ) async {
      await openAccount(tester, size: const Size(700, 3200));

      expect(
        tester.getSize(find.byKey(const Key('account-content'))).width,
        lessThanOrEqualTo(560),
      );
    });

    testWidgets('works on a phone held sideways', (tester) async {
      await openAccount(tester);
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();

      await openSettings(tester);
      await tester.ensureVisible(button('Keluar'));
      await tester.pumpAndSettle();
      expect(button('Keluar'), findsOneWidget);
    });
  });
}
