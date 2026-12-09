import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../../accounts/data/auth_api.dart';
import '../models/search_results.dart';

/// Title search over articles and challenges. Public: no token is sent.
class SearchApi {
  final AuthApi _api;

  const SearchApi(this._api);

  Future<SearchResults> search(String query) async {
    final uri = Uri.parse(ApiEndpoints.search)
        .replace(queryParameters: {'q': query});
    final body = await _api.send(http.Request('GET', uri));
    try {
      return SearchResults.fromJson(body);
    } on TypeError {
      throw const AuthException(
        'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.',
      );
    }
  }
}
