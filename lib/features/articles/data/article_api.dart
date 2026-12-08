import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../models/article.dart';
import '../models/article_draft.dart';

class ArticleApiException implements Exception {
  final String message;
  final int? statusCode;

  final Map<String, String> fieldErrors;

  const ArticleApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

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

  Future<List<ArticleCategory>> fetchCategories({
    String? token,
    bool forForm = false,
  }) => _fetchList(
    _catalog.resolve(forForm ? 'categories/?scope=form' : 'categories/'),
    token,
    ArticleCategory.fromJson,
  );

  Future<List<Tag>> fetchTags({String? token}) =>
      _fetchList(_catalog.resolve('tags/'), token, Tag.fromJson);

  Future<ArticleDetail> fetchDetail(String slug, {String? token}) => _fetch(
    _detailEndpoint(slug),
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

  Uri _detailEndpoint(String slug) =>
      _catalog.resolve('detail/${Uri.encodeComponent(slug)}/');

  Future<OwnedArticles> fetchMine({
    required String token,
    ArticleStatus? status,
  }) {
    final endpoint = _catalog.resolve('mine/');
    return _fetch(
      status == null
          ? endpoint
          : endpoint.replace(queryParameters: {'status': status.apiValue}),
      token,
      (data) => OwnedArticles.fromJson(
        data as Map<String, dynamic>,
        baseUri: _catalog,
      ),
    );
  }

  Future<OwnedArticle> saveArticle(
    ArticleDraft draft, {
    required String token,
    String? slug,
  }) => _fetch(
    slug == null ? _catalog : _detailEndpoint(slug),
    token,
    (data) =>
        OwnedArticle.fromJson(data as Map<String, dynamic>, baseUri: _catalog),
    method: slug == null ? 'POST' : 'PUT',
    draft: draft,
  );

  Future<void> deleteArticle(String slug, {required String token}) =>
      _fetch<void>(_detailEndpoint(slug), token, (_) {}, method: 'DELETE');

  Future<List<Article>> fetchReviewQueue({required String token}) => _fetchList(
    _catalog.replace(queryParameters: {'status': 'PENDING'}),
    token,
    (json) => Article.fromJson(json, baseUri: _catalog),
  );

  Future<void> reviewArticle(
    String slug, {
    required String token,
    required ArticleReviewDecision decision,
    required String note,
  }) => _fetch<void>(
    _catalog.resolve('${Uri.encodeComponent(slug)}/review/'),
    token,
    (_) {},
    method: 'POST',
    body: {'decision': decision.name, 'review_note': note},
  );

  Future<List<ManagedArticleCategory>> fetchManagedCategories({
    required String token,
  }) => _fetchList(
    _catalog.resolve('categories/?scope=management'),
    token,
    ManagedArticleCategory.fromJson,
  );

  Future<ArticleCategory> saveCategory(
    String name, {
    required String token,
    int? id,
  }) => _fetch(
    _catalog.resolve(id == null ? 'categories/' : 'categories/$id/'),
    token,
    (data) => ArticleCategory.fromJson(data as Map<String, dynamic>),
    method: id == null ? 'POST' : 'PATCH',
    body: {'name': name},
  );

  Future<void> deleteCategory(int id, {required String token}) => _fetch<void>(
    _catalog.resolve('categories/$id/'),
    token,
    (_) {},
    method: 'DELETE',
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
    ArticleDraft? draft,
    Map<String, Object>? body,
  }) async {
    final request = _buildRequest(method, url, draft, body)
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
    if (method == 'DELETE' && code == 204) return parse(null);
    if (code != 200 && !(method == 'POST' && code == 201)) {
      throw _responseError(response);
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

  http.BaseRequest _buildRequest(
    String method,
    Uri url,
    ArticleDraft? draft,
    Map<String, Object>? body,
  ) {
    final image = draft?.image;
    if (draft != null && image != null) {
      final fields = draft.toJson()..remove('tags');
      final request = http.MultipartRequest(method, url);
      request.fields.addAll(
        fields.map((key, value) => MapEntry(key, value.toString())),
      );
      // DRF accepts indexed HTML list fields. Its default is [] on POST and PUT.
      for (final (index, id) in draft.tagIds.indexed) {
        request.fields['tags[$index]'] = id.toString();
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          image.bytes,
          filename: image.name,
        ),
      );
      return request;
    }

    final request = http.Request(method, url);
    final payload = draft?.toJson() ?? body;
    if (payload != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(payload);
    }
    return request;
  }

  ArticleApiException _responseError(http.Response response) {
    final code = response.statusCode;
    final fields = <String, String>{};
    if (code >= 400 && code < 500) {
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map<String, dynamic>) {
          data.forEach((key, value) {
            final message = _validationMessage(value);
            if (message.isNotEmpty) fields[key] = message;
          });
        }
      } on FormatException {
        // Some servers return HTML for HTTP errors.
      }
    }
    final message =
        fields.remove('detail') ??
        fields.remove('non_field_errors') ??
        fields['tag'] ??
        fields['category'] ??
        fields['search'] ??
        (code == 400 && fields.isNotEmpty
            ? 'Periksa kembali data artikel.'
            : 'Permintaan artikel gagal (HTTP $code).');
    return ArticleApiException(
      message,
      statusCode: code,
      fieldErrors: Map.unmodifiable(fields),
    );
  }

  String _validationMessage(Object? value) => switch (value) {
    final String message => message,
    final List<dynamic> list =>
      list
          .map(_validationMessage)
          .where((message) => message.isNotEmpty)
          .join(' '),
    final Map<dynamic, dynamic> map => _validationMessage(map.values.toList()),
    _ => '',
  };
}
