import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/data/profile_api.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/profile_controller.dart';
import 'package:selaras_mobile/features/accounts/utils/avatar_crop.dart';
import 'package:selaras_mobile/features/accounts/utils/dates.dart';

import 'support/fake_backend.dart';
import 'support/fake_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;
  late FakeProfile profile;
  late ProfileApi api;

  setUp(() {
    backend = FakeBackend();
    profile = FakeProfile(backend);
    api = ProfileApi(backend.api);
  });

  group('ProfileApi', () {
    test('reads the summary', () async {
      final summary = await api.summary('token-1');

      expect(summary.percent, 25);
      expect(summary.nextStep?.field, 'first_name');
      expect(summary.stats.map((stat) => stat.value), [3, 1, 2]);
      expect(summary.impact.articlesRead, 12);
      expect(summary.impact.longestStreak, 7);
      expect(summary.impact.likesReceived, 9);
    });

    test('reads earned and locked badges', () async {
      final badges = await api.badges('token-1');

      expect(badges.featuredId, 1);
      expect(badges.featured?.badge.name, 'Tunas Baru');
      expect(badges.earned.first.challengeTitle, 'Minggu Tanpa Plastik');
      expect(badges.earned.last.challengeTitle, isNull);
      expect(badges.locked.single.challengeTitles, ['Mandi Lima Menit']);
      expect(badges.total, 3);
    });

    test('sends only the editable fields', () async {
      final user = await api.update(
        'token-1',
        firstName: 'Steven',
        lastName: 'Dy',
        email: 'baru@example.com',
        bio: 'Suka sepedaan.',
      );

      expect(backend.requests.single.method, 'PATCH');
      expect(backend.bodyOf(0).keys, [
        'first_name',
        'last_name',
        'email',
        'bio',
      ]);
      expect(user.name, 'Steven Dy');
    });

    test('uploads the photo as multipart field "avatar"', () async {
      final user = await api.uploadAvatar('token-1', await twoTonePng());

      final request = backend.requests.single;
      expect(request.headers['content-type'], contains('multipart/form-data'));
      expect(
        String.fromCharCodes(request.bodyBytes),
        contains('name="avatar"; filename="avatar.png"'),
      );
      expect(user.avatarUrl, endsWith('baru.png'));
    });

    test('reports field errors', () async {
      profile.rejectUpdate = {
        'email': ['Email ini sudah terdaftar.'],
      };

      await expectLater(
        api.update(
          'token-1',
          firstName: '',
          lastName: '',
          email: 'dipakai@example.com',
          bio: '',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.fieldErrors['email'],
            'email',
            'Email ini sudah terdaftar.',
          ),
        ),
      );
    });

    test('rejects a payload it does not recognise', () async {
      backend.override = (_) => jsonResponse({'unexpected': true});

      await expectLater(api.summary('token-1'), throwsA(isA<AuthException>()));
    });
  });

  group('ProfileController', () {
    Future<AuthController> signedIn() async {
      final auth = AuthController(
        api: backend.api,
        store: MemorySessionStore(savedSession()),
      );
      await auth.restore();
      return auth;
    }

    test('loads the summary and badges', () async {
      final controller = ProfileController(await signedIn());

      final loading = controller.load();
      expect(controller.loading, isTrue);
      await loading;

      expect(controller.loading, isFalse);
      expect(controller.error, isNull);
      expect(controller.summary?.percent, 25);
      expect(controller.badges?.earned, hasLength(2));
    });

    test('keeps what it had when a reload fails', () async {
      final controller = ProfileController(await signedIn());
      await controller.load();

      profile.broken = true;
      await controller.load();

      expect(controller.error, 'Server lagi bermasalah.');
      expect(controller.summary, isNotNull);
    });

    test('signs out when the token is no longer accepted', () async {
      final auth = await signedIn();
      backend.token = 'berbeda';

      await ProfileController(auth).load();

      expect(auth.isSignedIn, isFalse);
      expect(auth.notice, isNotNull);
    });

    test('saves the profile into the session', () async {
      final auth = await signedIn();

      await ProfileController(auth).save(
        firstName: 'Steven',
        lastName: '',
        email: 'steven@example.com',
        bio: 'Halo',
      );

      expect(auth.user?.firstName, 'Steven');
      expect(auth.user?.bio, 'Halo');
      expect((await auth.store.read())?.user.bio, 'Halo');
    });

    test('adds and removes the photo', () async {
      final auth = await signedIn();
      final controller = ProfileController(auth);

      await controller.uploadAvatar(await twoTonePng());
      expect(auth.user?.avatarUrl, endsWith('baru.png'));

      await controller.removeAvatar();
      expect(auth.user?.avatarUrl, isEmpty);
    });

    test('changes the featured badge and returns the old one', () async {
      final controller = ProfileController(await signedIn());
      await controller.load();

      final previous = await controller.setFeatured(2);
      expect(previous, 1);
      expect(controller.badges?.featuredId, 2);

      await controller.setFeatured(null);
      expect(controller.badges?.featured, isNull);
      expect(backend.bodyOf(backend.requests.length - 1), {'user_badge': null});
    });
  });

  group('photo crop', () {
    test('finds the square that is on screen', () {
      const image = Size(400, 200);

      // 200px viewport showing a 400x200 photo scaled to cover it
      expect(
        visibleSquare(
          image: image,
          viewport: 200,
          scale: 1,
          translation: const Offset(-100, 0),
        ),
        const Rect.fromLTWH(100, 0, 200, 200),
      );
      // Zoomed in twice: half as much of the photo is visible
      expect(
        visibleSquare(
          image: image,
          viewport: 200,
          scale: 2,
          translation: Offset.zero,
        ),
        const Rect.fromLTWH(0, 0, 100, 100),
      );
    });

    test('never leaves the photo', () {
      final area = visibleSquare(
        image: const Size(400, 200),
        viewport: 200,
        scale: 1,
        translation: const Offset(-9999, 50),
      );

      expect(area, const Rect.fromLTWH(200, 0, 200, 200));
    });

    test('renders the chosen area as a 512px PNG', () async {
      final png = await cropToPng(
        await twoTonePng(),
        const Rect.fromLTWH(20, 0, 20, 20),
      );

      expect(png.length, lessThan(2 * 1024 * 1024));
      final codec = await ui.instantiateImageCodec(png);
      final image = (await codec.getNextFrame()).image;
      expect((image.width, image.height), (512, 512));
      final pixels = await image.toByteData();
      final middle = (256 * 512 + 256) * 4;
      expect(pixels!.getUint8(middle + 2), 255, reason: 'blue half');
      expect(pixels.getUint8(middle), 0);
    });
  });

  test('dates are written in Indonesian', () {
    expect(formatDate(DateTime(2026, 8, 17)), '17 Agustus 2026');
  });
}
