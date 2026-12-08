import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../models/article.dart';

class ArticleApiException implements Exception {
  final String message;
  final int? statusCode;

  const ArticleApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ArticleApi {
  final http.Client Function() clientFactory;

  const ArticleApi({this.clientFactory = http.Client.new});

  Uri get _catalog => Uri.parse(ApiEndpoints.articles);

  Future<List<Article>> fetchArticles({
    String? token,
    String search = '',
    String? category,
    String? tag,
  }) {
    final query = {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      'category': ?category,
      'tag': ?tag,
    };
    final endpoint = _catalog;
    return _fetchList(
      query.isEmpty ? endpoint : endpoint.replace(queryParameters: query),
      token,
      (json) => Article.fromJson(json, baseUri: endpoint),
    );
  }

  Future<List<ArticleCategory>> fetchCategories({String? token}) => _fetchList(
    _catalog.resolve('categories/'),
    token,
    ArticleCategory.fromJson,
  );

  Future<List<Tag>> fetchTags({String? token}) =>
      _fetchList(_catalog.resolve('tags/'), token, Tag.fromJson);

  Future<ArticleDetail> fetchDetail(String slug, {String? token}) => _fetch(
    _catalog.resolve('detail/${Uri.encodeComponent(slug)}/'),
    token,
    (data) =>
        ArticleDetail.fromJson(data as Map<String, dynamic>, baseUri: _catalog),
  );

  Future<ReaderStats> fetchStats({required String token}) => _fetch(
    _catalog.resolve('stats/'),
    token,
    (data) => ReaderStats.fromJson(data as Map<String, dynamic>),
  );

  Future<ReadingCompletion> markFinished(
    String slug, {
    required String token,
  }) => _fetch(
    _catalog.resolve('${Uri.encodeComponent(slug)}/finished/'),
    token,
    (data) => ReadingCompletion.fromJson(data as Map<String, dynamic>),
    method: 'POST',
  );

  Future<List<T>> _fetchList<T>(
    Uri url,
    String? token,
    T Function(Map<String, dynamic>) parse,
  ) => _fetch(
    url,
    token,
    (data) => (data as List<dynamic>)
        .map((row) => parse(row as Map<String, dynamic>))
        .toList(),
  );

  Future<T> _fetch<T>(
    Uri url,
    String? token,
    T Function(Object?) parse, {
    String method = 'GET',
  }) async {
    final request = http.Request(method, url)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';

    final client = clientFactory();
    final http.Response response;
    try {
      response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on Exception {
      throw const ArticleApiException(
        'Tidak bisa terhubung ke server. Periksa koneksimu, lalu coba lagi.',
      );
    } finally {
      client.close();
    }

    final code = response.statusCode;
    if (code != 200 && !(method == 'POST' && code == 201)) {
      throw ArticleApiException(_errorMessage(response), statusCode: code);
    }

    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return parse(data);
    } on FormatException {
      throw _invalidResponse;
    } on TypeError {
      throw _invalidResponse;
    }
  }

  static const _invalidResponse = ArticleApiException(
    'Format data artikel dari server tidak dikenali.',
  );

  String _errorMessage(http.Response response) {
    final code = response.statusCode;
    if (code >= 400 && code < 500) {
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map<String, dynamic>) {
          for (final key in ['detail', 'tag', 'category', 'search']) {
            final value = data[key];
            if (value is String && value.isNotEmpty) return value;
            if (value is List && value.whereType<String>().isNotEmpty) {
              return value.whereType<String>().join(' ');
            }
          }
        }
      } on FormatException {
        // Some servers return HTML for HTTP errors.
      }
    }
    return 'Gagal memuat data artikel (HTTP $code).';
  }
}
