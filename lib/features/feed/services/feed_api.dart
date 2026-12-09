import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_endpoints.dart';
import '../models/feed_post.dart';

class FeedApi {
  FeedApi({http.Client? client}) : _client = client ?? defaultClientFactory();

  /// Tests swap this to answer requests without a server.
  static http.Client Function() defaultClientFactory = http.Client.new;

  final http.Client _client;

  void close() => _client.close();

  /// A [token] makes `liked_by_me` and `is_owner` reflect that user.
  Future<FeedPage> fetchPosts({int page = 1, String? token}) async {
    final uri = Uri.parse(ApiEndpoints.feedPosts)
        .replace(queryParameters: {"page": "$page", "per_page": "10"});
    final response = await _withNetworkErrors(
      () => _client.get(
        uri,
        headers: token == null ? null : _tokenHeaders(token),
      ),
    );
    final body = _decode(response);
    final rawPosts = body['data'];
    final meta = body['meta'];
    if (rawPosts is! List ||
        rawPosts.any((post) => post is! Map<String, dynamic>) ||
        meta is! Map<String, dynamic> ||
        meta['page'] is! int ||
        meta['total_pages'] is! int) {
      throw const FeedApiException('Format data Feed tidak valid.');
    }
    try {
      return FeedPage(
        posts: rawPosts
            .map((post) => FeedPost.fromJson(post as Map<String, dynamic>))
            .toList(),
        page: meta['page'] as int,
        totalPages: meta['total_pages'] as int,
      );
    } on FormatException {
      throw const FeedApiException('Format data Feed tidak valid.');
    }
  }

  Future<FeedPost> createPost({
    required String content,
    required String token,
    List<XFile> images = const [],
  }) async {
    final request =
        http.MultipartRequest('POST', Uri.parse(ApiEndpoints.feedPosts))
          ..headers['Authorization'] = 'Token $token'
          ..fields['content'] = content;
    // One "images" part per photo, as the server reads them
    for (final image in images) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'images',
          await image.readAsBytes(),
          filename: image.name.isEmpty ? 'foto.jpg' : image.name,
        ),
      );
    }
    final streamedResponse = await _withNetworkErrors(
      () => _client.send(request),
    );
    final response = await http.Response.fromStream(streamedResponse);
    try {
      return FeedPost.fromJson(_decode(response));
    } on FormatException {
      throw const FeedApiException('Format postingan Feed tidak valid.');
    }
  }

  Future<({bool liked, int likeCount})> toggleLike({
    required String postId,
    required bool currentlyLiked,
    required String token,
  }) async {
    final uri = Uri.parse(ApiEndpoints.feedPostLike(postId));
    final response = currentlyLiked
        ? await _withNetworkErrors(
            () => _client.delete(uri, headers: _tokenHeaders(token)),
          )
        : await _withNetworkErrors(
            () => _client.post(uri, headers: _tokenHeaders(token)),
          );
    final body = _decode(response);
    final data = body['data'];
    if (data is! Map<String, dynamic>) {
      throw const FeedApiException('Respons like tidak valid.');
    }
    return (
      liked: data['liked'] as bool? ?? false,
      likeCount: data['like_count'] as int? ?? 0,
    );
  }

  Future<List<FeedComment>> fetchComments(String postId) async {
    final response = await _withNetworkErrors(
      () => _client.get(Uri.parse(ApiEndpoints.feedPostComments(postId))),
    );
    final body = _decode(response);
    final comments = body['data'];
    if (comments is! List ||
        comments.any((comment) => comment is! Map<String, dynamic>)) {
      throw const FeedApiException('Format komentar tidak valid.');
    }
    try {
      return comments
          .map(
            (comment) => FeedComment.fromJson(comment as Map<String, dynamic>),
          )
          .toList();
    } on FormatException {
      throw const FeedApiException('Format komentar tidak valid.');
    }
  }

  Future<FeedComment> addComment({
    required String postId,
    required String content,
    required String token,
  }) async {
    final response = await _withNetworkErrors(
      () => _client.post(
        Uri.parse(ApiEndpoints.feedPostComments(postId)),
        headers: _tokenHeaders(token),
        body: jsonEncode({"content": content}),
      ),
    );
    final data = _decode(response)['data'];
    if (data is! Map<String, dynamic>) {
      throw const FeedApiException('Respons komentar tidak valid.');
    }
    try {
      return FeedComment.fromJson(data);
    } on FormatException {
      throw const FeedApiException('Format komentar tidak valid.');
    }
  }

  Future<void> deletePost({
    required String postId,
    required String token,
  }) async {
    final response = await _withNetworkErrors(
      () => _client.delete(
        Uri.parse(ApiEndpoints.feedPost(postId)),
        headers: _tokenHeaders(token),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decode(response);
    }
  }

  Map<String, String> get _jsonHeaders => const {
    "Accept": "application/json",
    "Content-Type": "application/json",
  };

  Map<String, String> _tokenHeaders(String token) => {
    ..._jsonHeaders,
    "Authorization": "Token $token",
  };

  Future<T> _withNetworkErrors<T>(Future<T> Function() request) async {
    try {
      return await request().timeout(const Duration(seconds: 20));
    } on http.ClientException {
      throw const FeedApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    } on TimeoutException {
      throw const FeedApiException('Permintaan Feed melewati batas waktu.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw FeedApiException(
        "Server mengembalikan respons yang tidak dapat dibaca "
        "(${response.statusCode}).",
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FeedApiException(
        _errorMessage(decoded),
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FeedApiException('Respons API Feed tidak valid.');
    }
    return decoded;
  }

  String _errorMessage(dynamic body) {
    if (body is Map<String, dynamic>) {
      final detail = body['detail'];
      if (detail is String) return detail;
      final error = body['error'];
      if (error is Map<String, dynamic> && error['message'] is String) {
        return error['message'] as String;
      }
      for (final value in body.values) {
        if (value is String) return value;
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    return 'Permintaan Feed gagal.';
  }
}
