import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../models/challenge.dart';
import '../models/challenge_todo.dart';
import '../models/challenge_history.dart';
import '../models/community_goal.dart';
import '../models/weather_advice.dart';

/// Error thrown when a Challenges API request fails.
class ChallengesException implements Exception {
  final String message;
  final Map<String, String> fieldErrors;

  /// `null` when the server could not be reached.
  final int? statusCode;

  const ChallengesException(
    this.message, {
    this.fieldErrors = const {},
    this.statusCode,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() =>
      'ChallengesException($statusCode): $message $fieldErrors';
}

/// Outcome of joining a challenge.
class ChallengeJoinResult {
  final ChallengeDetail? detail;
  final String message;

  const ChallengeJoinResult({this.detail, this.message = ''});
}

/// Cross-platform HTTP client for `/api/v1/challenges/` endpoints.
class ChallengesApi {
  static const Duration timeout = Duration(seconds: 15);

  static const String _unreachable =
      'Tidak bisa terhubung ke server. Periksa koneksimu, lalu coba lagi.';
  static const String _unexpected =
      'Server memberi jawaban yang tidak dikenali. Coba lagi sebentar lagi.';

  /// Default client factory used when none is passed to [ChallengesApi].
  /// Tests may override this to stay offline.
  static http.Client Function() defaultClientFactory = http.Client.new;

  /// Injectable client factory so tests can supply a `MockClient`.
  final http.Client Function()? clientFactory;

  ChallengesApi({this.clientFactory});

  http.Client _newClient() => (clientFactory ?? defaultClientFactory)();

  /// Fetches published challenges with optional [search] and [status] filters.
  Future<List<Challenge>> listChallenges({
    String? search,
    String? status,
    String? token,
  }) async {
    final query = <String, String>{};
    final trimmedSearch = search?.trim() ?? '';
    if (trimmedSearch.isNotEmpty) query['search'] = trimmedSearch;
    if (status != null && status.isNotEmpty && status != 'all') {
      query['status'] = status;
    }

    final uri = Uri.parse(ApiEndpoints.challenges)
        .replace(queryParameters: query.isEmpty ? null : query);

    final data = await _send('GET', uri, token: token);
    final items = _extractList(data, fallbackKeys: const ['challenges']);
    return _parseList(items, Challenge.fromJson);
  }

  /// Fetches full detail for a single challenge identified by [slug].
  Future<ChallengeDetail> getChallengeDetail(
    String slug, {
    String? token,
  }) async {
    final uri = Uri.parse(ApiEndpoints.challengeDetail(slug));
    final data = await _send('GET', uri, token: token);
    return _parseObject(data, ChallengeDetail.fromJson);
  }

  /// Enrolls the authenticated user into an active challenge.
  Future<ChallengeJoinResult> joinChallenge(
    String slug, {
    required String token,
  }) async {
    final uri = Uri.parse(ApiEndpoints.challengeJoin(slug));
    final data = await _send('POST', uri, token: token);
    if (data is! Map<String, dynamic>) {
      return const ChallengeJoinResult();
    }

    ChallengeDetail? detail;
    if (data.containsKey('challenge') || data.containsKey('slug')) {
      try {
        detail = ChallengeDetail.fromJson(data);
      } on FormatException {
        detail = null;
      }
    }
    final message = (data['message'] ?? data['detail'] ?? '').toString();
    return ChallengeJoinResult(detail: detail, message: message);
  }

  /// Cancels the authenticated user's participation in a challenge.
  Future<void> leaveChallenge(String slug, {required String token}) async {
    final uri = Uri.parse(ApiEndpoints.challengeLeave(slug));
    await _send('POST', uri, token: token);
  }

  /// Records or updates today's check-in reflection for a check-in challenge.
  Future<CheckInSubmissionResult> submitCheckIn(
    String slug, {
    required String notes,
    required String token,
  }) async {
    final uri = Uri.parse(ApiEndpoints.challengeProgress(slug));
    final data = await _send(
      'POST',
      uri,
      token: token,
      body: {'notes': notes.trim()},
    );
    return _parseObject(data, CheckInSubmissionResult.fromJson);
  }

  /// The checklist of a challenge, with the user's ticks when signed in.
  Future<TodoList> getTodos(String slug, {String? token}) async {
    final data = await _send(
      'GET',
      Uri.parse(ApiEndpoints.challengeTodos(slug)),
      token: token,
    );
    return _parseObject(data, TodoList.fromJson);
  }

  /// Ticks ([done] true) or unticks one step of a challenge's checklist.
  Future<TodoTickResult> setTodo(
    String slug,
    int todoId, {
    required bool done,
    required String token,
  }) async {
    final data = await _send(
      done ? 'POST' : 'DELETE',
      Uri.parse(ApiEndpoints.challengeTodo(slug, todoId)),
      token: token,
    );
    return _parseObject(data, TodoTickResult.fromJson);
  }

  /// Joined challenges that have a checklist, with how far along each is.
  Future<List<MyTodoChallenge>> getMyTodos({required String token}) async {
    final data = await _send(
      'GET',
      Uri.parse(ApiEndpoints.myTodos),
      token: token,
    );
    return _parseList(_extractList(data), MyTodoChallenge.fromJson);
  }

  /// Fetches the authenticated user's challenge history, stats, and badges.
  Future<ChallengeHistory> getHistory({
    String tab = 'all',
    required String token,
  }) async {
    final query = tab.isNotEmpty && tab != 'all' ? {'tab': tab} : null;
    final uri = Uri.parse(ApiEndpoints.challengeHistory)
        .replace(queryParameters: query);
    final data = await _send('GET', uri, token: token);
    return _parseObject(data, ChallengeHistory.fromJson);
  }

  /// Sets or clears the user's featured badge shown next to their name.
  Future<void> setFeaturedBadge(
    int? userBadgeId, {
    required String token,
  }) async {
    final uri = Uri.parse(ApiEndpoints.challengeFeaturedBadge);
    await _send(
      'POST',
      uri,
      token: token,
      body: {'user_badge_id': userBadgeId},
    );
  }

  /// Fetches active community-wide goals and optional personal contribution.
  Future<List<CommunityGoal>> getCommunityGoals({String? token}) async {
    final uri = Uri.parse(ApiEndpoints.challengeCommunityGoals);
    final data = await _send('GET', uri, token: token);
    final items = _extractList(data, fallbackKeys: const ['community_goals']);
    return _parseList(items, CommunityGoal.fromJson);
  }

  /// Fetches weather-based outdoor/indoor challenge advice via the backend proxy.
  Future<WeatherAdvice> getWeather({double? lat, double? lon}) async {
    final query = <String, String>{};
    if (lat != null && lon != null) {
      query['lat'] = lat.toString();
      query['lon'] = lon.toString();
    }
    final uri = Uri.parse(ApiEndpoints.challengeWeather)
        .replace(queryParameters: query.isEmpty ? null : query);
    final data = await _send('GET', uri);
    return _parseObject(data, WeatherAdvice.fromJson);
  }

  Future<Object?> _send(
    String method,
    Uri uri, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..followRedirects = false;

    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Token $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    final client = _newClient();
    final http.Response response;
    try {
      response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on Exception {
      throw const ChallengesException(_unreachable);
    } finally {
      client.close();
    }

    final code = response.statusCode;
    if (code == 204 ||
        (code >= 200 && code < 300 && response.bodyBytes.isEmpty)) {
      return const <String, dynamic>{};
    }

    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      data = null;
    }

    if (code >= 200 && code < 300) {
      if (data == null) {
        throw ChallengesException(_unexpected, statusCode: code);
      }
      return data;
    }

    throw _buildError(code, data);
  }

  ChallengesException _buildError(int code, Object? data) {
    if (data is Map<String, dynamic>) {
      // Support nested `{"error": {"message": ...}}` envelopes as well as DRF.
      final nested = data['error'];
      if (nested is Map<String, dynamic>) {
        final msg = (nested['message'] ?? '').toString();
        if (msg.isNotEmpty) {
          return ChallengesException(msg, statusCode: code);
        }
      }

      String join(Object? value) =>
          value is List ? value.join(' ') : value?.toString() ?? '';

      final general = <String>[];
      final fields = <String, String>{};
      data.forEach((key, value) {
        if (key == 'detail' || key == 'non_field_errors' || key == 'message') {
          final text = join(value);
          if (text.isNotEmpty) general.add(text);
        } else {
          final text = join(value);
          if (text.isNotEmpty) fields[key] = text;
        }
      });

      final message = general.join(' ');
      if (message.isNotEmpty || fields.isNotEmpty) {
        return ChallengesException(
          message,
          fieldErrors: fields,
          statusCode: code,
        );
      }
    }

    final fallback = switch (code) {
      401 => 'Sesi kamu sudah berakhir. Silakan masuk lagi.',
      403 => 'Kamu tidak memiliki akses untuk tindakan ini.',
      404 => 'Data challenge tidak ditemukan.',
      >= 500 => 'Terjadi gangguan pada server. Coba lagi sebentar lagi.',
      _ => 'Permintaan gagal (HTTP $code).',
    };
    return ChallengesException(fallback, statusCode: code);
  }

  List<dynamic> _extractList(
    Object? data, {
    List<String> fallbackKeys = const [],
  }) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      if (data['results'] is List) return data['results'] as List;
      for (final key in fallbackKeys) {
        if (data[key] is List) return data[key] as List;
      }
    }
    throw const ChallengesException(_unexpected);
  }

  List<T> _parseList<T>(
    List<dynamic> rawItems,
    T Function(Map<String, dynamic>) parser,
  ) {
    try {
      return rawItems
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Expected JSON object item');
            }
            return parser(item);
          })
          .toList(growable: false);
    } on FormatException {
      throw const ChallengesException(_unexpected);
    }
  }

  T _parseObject<T>(Object? data, T Function(Map<String, dynamic>) parser) {
    if (data is Map<String, dynamic>) {
      try {
        return parser(data);
      } on FormatException {
        // reported below
      }
    }
    throw const ChallengesException(_unexpected);
  }
}
