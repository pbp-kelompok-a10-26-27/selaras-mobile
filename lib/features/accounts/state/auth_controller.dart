import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_api.dart';
import '../data/session_store.dart';
import '../models/app_user.dart';

enum AuthStatus {
  /// Reading the stored session at startup.
  restoring,
  signedOut,

  /// Browsing without an account.
  guest,
  signedIn,
}

/// Single source of truth for who is using the app.
class AuthController extends ChangeNotifier {
  final AuthApi api;
  final SessionStore store;

  AuthStatus _status = AuthStatus.restoring;
  AuthSession? _session;
  String? _notice;

  AuthController({AuthApi? api, SessionStore? store})
    : api = api ?? AuthApi(),
      store = store ?? SecureSessionStore();

  AuthStatus get status => _status;
  bool get isSignedIn => _status == AuthStatus.signedIn;
  AppUser? get user => _session?.user;
  String? get token => _session?.token;

  /// Why the user was sent back to the sign-in page, if there is a reason.
  String? get notice => _notice;

  /// Loads the stored session. A stored token is trusted at once, so the app
  /// opens quickly and works offline, then checked against the server.
  Future<void> restore() async {
    AuthSession? stored;
    try {
      stored = await store.read();
    } catch (error) {
      // Unreadable (e.g. keystore reset or corrupt data): start over
      debugPrint('Could not read the session: ${error.runtimeType}');
      await _clearStore();
    }
    if (_status != AuthStatus.restoring) return;

    _session = stored;
    _status = stored == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    notifyListeners();
    if (stored != null) unawaited(refreshUser());
  }

  /// Re-reads the profile. Signs out if the server rejects the token; other
  /// failures keep the cached profile. Returns whether it was refreshed.
  Future<bool> refreshUser() async {
    final token = this.token;
    if (token == null) return false;
    try {
      final user = await api.me(token);
      // Signed out or re-authenticated while waiting
      if (this.token != token) return false;
      await _signIn(AuthSession(token: token, user: user));
      return true;
    } on AuthException catch (error) {
      if (error.isUnauthorized && this.token == token) await expire();
      return false;
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    await _signIn(await api.login(username: username, password: password));
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
  }) async {
    await _signIn(
      await api.register(
        username: username,
        email: email,
        password: password,
        passwordConfirm: passwordConfirm,
      ),
    );
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    await _signIn(
      await authorized(
        (token) => api.changePassword(
          token,
          oldPassword: oldPassword,
          newPassword: newPassword,
          newPasswordConfirm: newPasswordConfirm,
        ),
      ),
    );
  }

  /// Runs a request that needs the token. A rejected token signs the user out
  /// before the error is passed on.
  Future<T> authorized<T>(Future<T> Function(String token) request) async {
    final token = this.token;
    if (token == null) {
      throw const AuthException('Masuk dulu, ya.', statusCode: 401);
    }
    try {
      return await request(token);
    } on AuthException catch (error) {
      if (error.isUnauthorized && this.token == token) await expire();
      rethrow;
    }
  }

  /// Stores a newer copy of the signed-in user's profile.
  Future<void> updateUser(AppUser user) async {
    final token = this.token;
    // Ignored if the user signed out while the request was running
    if (token == null || this.user?.id != user.id) return;
    await _signIn(AuthSession(token: token, user: user));
  }

  /// Signs out on this device even when the server cannot be reached.
  /// Returns false if the token could not be revoked on the server.
  Future<bool> logout() async {
    final token = this.token;
    var revoked = true;
    if (token != null) {
      try {
        await api.logout(token);
      } on AuthException catch (error) {
        revoked = error.isUnauthorized; // already invalid counts as revoked
      }
    }
    await _signOut();
    return revoked;
  }

  /// The server no longer accepts the token.
  Future<void> expire() =>
      _signOut(notice: 'Sesi kamu udah habis. Masuk lagi, yuk.');

  void continueAsGuest() {
    _status = AuthStatus.guest;
    _notice = null;
    notifyListeners();
  }

  Future<void> _signIn(AuthSession session) async {
    _session = session;
    _status = AuthStatus.signedIn;
    _notice = null;
    try {
      await store.write(session);
    } catch (error) {
      // Still signed in for this run; only persistence is lost
      debugPrint('Could not save the session: ${error.runtimeType}');
    }
    notifyListeners();
  }

  Future<void> _signOut({String? notice}) async {
    _session = null;
    _status = AuthStatus.signedOut;
    _notice = notice;
    await _clearStore();
    notifyListeners();
  }

  Future<void> _clearStore() async {
    try {
      await store.clear();
    } catch (error) {
      debugPrint('Could not clear the session: ${error.runtimeType}');
    }
  }
}
