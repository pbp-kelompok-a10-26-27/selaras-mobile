import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../../accounts/data/auth_api.dart';
import '../models/app_notification.dart';

/// Client for the notification endpoints. Failures are [AuthException]s, like
/// the rest of the app's requests.
class NotificationApi {
  final AuthApi _api;

  const NotificationApi(this._api);

  Future<NotificationPage> list(
    String token,
    NotificationFilter filter, {
    int page = 1,
  }) {
    final url = Uri.parse(ApiEndpoints.notifications).replace(
      queryParameters: {
        if (filter == NotificationFilter.unread) 'show': 'unread',
        'page': '$page',
      },
    );
    return _send('GET', url, token, NotificationPage.fromJson);
  }

  Future<int> unreadCount(String token) =>
      _send('GET', Uri.parse(ApiEndpoints.unreadCount), token, _unread);

  /// Returns how many are still unread.
  Future<int> markRead(String token, String id) => _send(
    'POST',
    Uri.parse(ApiEndpoints.readNotification(id)),
    token,
    _unread,
  );

  Future<void> markAll(String token) => _send(
    'POST',
    Uri.parse(ApiEndpoints.readAllNotifications),
    token,
    _unread,
  );

  static int _unread(Map<String, dynamic> json) => json['unread'] as int;

  Future<T> _send<T>(
    String method,
    Uri url,
    String token,
    T Function(Map<String, dynamic> json) read,
  ) async {
    final body = await _api.send(http.Request(method, url), token: token);
    try {
      return read(body);
    } on TypeError {
      throw const AuthException(
        'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.',
      );
    }
  }
}
