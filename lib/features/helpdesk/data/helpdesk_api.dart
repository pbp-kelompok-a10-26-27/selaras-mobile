import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../../accounts/data/auth_api.dart';
import '../models/ticket.dart';

/// Client for the help desk endpoints. Failures are [AuthException]s, like the
/// rest of the app's requests.
class HelpdeskApi {
  static const String _unexpected =
      'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.';

  static const Duration uploadTimeout = Duration(minutes: 2);

  final AuthApi _api;

  const HelpdeskApi(this._api);

  Future<TicketPage> tickets(
    String token,
    TicketQuery query, {
    int page = 1,
  }) async {
    final url = Uri.parse(ApiEndpoints.helpdeskTickets)
        .replace(queryParameters: query.toParameters(page));
    return _parse(
      await _api.send(http.Request('GET', url), token: token),
      TicketPage.fromJson,
    );
  }

  Future<TicketStats> stats(String token) async => _parse(
    await _api.send(_request('GET', ApiEndpoints.ticketStats), token: token),
    TicketStats.fromJson,
  );

  Future<TicketDetail> ticket(String token, String id) async => _parse(
    await _api.send(_request('GET', ApiEndpoints.ticket(id)), token: token),
    TicketDetail.fromJson,
  );

  /// The conversation, oldest first.
  Future<List<TicketMessage>> messages(String token, String id) async {
    final data = await _api.sendJson(
      _request('GET', ApiEndpoints.ticketMessages(id)),
      token: token,
    );
    if (data is List) {
      try {
        return [
          for (final item in data)
            TicketMessage.fromJson(item as Map<String, dynamic>),
        ];
      } on TypeError {
        // reported below
      }
    }
    throw const AuthException(_unexpected);
  }

  Future<TicketMessage> reply(
    String token,
    String id,
    String message, {
    int? replyTo,
  }) async => _parse(
    await _api.send(
      _request('POST', ApiEndpoints.ticketMessages(id), {
        'message': message,
        'reply_to': ?replyTo,
      }),
      token: token,
    ),
    TicketMessage.fromJson,
  );

  Future<Ticket> create(
    String token, {
    required String subject,
    required String description,
    required TicketPriority priority,
    List<PickedImage> images = const [],
    List<String> links = const [],
  }) async {
    final request =
        http.MultipartRequest('POST', Uri.parse(ApiEndpoints.helpdeskTickets))
          ..fields['subject'] = subject
          ..fields['description'] = description
          ..fields['priority'] = priority.api;
    for (final image in images) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'attachments',
          image.bytes,
          filename: image.name,
        ),
      );
    }
    // The field repeats once per link, which `fields` cannot express
    for (final link in links) {
      request.files.add(http.MultipartFile.fromString('image_links', link));
    }
    // Several screenshots on a slow network take a while, and giving up
    // early invites a retry that opens the ticket twice
    return _parse(
      await _api.send(request, token: token, limit: uploadTimeout),
      Ticket.fromJson,
    );
  }

  Future<void> delete(String token, String id) =>
      _api.send(_request('DELETE', ApiEndpoints.ticket(id)), token: token);

  /// An uploaded screenshot. Only the path of [url] is used, so the token goes
  /// to our own server whatever address the response named.
  Future<Uint8List> image(String token, String url) {
    final target = Uri.parse(ApiEndpoints.baseUrl)
        .replace(path: Uri.parse(url).path);
    return _api.sendForBytes(http.Request('GET', target), token: token);
  }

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
      throw const AuthException(_unexpected);
    }
  }
}
