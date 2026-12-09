import 'dart:async';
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

/// The choices the personalisation steps offer.
Map<String, dynamic> fakePersonalizationOptions() => {
  'genders': [
    {'value': 'female', 'label': 'Perempuan'},
    {'value': 'male', 'label': 'Laki-laki'},
    {'value': 'private', 'label': 'Pilih tidak menyebutkan'},
  ],
  'age_groups': [
    {'value': 'under_18', 'label': 'Di bawah 18'},
    {'value': '18_24', 'label': '18–24'},
    {'value': '25_34', 'label': '25–34'},
    {'value': '35_plus', 'label': '35 ke atas'},
  ],
  'professions': [
    {'value': 'school', 'label': 'Pelajar'},
    {'value': 'college', 'label': 'Mahasiswa'},
    {'value': 'employee', 'label': 'Karyawan'},
    {'value': 'entrepreneur', 'label': 'Wirausaha'},
    {'value': 'homemaker', 'label': 'Ibu/Bapak rumah tangga'},
    {'value': 'other', 'label': 'Lainnya'},
  ],
  'interests': [
    {'slug': 'daur-ulang', 'name': 'Daur Ulang'},
    {'slug': 'hemat-energi', 'name': 'Hemat Energi'},
    {'slug': 'berkebun', 'name': 'Berkebun'},
    {'slug': 'makanan-berkelanjutan', 'name': 'Makanan Berkelanjutan'},
    {'slug': 'penghijauan', 'name': 'Penghijauan'},
  ],
};

Map<String, dynamic> _userJson(
  String username, [
  Map<String, dynamic> extra = const {},
]) => {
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
  'gender': '',
  'age_group': '',
  'profession': '',
  'interests': <String>[],
  'personalized': false,
  ...extra,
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
  FutureOr<http.Response?> Function(http.Request request)? override;
  bool offline = false;
  String password = 'rahasia-hijau-1';
  String token = 'token-1';

  /// What the account has saved besides its username: name, personalisation.
  final Map<String, dynamic> profile = {};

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
    final scripted = await override?.call(request);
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
          'user': _userJson(body['username'] as String, profile),
        }, 201);
      case 'logout/':
        return authorized ? http.Response('', 204) : denied;
      case 'me/':
        if (!authorized) return denied;
        if (request.method == 'PATCH') {
          for (final key in ['first_name', 'last_name', 'bio']) {
            if (body.containsKey(key)) profile[key] = body[key];
          }
          final first = body['first_name'] as String? ?? '';
          if (first.isNotEmpty) profile['display_name'] = first;
        }
        return jsonResponse(_userJson('steven', profile));
      case 'personalization/options/':
        return jsonResponse(fakePersonalizationOptions());
      case 'me/personalization/':
        if (!authorized) return denied;
        profile.addAll({...body, 'personalized': true});
        return jsonResponse(_userJson('steven', profile));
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
