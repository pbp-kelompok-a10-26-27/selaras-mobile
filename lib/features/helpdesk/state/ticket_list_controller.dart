import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../data/helpdesk_api.dart';
import '../models/ticket.dart';

/// The ticket list: what is filtered, the pages loaded so far and the counts.
class TicketListController extends ChangeNotifier {
  final AuthController auth;
  final HelpdeskApi _api;

  TicketListController(this.auth) : _api = HelpdeskApi(auth.api);

  TicketQuery query = const TicketQuery();
  List<Ticket> tickets = const [];
  TicketStats? stats;
  int total = 0;
  bool hasMore = false;
  bool loading = false;
  bool loadingMore = false;

  /// Why the last load failed; what was already shown stays.
  String? error;

  /// Whether a list has arrived at least once.
  bool loaded = false;

  int _page = 1;

  /// Answers from requests older than this are ignored.
  int _generation = 0;
  bool _disposed = false;

  /// Reads the first page and the counts.
  Future<void> load() async {
    final generation = ++_generation;
    loading = true;
    loadingMore = false;
    error = null;
    _notify();
    try {
      final results = await auth.authorized(
        (token) => Future.wait<Object>([
          _api.tickets(token, query),
          _api.stats(token),
        ]),
      );
      final page = results[0] as TicketPage;
      final counts = results[1] as TicketStats;
      if (generation != _generation) return;
      tickets = page.tickets;
      total = page.total;
      hasMore = page.hasMore;
      stats = counts;
      loaded = true;
      _page = 1;
    } on AuthException catch (e) {
      if (generation != _generation) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  /// Changes the filters and starts again.
  Future<void> apply(TicketQuery next) {
    query = next;
    // The old results do not match the new filters
    tickets = const [];
    loaded = false;
    return load();
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final generation = _generation;
    loadingMore = true;
    error = null;
    _notify();
    try {
      final page = await auth.authorized(
        (token) => _api.tickets(token, query, page: _page + 1),
      );
      if (generation != _generation) return;
      final known = {for (final ticket in tickets) ticket.id};
      tickets = [
        ...tickets,
        // A new ticket can push one already shown onto the next page
        ...page.tickets.where((ticket) => !known.contains(ticket.id)),
      ];
      total = page.total;
      hasMore = page.hasMore;
      _page++;
    } on AuthException catch (e) {
      if (generation != _generation) return;
      error = e.message;
    }
    loadingMore = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
