import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';

typedef Json = Map<String, dynamic>;

/// The admin side of `/api/v1/dashboard/`. Every call carries the token, and a
/// rejected one ends the session.
class AdminApi {
  static const String _unexpected =
      'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.';

  final AuthController auth;

  const AdminApi(this.auth);

  /// Sends to [path] (relative to the dashboard API) and returns the JSON.
  Future<Object?> call(
    String method,
    String path, {
    Map<String, String>? query,
    Json? body,
  }) {
    var uri = Uri.parse('${ApiEndpoints.dashboard}$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    return auth.authorized((token) {
      final request = http.Request(method, uri);
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.body = jsonEncode(body);
      }
      return auth.api.sendJson(request, token: token);
    });
  }

  /// Reads an answer with [reader], turning a wrong shape into a message.
  static T parse<T>(Object? data, T Function(Json json) reader) {
    try {
      return reader(data as Json);
    } on TypeError {
      throw const AuthException(_unexpected);
    } on FormatException {
      throw const AuthException(_unexpected);
    }
  }

  Future<T> get<T>(
    String path,
    T Function(Json json) reader, {
    Map<String, String>? query,
  }) async => parse(await call('GET', path, query: query), reader);
}
