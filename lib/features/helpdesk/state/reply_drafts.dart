/// Replies typed but not sent, kept while the app is running. Keyed by user as
/// well as ticket, so nobody sees another account's draft.
class ReplyDrafts {
  static final Map<String, String> _drafts = {};

  static String read(String userId, String ticketId) =>
      _drafts['$userId/$ticketId'] ?? '';

  static void save(String userId, String ticketId, String text) {
    final key = '$userId/$ticketId';
    if (text.trim().isEmpty) {
      _drafts.remove(key);
    } else {
      _drafts[key] = text;
    }
  }

  static void clear() => _drafts.clear();
}
