import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/utils/validators.dart';

import 'support/fake_backend.dart';

class _BrokenStore implements SessionStore {
  bool cleared = false;

  @override
  Future<AuthSession?> read() async => throw const FormatException('corrupt');

  @override
  Future<void> write(AuthSession session) async => throw Exception('full');

  @override
  Future<void> clear() async => cleared = true;
}

void main() {
  late FakeBackend backend;
  late MemorySessionStore store;
  late AuthController auth;

  setUp(() {
    backend = FakeBackend();
    store = MemorySessionStore();
    auth = AuthController(api: backend.api, store: store);
  });

  Future<void> signIn() async {
    await auth.restore();
    await auth.login(username: 'steven', password: backend.password);
  }

  group('restore', () {
    test('with nothing stored is signed out', () async {
      await auth.restore();
      expect(auth.status, AuthStatus.signedOut);
      expect(backend.requests, isEmpty);
    });

    test('trusts the stored session and checks it', () async {
      store.session = savedSession();
      await auth.restore();
      expect(auth.status, AuthStatus.signedIn);
      await pumpEventQueue();
      expect(backend.paths, ['GET me/']);
      expect(backend.requests.single.headers['Authorization'], 'Token token-1');
    });

    test('signs out when the server rejects the token', () async {
      store.session = savedSession('revoked');
      await auth.restore();
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedOut);
      expect(auth.notice, contains('udah habis'));
      expect(store.session, isNull);
    });

    test('stays signed in while offline', () async {
      backend.offline = true;
      store.session = savedSession();
      await auth.restore();
      await pumpEventQueue();
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user?.username, 'steven');
    });

    test('survives an unreadable or unwritable store', () async {
      final broken = _BrokenStore();
      final controller = AuthController(api: backend.api, store: broken);
      await controller.restore();
      expect(controller.status, AuthStatus.signedOut);
      expect(broken.cleared, isTrue);

      await controller.login(username: 'steven', password: backend.password);
      expect(controller.isSignedIn, isTrue);
    });
  });

  test('login saves the session', () async {
    await signIn();
    expect(auth.isSignedIn, isTrue);
    expect(store.session?.token, 'token-1');
    expect(backend.bodyOf(0), {
      'username': 'steven',
      'password': 'rahasia-hijau-1',
    });
    expect(backend.requests.first.headers, isNot(contains('Authorization')));
  });

  test('a wrong password is reported and nothing is saved', () async {
    await auth.restore();
    await expectLater(
      auth.login(username: 'steven', password: 'salah'),
      throwsA(
        isA<AuthException>()
            .having((e) => e.statusCode, 'status', 400)
            .having((e) => e.message, 'message', contains('salah')),
      ),
    );
    expect(auth.status, AuthStatus.signedOut);
    expect(store.session, isNull);
  });

  test('field errors and the lockout message are passed through', () async {
    backend.override = (_) => jsonResponse({
      'email': ['Email ini sudah terdaftar.'],
      'password': ['Terlalu pendek.', 'Terlalu umum.'],
    }, 400);
    await expectLater(
      auth.api.register(
        username: 'a',
        email: 'a@b.id',
        password: 'x',
        passwordConfirm: 'x',
      ),
      throwsA(
        isA<AuthException>().having((e) => e.fieldErrors, 'fields', {
          'email': 'Email ini sudah terdaftar.',
          'password': 'Terlalu pendek. Terlalu umum.',
        }),
      ),
    );

    backend.override = (_) =>
        jsonResponse({'detail': 'Terlalu banyak percobaan masuk.'}, 429);
    await expectLater(
      auth.api.login(username: 'a', password: 'b'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          'Terlalu banyak percobaan masuk.',
        ),
      ),
    );
  });

  test('non-JSON answers, redirects and outages become messages', () async {
    for (final response in [
      http.Response('<h1>Not Found</h1>', 404),
      http.Response('', 301, headers: {'location': 'https://elsewhere'}),
      jsonResponse({'token': 'x', 'user': <String, dynamic>{}}),
    ]) {
      backend.override = (_) => response;
      await expectLater(
        auth.api.login(username: 'a', password: 'b'),
        throwsA(isA<AuthException>()),
      );
    }
    expect(backend.requests.every((r) => !r.followRedirects), isTrue);

    backend
      ..override = null
      ..offline = true;
    await expectLater(
      auth.api.login(username: 'a', password: 'b'),
      throwsA(
        isA<AuthException>().having((e) => e.statusCode, 'status', isNull),
      ),
    );
  });

  test('changing the password swaps in the new token', () async {
    await signIn();
    await auth.changePassword(
      oldPassword: backend.password,
      newPassword: 'kata-sandi-baru-2',
      newPasswordConfirm: 'kata-sandi-baru-2',
    );
    expect(auth.token, 'token-2');
    expect(store.session?.token, 'token-2');
    expect(await auth.refreshUser(), isTrue);
  });

  test('changing the password with a dead token signs out', () async {
    await signIn();
    backend.token = 'rotated-elsewhere';
    await expectLater(
      auth.changePassword(
        oldPassword: 'a',
        newPassword: 'b',
        newPasswordConfirm: 'b',
      ),
      throwsA(isA<AuthException>()),
    );
    expect(auth.status, AuthStatus.signedOut);
  });

  test('logout revokes the token and forgets the session', () async {
    await signIn();
    expect(await auth.logout(), isTrue);
    expect(backend.paths.last, 'POST logout/');
    expect(auth.status, AuthStatus.signedOut);
    expect(auth.token, isNull);
    expect(store.session, isNull);
  });

  test('logout still works offline, and says so', () async {
    await signIn();
    backend.offline = true;
    expect(await auth.logout(), isFalse);
    expect(auth.status, AuthStatus.signedOut);
    expect(store.session, isNull);
  });

  test('password strength matches the website scale', () {
    expect(AuthValidators.passwordScore(''), 0);
    expect(AuthValidators.passwordScore('abc'), 1);
    expect(AuthValidators.passwordScore('123456789012'), 1);
    expect(AuthValidators.passwordScore('abcdefg1'), 2);
    expect(AuthValidators.passwordScore('Abcdefg1'), 3);
    expect(AuthValidators.passwordScore('Abcdefgh1!xy'), 4);
  });

  test('client-side validation', () {
    expect(AuthValidators.username('budi.s+1@x-_'), isNull);
    expect(AuthValidators.username('budi santoso'), isNotNull);
    expect(AuthValidators.email('budi@ui.ac.id'), isNull);
    expect(AuthValidators.email('budi@ui'), isNotNull);
    expect(AuthValidators.newPassword('12345678'), isNotNull);
    expect(AuthValidators.newPassword('1234567a'), isNull);
    expect(AuthValidators.confirmation('a', 'b'), isNotNull);
  });
}
