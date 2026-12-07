import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../data/helpdesk_api.dart';
import '../models/ticket.dart';

/// One ticket and its conversation.
class TicketDetailController extends ChangeNotifier {
  final AuthController auth;
  final String id;
  final HelpdeskApi _api;

  TicketDetailController(this.auth, this.id) : _api = HelpdeskApi(auth.api);

  TicketDetail? ticket;
  List<TicketMessage> messages = const [];
  String? error;
  bool loading = false;
  bool sending = false;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final results = await auth.authorized(
        (token) => Future.wait<Object>([
          _api.ticket(token, id),
          _api.messages(token, id),
        ]),
      );
      ticket = results[0] as TicketDetail;
      messages = results[1] as List<TicketMessage>;
    } on AuthException catch (e) {
      error = e.message;
    }
    loading = false;
    _notify();
  }

  /// Posts a reply. Throws [AuthException] when it was not accepted.
  Future<void> send(String text, {int? replyTo}) async {
    sending = true;
    _notify();
    try {
      final message = await auth.authorized(
        (token) => _api.reply(token, id, text, replyTo: replyTo),
      );
      messages = [...messages, message];
    } on AuthException catch (e) {
      // Closed or reassigned while the page was open
      if (e.statusCode == 409 || e.statusCode == 403) await load();
      rethrow;
    } finally {
      sending = false;
      _notify();
    }
  }

  Future<void> delete() => auth.authorized((token) => _api.delete(token, id));

  Future<Uint8List> image(Attachment attachment) =>
      auth.authorized((token) => _api.image(token, attachment.url));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
