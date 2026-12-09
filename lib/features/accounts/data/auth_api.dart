import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../models/app_user.dart';

/// A signed-in session: the DRF token and who it belongs to.
class AuthSession {
  final String token;
  final AppUser user;

  const AuthSession({required this.token, required this.user});
}

/// A failed auth request, in a shape the forms can show directly.
class AuthException implements Exception {
  /// Message for the form as a whole; empty when only fields are at fault.
  final String message;

  /// Messages keyed by the API field name (e.g. `password_confirm`).
  final Map<String, String> fieldErrors;

  /// `null` when the server could not be reached.
  final int? statusCode;

  const AuthException(
    this.message, {
    this.fieldErrors = const {},
    this.statusCode,
  });

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'AuthException($statusCode): $message $fieldErrors';
}

/// Client for the account endpoints of the SELARAS DRF API.
class AuthApi {
  static const Duration timeout = Duration(seconds: 15);

  static const String _unreachable =
      'Nggak bisa nyambung ke server. Cek koneksimu, terus coba lagi, ya.';
  static const String _unexpected =
      'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.';

  final http.Client Function() clientFactory;

  AuthApi({this.clientFactory = http.Client.new});

  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final body = await _send(
      'POST',
      ApiEndpoints.login,
      body: {'username': username, 'password': password},
    );
    return _session(body);
  }

  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
  }) async {
    final body = await _send(
      'POST',
      ApiEndpoints.register,
      body: {
        'username': username,
        'email': email,
        'password': password,
        'password_confirm': passwordConfirm,
      },
    );
    return _session(body);
  }

  /// Revokes the token on the server.
  Future<void> logout(String token) =>
      _send('POST', ApiEndpoints.logout, token: token);

  Future<AppUser> me(String token) async {
    final body = await _send('GET', ApiEndpoints.accountProfile, token: token);
    return parseUser(body);
  }

  /// The server revokes the old token, so the returned session replaces it.
  Future<AuthSession> changePassword(
    String token, {
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    final body = await _send(
      'POST',
      ApiEndpoints.passwordChange,
      token: token,
      body: {
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password_confirm': newPasswordConfirm,
      },
    );
    return _session(body);
  }

  /// Asks for a reset link. The server answers the same way whether or not the
  /// email is registered.
  Future<void> requestPasswordReset(String email) =>
      _send('POST', ApiEndpoints.passwordReset, body: {'email': email});

  Future<Map<String, dynamic>> _send(
    String method,
    String url, {
    String? token,
    Map<String, String>? body,
  }) {
    final request = http.Request(method, Uri.parse(url));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return send(request, token: token);
  }

  /// Sends a prepared request and returns the JSON object it answers with
  /// (empty for `204 No Content`). Every failure is an [AuthException].
  Future<Map<String, dynamic>> send(
    http.BaseRequest request, {
    String? token,
    Duration limit = timeout,
  }) async {
    final data = await sendJson(request, token: token, limit: limit);
    if (data == null) return const {};
    if (data is Map<String, dynamic>) return data;
    throw const AuthException(_unexpected);
  }

  /// Like [send] for endpoints that answer with any JSON, such as a list.
  /// `null` means `204 No Content`.
  Future<Object?> sendJson(
    http.BaseRequest request, {
    String? token,
    Duration limit = timeout,
  }) async {
    request.headers['Accept'] = 'application/json';
    final response = await _perform(request, token, limit);
    final code = response.statusCode;
    if (code == 204) return null;

    final data = _decode(response);
    if (code >= 200 && code < 300 && data != null) return data;
    if (data is Map<String, dynamic>) throw _error(code, data);
    throw AuthException(_unexpected, statusCode: code);
  }

  /// Fetches a file, such as a private image.
  Future<Uint8List> sendForBytes(
    http.BaseRequest request, {
    String? token,
  }) async {
    final response = await _perform(request, token, timeout);
    final code = response.statusCode;
    if (code == 200) return response.bodyBytes;

    final data = _decode(response);
    if (data is Map<String, dynamic>) throw _error(code, data);
    throw AuthException(_unexpected, statusCode: code);
  }

  Future<http.Response> _perform(
    http.BaseRequest request,
    String? token,
    Duration limit,
  ) async {
    // A redirect would silently turn a POST into something else
    request.followRedirects = false;
    if (token != null) request.headers['Authorization'] = 'Token $token';

    final client = clientFactory();
    try {
      return await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(limit);
    } on Exception {
      throw const AuthException(_unreachable);
    } finally {
      client.close();
    }
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  /// Reads DRF's error shapes: `{"detail": ...}`, `{"non_field_errors": [...]}`
  /// and `{"field": ["..."]}`.
  AuthException _error(int code, Map<String, dynamic> data) {
    String join(Object? value) =>
        value is List ? value.join(' ') : value?.toString() ?? '';

    final general = <String>[];
    final fields = <String, String>{};
    data.forEach((key, value) {
      if (key == 'detail' || key == 'non_field_errors') {
        general.add(join(value));
      } else {
        fields[key] = join(value);
      }
    });
    var message = general.join(' ');
    if (message.isEmpty && fields.isEmpty) {
      message = 'Waduh, gagal diproses (HTTP $code).';
    }
    return AuthException(message, fieldErrors: fields, statusCode: code);
  }

  AuthSession _session(Map<String, dynamic> body) {
    final token = body['token'];
    if (token is! String || token.isEmpty) {
      throw const AuthException(_unexpected);
    }
    return AuthSession(token: token, user: parseUser(body['user']));
  }

  /// Reads a user payload, e.g. the answer to a profile update.
  AppUser parseUser(Object? json) {
    if (json is Map<String, dynamic>) {
      try {
        return AppUser.fromJson(json);
      } on FormatException {
        // reported below
      }
    }
    throw const AuthException(_unexpected);
  }
}
