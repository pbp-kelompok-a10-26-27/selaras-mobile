import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../models/app_user.dart';
import '../models/badge_collection.dart';
import '../models/profile_summary.dart';
import 'auth_api.dart';

/// Client for the signed-in user's profile endpoints.
class ProfileApi {
  final AuthApi _api;

  const ProfileApi(this._api);

  Future<ProfileSummary> summary(String token) async => _parse(
    await _api.send(_request('GET', ApiEndpoints.profileSummary), token: token),
    ProfileSummary.fromJson,
  );

  Future<BadgeCollection> badges(String token) async => _parse(
    await _api.send(_request('GET', ApiEndpoints.badges), token: token),
    BadgeCollection.fromJson,
  );

  /// The username and role cannot be changed.
  Future<AppUser> update(
    String token, {
    required String firstName,
    required String lastName,
    required String email,
    required String bio,
  }) async {
    final body = await _api.send(
      _request('PATCH', ApiEndpoints.accountProfile, {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'bio': bio,
      }),
      token: token,
    );
    return _api.parseUser(body);
  }

  /// [png] is the already cropped, square picture.
  Future<AppUser> uploadAvatar(String token, Uint8List png) async {
    final request =
        http.MultipartRequest('POST', Uri.parse(ApiEndpoints.avatar))
          ..files.add(
            http.MultipartFile.fromBytes('avatar', png, filename: 'avatar.png'),
          );
    return _api.parseUser(await _api.send(request, token: token));
  }

  Future<void> removeAvatar(String token) =>
      _api.send(_request('DELETE', ApiEndpoints.avatar), token: token);

  /// Shows an earned badge beside the name; `null` hides it.
  Future<void> setFeaturedBadge(String token, int? earnedBadgeId) => _api.send(
    _request('POST', ApiEndpoints.featuredBadge, {'user_badge': earnedBadgeId}),
    token: token,
  );

  http.Request _request(
    String method,
    String url, [
    Map<String, Object?>? body,
  ]) {
    final request = http.Request(method, Uri.parse(url));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return request;
  }

  T _parse<T>(
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) read,
  ) {
    try {
      return read(body);
    } on TypeError {
      throw const AuthException(
        'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.',
      );
    }
  }
}
