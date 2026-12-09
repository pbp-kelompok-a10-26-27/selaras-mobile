import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../data/notification_api.dart';
import '../models/app_notification.dart';
import 'unread_controller.dart';

/// The inbox list. Marking as read shows at once and is taken back if the
/// server refuses.
class InboxController extends ChangeNotifier {
  final AuthController _auth;
  final UnreadController unread;
  final NotificationApi _api;

  NotificationFilter _filter = NotificationFilter.all;
  final List<AppNotification> _items = [];

  /// Marked here; kept so a slower list answer cannot make them unread again.
  final Set<String> _readIds = {};

  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  bool _loaded = false;
  String? _error;
  int _page = 1;
  int _pageSize = 20;

  /// The unread total the list on screen accounts for.
  int _seen = 0;
  int _generation = 0;
  bool _disposed = false;

  InboxController(this._auth, this.unread) : _api = NotificationApi(_auth.api) {
    unread.addListener(_notify);
  }

  NotificationFilter get filter => _filter;
  List<AppNotification> get items => [
    for (final item in _items)
      _readIds.contains(item.id) && !item.isRead ? item.asRead() : item,
  ];
  bool get hasMore => _hasMore;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get loaded => _loaded;
  String? get error => _error;

  /// Something arrived that the list does not show yet.
  bool get hasNew => _loaded && unread.count > _seen;

  Future<void> setFilter(NotificationFilter filter) async {
    if (filter == _filter) return;
    _filter = filter;
    _items.clear();
    _loaded = false;
    await load();
  }

  Future<void> load() async {
    final generation = ++_generation;
    _loading = true;
    _loadingMore = false;
    _error = null;
    _notify();
    try {
      final page = await _auth.authorized((token) => _api.list(token, _filter));
      if (generation != _generation) return;
      _items
        ..clear()
        ..addAll(page.items);
      _page = 1;
      if (page.hasMore) _pageSize = page.items.length;
      _hasMore = page.hasMore;
      _loaded = true;
      _seen = page.unread;
      unread.update(page.unread);
    } on AuthException catch (error) {
      if (generation != _generation) return;
      _error = error.message;
    }
    _loading = false;
    _notify();
  }

  Future<void> loadMore() async {
    if (!_hasMore || _loading || _loadingMore) return;
    final generation = _generation;
    _loadingMore = true;
    _error = null;
    _notify();
    // Reading shrinks the unread list, so its next page is found by how many
    // unread ones are already here
    final next = _filter == NotificationFilter.unread
        ? items.where((item) => !item.isRead).length ~/ _pageSize + 1
        : _page + 1;
    try {
      final page = await _auth.authorized(
        (token) => _api.list(token, _filter, page: next),
      );
      if (generation != _generation) return;
      // New arrivals push older ones onto the next page: skip repeats
      final known = {for (final item in _items) item.id};
      _items.addAll(page.items.where((item) => !known.contains(item.id)));
      _page = next;
      _hasMore = page.hasMore;
    } on AuthException catch (error) {
      if (generation != _generation) return;
      _error = error.message;
    }
    _loadingMore = false;
    _notify();
  }

  /// Returns why it failed, or `null`.
  Future<String?> markRead(AppNotification item) async {
    if (item.isRead || !_readIds.add(item.id)) return null;
    _shift(-1);
    _notify();
    try {
      final left = await _auth.authorized(
        (token) => _api.markRead(token, item.id),
      );
      if (!_disposed) unread.update(left);
      return null;
    } on AuthException catch (error) {
      _readIds.remove(item.id);
      _shift(1);
      _notify();
      return error.message;
    }
  }

  /// Returns why it failed, or `null`.
  Future<String?> markAll() async {
    final before = unread.count;
    final seen = _seen;
    final marked = {
      for (final item in _items)
        if (!item.isRead && !_readIds.contains(item.id)) item.id,
    };
    _readIds.addAll(marked);
    _seen = 0;
    if (!_disposed) unread.update(0);
    _notify();
    try {
      await _auth.authorized(_api.markAll);
      return null;
    } on AuthException catch (error) {
      _readIds.removeAll(marked);
      _seen = seen;
      if (!_disposed) unread.update(before);
      _notify();
      return error.message;
    }
  }

  /// Moves the total and what the list accounts for together, so arrivals the
  /// list does not show yet are still counted as new.
  void _shift(int by) {
    if (_disposed) return;
    _seen += by;
    unread.update(unread.count + by);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unread.removeListener(_notify);
    super.dispose();
  }
}
