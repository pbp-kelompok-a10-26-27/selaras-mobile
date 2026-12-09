import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../data/admin_api.dart';

/// One filtered, paged admin list.
class AdminListController<T> extends ChangeNotifier {
  final AdminApi api;
  final String path;
  final T Function(Json json) read;

  /// Extra numbers from their own endpoint, under `kpis`.
  final String? statsPath;

  final Map<String, String> _query;
  List<T> _items = const [];
  Json _metrics = const {};
  int _count = 0;
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _generation = 0;
  bool _disposed = false;

  AdminListController(
    this.api,
    this.path,
    this.read, {
    this.statsPath,
    Map<String, String> query = const {},
  }) : _query = {...query};

  List<T> get items => _items;
  Json get metrics => _metrics;
  int get count => _count;
  bool get hasMore => _hasMore;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  String? get error => _error;
  String filter(String key) => _query[key] ?? '';

  /// An empty [value] removes the filter.
  Future<void> setFilter(String key, String value) {
    if (filter(key) == value) return Future.value();
    if (value.isEmpty) {
      _query.remove(key);
    } else {
      _query[key] = value;
    }
    _items = const [];
    return load();
  }

  /// Loads the first page again, keeping what is shown meanwhile.
  Future<void> load() async {
    final generation = ++_generation;
    _loading = true;
    _loadingMore = false;
    _error = null;
    _notify();
    try {
      final (items, data) = await _fetch(1);
      var metrics = data['metrics'] as Json?;
      if (statsPath != null) {
        metrics = await api.get(statsPath!, (json) => json['kpis'] as Json);
      }
      if (generation != _generation) return;
      _items = items;
      _metrics = metrics ?? const {};
      _count = data['count'] as int;
      _hasMore = data['next'] != null;
      _page = 1;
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
    try {
      final (items, data) = await _fetch(_page + 1);
      if (generation != _generation) return;
      _items = [..._items, ...items];
      _hasMore = data['next'] != null;
      _page++;
    } on AuthException catch (error) {
      if (generation != _generation) return;
      _error = error.message;
    }
    _loadingMore = false;
    _notify();
  }

  Future<(List<T>, Json)> _fetch(int page) => api.get(
    path,
    (json) => (
      [for (final item in json['results'] as List<dynamic>) read(item as Json)],
      json,
    ),
    query: {..._query, if (page > 1) 'page': '$page'},
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
