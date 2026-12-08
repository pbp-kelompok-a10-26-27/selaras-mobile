import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../accounts/state/auth_controller.dart';
import '../data/article_api.dart';
import '../models/article.dart';

/// Shared by the catalog and every article opened from it.
class ReaderProgress extends ChangeNotifier {
  final ArticleApi _api;
  final AuthController _auth;
  final _finished = <int>{};
  final _pending = <String>{};
  String? _token;
  int _session = 0;
  int _statsRequest = 0;
  bool _disposed = false;

  ReaderStats? stats;
  String? statsError;
  bool statsLoading = false;

  ReaderProgress(this._api, this._auth) {
    _auth.addListener(_sessionChanged);
    _sessionChanged();
  }

  bool isRead(Article article) =>
      _token != null && (article.readByMe || _finished.contains(article.id));

  bool isMarking(String slug) => _pending.contains(slug);

  void _sessionChanged() {
    final token = _auth.isSignedIn ? _auth.token : null;
    if (_token == token) return;
    _token = token;
    _session++;
    _finished.clear();
    _pending.clear();
    stats = null;
    statsError = null;
    statsLoading = false;
    if (token == null) {
      notifyListeners();
    } else {
      unawaited(refreshStats());
    }
  }

  Future<void> refreshStats() async {
    final token = _token;
    if (token == null) return;
    final session = _session;
    final request = ++_statsRequest;
    statsLoading = true;
    statsError = null;
    notifyListeners();
    try {
      final result = await _api.fetchStats(token: token);
      if (_isCurrent(session) && request == _statsRequest) stats = result;
    } on ArticleApiException catch (error) {
      if (_isCurrent(session) && request == _statsRequest) {
        statsError = error.message;
        await handleUnauthorized(error, token);
      }
    } finally {
      if (_isCurrent(session) && request == _statsRequest) {
        statsLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> markFinished(Article article) async {
    final token = _token;
    final slug = article.slug;
    if (token == null || isRead(article) || !_pending.add(slug)) return false;
    final session = _session;
    notifyListeners();
    try {
      final result = await _api.markFinished(slug, token: token);
      if (!_isCurrent(session)) return false;
      if (!result.read) {
        throw const ArticleApiException('Status bacaan belum tersimpan.');
      }
      _finished.add(article.id);
      unawaited(refreshStats());
      return true;
    } on ArticleApiException catch (error) {
      if (!_isCurrent(session)) return false;
      await handleUnauthorized(error, token);
      if (_isCurrent(session)) rethrow;
      return false;
    } finally {
      if (_isCurrent(session)) {
        _pending.remove(slug);
        notifyListeners();
      }
    }
  }

  Future<void> handleUnauthorized(
    ArticleApiException error,
    String? token,
  ) async {
    if (error.statusCode == 401 && token != null && _auth.token == token) {
      await _auth.expire();
    }
  }

  bool _isCurrent(int session) =>
      !_disposed && _session == session && _auth.token == _token;

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
