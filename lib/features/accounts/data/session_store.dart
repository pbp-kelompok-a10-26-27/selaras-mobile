import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/app_user.dart';
import 'auth_api.dart';

/// Where the session survives app restarts.
abstract class SessionStore {
  Future<AuthSession?> read();
  Future<void> write(AuthSession session);
  Future<void> clear();
}

/// Keeps the token in the platform keystore (Android Keystore, iOS Keychain).
class SecureSessionStore implements SessionStore {
  static const String _key = 'selaras.session';

  final FlutterSecureStorage _storage;

  SecureSessionStore([this._storage = const FlutterSecureStorage()]);

  @override
  Future<AuthSession?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) throw const FormatException('session');
    final token = data['token'];
    final user = data['user'];
    if (token is! String || user is! Map<String, dynamic>) {
      throw const FormatException('session');
    }
    return AuthSession(token: token, user: AppUser.fromJson(user));
  }

  @override
  Future<void> write(AuthSession session) => _storage.write(
    key: _key,
    value: jsonEncode({'token': session.token, 'user': session.user.toJson()}),
  );

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// Non-persistent store, used by tests.
class MemorySessionStore implements SessionStore {
  AuthSession? session;

  MemorySessionStore([this.session]);

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> write(AuthSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}
