import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/models/app_user.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/main.dart';

const AppUser steven = AppUser(
  id: 'u-1',
  username: 'steven',
  email: 'steven@example.com',
  displayName: 'Steven',
);

Map<String, dynamic> _userJson(String username) => {
  'id': 'u-1',
  'username': username,
  'email': '$username@example.com',
  'first_name': '',
  'last_name': '',
  'display_name': username,
  'bio': null,
  'avatar_url': '',
  'role': 'user',
  'date_joined': '2026-11-01T10:00:00+07:00',
};

http.Response jsonResponse(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json'},
);

/// A tiny stand-in for the accounts API. [override] can answer any request
/// first, to script failures.
class FakeBackend {
  final List<http.Request> requests = [];
  http.Response? Function(http.Request request)? override;
  bool offline = false;
  String password = 'rahasia-hijau-1';
  String token = 'token-1';

  AuthApi get api => AuthApi(clientFactory: () => MockClient(_handle));

  List<String> get paths => [
    for (final r in requests)
      '${r.method} ${r.url.path.replaceFirst('/api/v1/accounts/', '')}',
  ];

  Map<String, dynamic> bodyOf(int index) =>
      jsonDecode(requests[index].body) as Map<String, dynamic>;

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    if (offline) throw http.ClientException('connection refused');
    final scripted = override?.call(request);
    if (scripted != null) return scripted;

    final path = request.url.path.replaceFirst('/api/v1/accounts/', '');
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    final authorized = request.headers['Authorization'] == 'Token $token';
    final denied = jsonResponse({'detail': 'Token tidak valid.'}, 401);

    switch (path) {
      case 'login/':
        if (body['password'] != password) {
          return jsonResponse({
            'non_field_errors': ['Nama pengguna atau kata sandi salah.'],
          }, 400);
        }
        return jsonResponse({
          'token': token,
          'user': _userJson(body['username'] as String),
        });
      case 'register/':
        return jsonResponse({
          'token': token,
          'user': _userJson(body['username'] as String),
        }, 201);
      case 'logout/':
        return authorized ? http.Response('', 204) : denied;
      case 'me/':
        return authorized ? jsonResponse(_userJson('steven')) : denied;
      case 'password/change/':
        if (!authorized) return denied;
        if (body['old_password'] != password) {
          return jsonResponse({
            'old_password': ['Kata sandi lama salah.'],
          }, 400);
        }
        password = body['new_password'] as String;
        token = 'token-2';
        return jsonResponse({'token': token, 'user': _userJson('steven')});
      case 'password/reset/':
        return jsonResponse({'detail': 'Terkirim.'});
    }
    return jsonResponse({'detail': 'Tidak ditemukan.'}, 404);
  }
}

AuthSession savedSession([String token = 'token-1']) =>
    AuthSession(token: token, user: steven);

/// Pumps the whole app with motion reduced, so `pumpAndSettle` can finish.
Future<AuthController> pumpApp(
  WidgetTester tester, {
  FakeBackend? backend,
  AuthSession? session,
  bool guest = false,
  Size size = const Size(420, 2000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  final auth = AuthController(
    api: (backend ?? FakeBackend()).api,
    store: MemorySessionStore(session),
  );
  await auth.restore();
  if (guest) auth.continueAsGuest();
  await tester.pumpWidget(SelarasApp(auth: auth));
  await tester.pumpAndSettle();
  return auth;
}
