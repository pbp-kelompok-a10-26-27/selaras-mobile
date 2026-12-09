import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/core/widgets/app_button.dart';
import 'package:selaras_mobile/core/widgets/user_avatar.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';

import '../support/fake_backend.dart';
import '../support/fake_home.dart';

Finder button(String label) => find.widgetWithText(AppButton, label);
Finder choice(String value) => find.byKey(Key('choice-$value'));
Finder preview(String text) => find.descendant(
  of: find.byKey(const Key('profile-preview')),
  matching: find.text(text),
);

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle();

Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label));
  await settle(tester);
  await tester.tap(button(label));
  await settle(tester);
}

Future<void> tapChoice(WidgetTester tester, String value) async {
  await tester.ensureVisible(choice(value));
  await settle(tester);
  await tester.tap(choice(value));
  await settle(tester);
}

void main() {
  late FakeBackend backend;

  setUp(() {
    backend = FakeBackend();
    FakeHome(backend);
  });

  Future<AuthController> open(WidgetTester tester) async {
    final auth = await pumpApp(
      tester,
      backend: backend,
      session: savedSession(),
      size: const Size(420, 1400),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed(AppRoutes.personalization);
    await settle(tester);
    return auth;
  }

  List<String> paths() => backend.paths;

  group('first step: who you are', () {
    testWidgets('shows how you will look, live as you type', (tester) async {
      await open(tester);

      expect(find.text('Kenalan dulu, yuk'), findsOneWidget);
      expect(find.text('Langkah 1 dari 5'), findsOneWidget);
      expect(
        find.text('Kamu akan ditampilkan seperti ini di SELARAS!'),
        findsOneWidget,
      );
      expect(preview('@steven'), findsOneWidget);
      expect(preview('steven'), findsOneWidget);
      expect(preview('S'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('personal-name')),
        'Budi Santoso',
      );
      await tester.pump();

      expect(preview('Budi Santoso'), findsOneWidget);
      expect(preview('BS'), findsOneWidget);
      expect(preview('@steven'), findsOneWidget);
    });

    testWidgets('the picture can be changed from the preview', (tester) async {
      await open(tester);

      await tester.tap(find.byKey(const Key('personal-photo')));
      await settle(tester);

      expect(find.text('Foto profil'), findsOneWidget);
      expect(find.text('Pilih dari galeri'), findsOneWidget);
      expect(find.text('Ambil dari kamera'), findsOneWidget);
    });

    testWidgets('moving on saves a changed name once', (tester) async {
      final auth = await open(tester);
      await tester.enterText(
        find.byKey(const Key('personal-name')),
        'Budi Santoso',
      );

      await tapButton(tester, 'Lanjut');

      expect(paths(), contains('PATCH me/'));
      expect(backend.profile['first_name'], 'Budi Santoso');
      expect(auth.user?.firstName, 'Budi Santoso');
      expect(find.text('Langkah 2 dari 5'), findsOneWidget);
    });

    testWidgets('an unchanged name is not sent', (tester) async {
      await open(tester);

      await tapButton(tester, 'Lanjut');

      expect(paths(), isNot(contains('PATCH me/')));
    });
  });

  group('choosing', () {
    Future<void> toGender(WidgetTester tester) async {
      await open(tester);
      await tapButton(tester, 'Lanjut');
    }

    testWidgets('a choice shows up in the preview at once', (tester) async {
      await toGender(tester);

      expect(find.text('Langkah 2 dari 5'), findsOneWidget);
      await tapChoice(tester, 'female');

      expect(preview('Perempuan'), findsOneWidget);
    });

    testWidgets('the button says skip until something is picked', (
      tester,
    ) async {
      await toGender(tester);

      expect(button('Lewati'), findsOneWidget);
      expect(button('Lanjut'), findsNothing);

      await tapChoice(tester, 'male');
      expect(button('Lanjut'), findsOneWidget);

      // Picking the same again takes it back
      await tapChoice(tester, 'male');
      expect(button('Lewati'), findsOneWidget);
      expect(preview('Laki-laki'), findsNothing);
    });

    testWidgets('only one gender, age and profession at a time', (
      tester,
    ) async {
      await toGender(tester);
      await tapChoice(tester, 'female');
      await tapChoice(tester, 'male');

      expect(preview('Laki-laki'), findsOneWidget);
      expect(preview('Perempuan'), findsNothing);
    });

    testWidgets('going back keeps your answers', (tester) async {
      await toGender(tester);
      await tapChoice(tester, 'female');
      await tapButton(tester, 'Lanjut');
      expect(find.text('Langkah 3 dari 5'), findsOneWidget);

      await tester.tap(find.byKey(const Key('personal-back')));
      await settle(tester);

      expect(find.text('Langkah 2 dari 5'), findsOneWidget);
      expect(preview('Perempuan'), findsOneWidget);
    });

    testWidgets('interests can be many, and taken back', (tester) async {
      await toGender(tester);
      for (var i = 0; i < 3; i++) {
        await tapButton(tester, 'Lewati');
      }
      expect(find.text('Langkah 5 dari 5'), findsOneWidget);

      await tapChoice(tester, 'daur-ulang');
      await tapChoice(tester, 'berkebun');
      expect(preview('Daur Ulang'), findsOneWidget);
      expect(preview('Berkebun'), findsOneWidget);

      await tapChoice(tester, 'daur-ulang');
      expect(preview('Daur Ulang'), findsNothing);
      expect(preview('Berkebun'), findsOneWidget);
    });

    testWidgets('no options yet means a retry, not a blank page', (
      tester,
    ) async {
      var fail = true;
      final previous = backend.override;
      backend.override = (request) {
        if (fail && request.url.path.endsWith('/options/')) {
          return jsonResponse({'detail': 'Server lagi sibuk.'}, 500);
        }
        return previous?.call(request);
      };
      await toGender(tester);

      expect(find.text('Coba lagi'), findsOneWidget);
      expect(choice('female'), findsNothing);

      fail = false;
      await tester.tap(find.text('Coba lagi'));
      await settle(tester);

      expect(choice('female'), findsOneWidget);
    });
  });

  group('finishing', () {
    Future<void> toLastStep(WidgetTester tester) async {
      await open(tester);
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, 'female');
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, '18_24');
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, 'college');
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, 'daur-ulang');
      await tapChoice(tester, 'berkebun');
    }

    testWidgets('saves every answer in one go', (tester) async {
      final auth = await open(tester);
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, 'female');
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, '18_24');
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, 'college');
      await tapButton(tester, 'Lanjut');
      await tapChoice(tester, 'daur-ulang');
      await tapChoice(tester, 'berkebun');

      await tapButton(tester, 'Selesai');

      final saved = backend.requests.lastWhere(
        (r) => r.url.path.endsWith('/me/personalization/'),
      );
      expect(saved.method, 'PATCH');
      expect(backend.profile['gender'], 'female');
      expect(backend.profile['age_group'], '18_24');
      expect(backend.profile['profession'], 'college');
      expect(backend.profile['interests'], ['daur-ulang', 'berkebun']);
      expect(auth.user?.personalized, isTrue);
    });

    testWidgets('then celebrates with a summary and leads to Beranda', (
      tester,
    ) async {
      await toLastStep(tester);
      await tapButton(tester, 'Selesai');

      expect(find.text('Berandamu udah disesuaikan!'), findsOneWidget);
      expect(preview('Perempuan'), findsOneWidget);
      expect(preview('Mahasiswa'), findsOneWidget);
      expect(preview('Daur Ulang'), findsOneWidget);

      await tapButton(tester, 'Mulai jelajah');

      expect(find.text('Akses cepat'), findsOneWidget);
      expect(find.byKey(const Key('profile-preview')), findsNothing);
    });

    testWidgets('skipping everything still marks it done', (tester) async {
      final auth = await open(tester);
      for (var i = 0; i < 5; i++) {
        await tapButton(
          tester,
          i == 0
              ? 'Lanjut'
              : i == 4
              ? 'Selesai'
              : 'Lewati',
        );
      }

      expect(
        backend.requests
            .where((r) => r.url.path.endsWith('/me/personalization/'))
            .single
            .body,
        '{}',
      );
      expect(auth.user?.personalized, isTrue);
    });

    testWidgets('a failed save stays put and can be retried', (tester) async {
      var fail = true;
      final previous = backend.override;
      backend.override = (request) {
        if (fail && request.url.path.endsWith('/me/personalization/')) {
          return jsonResponse({'detail': 'Server lagi sibuk.'}, 500);
        }
        return previous?.call(request);
      };
      await toLastStep(tester);

      await tapButton(tester, 'Selesai');

      expect(find.text('Server lagi sibuk.'), findsOneWidget);
      expect(find.text('Berandamu udah disesuaikan!'), findsNothing);
      // The answers are still there
      expect(preview('Daur Ulang'), findsOneWidget);

      fail = false;
      await tapButton(tester, 'Selesai');
      expect(find.text('Berandamu udah disesuaikan!'), findsOneWidget);
    });
  });

  testWidgets('the avatar shows the photo of an account that has one', (
    tester,
  ) async {
    backend.profile['avatar_url'] = 'https://example.com/me.png';
    final auth = await open(tester);
    await auth.refreshUser();
    await settle(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('profile-preview')),
        matching: find.byType(UserAvatar),
      ),
      findsOneWidget,
    );
    expect(auth.user?.avatarUrl, 'https://example.com/me.png');
  });
}
