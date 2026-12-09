import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/models/app_user.dart';
import '../models/personalization.dart';

/// The personalisation steps' endpoints.
class PersonalizationApi {
  final AuthApi _api;

  const PersonalizationApi(this._api);

  /// Public: no token needed.
  Future<PersonalizationOptions> options() async {
    final body = await _api.send(
      http.Request('GET', Uri.parse(ApiEndpoints.personalizationOptions)),
    );
    try {
      return PersonalizationOptions.fromJson(body);
    } on TypeError {
      throw const AuthException(
        'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.',
      );
    }
  }

  /// Saves the answers (none at all is "skip") and returns the updated user.
  Future<AppUser> save(String token, PersonalizationAnswers answers) async {
    final request =
        http.Request('PATCH', Uri.parse(ApiEndpoints.personalization))
          ..headers['Content-Type'] = 'application/json; charset=utf-8'
          ..body = jsonEncode(answers.toJson());
    return _api.parseUser(await _api.send(request, token: token));
  }
}
