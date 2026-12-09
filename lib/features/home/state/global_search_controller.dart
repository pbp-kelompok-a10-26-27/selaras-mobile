import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../data/search_api.dart';
import '../models/search_results.dart';

/// Looks up articles and challenges as the user types, without asking the
/// server for every letter: it waits for a pause, skips queries too short to
/// mean anything, never repeats the same words, and ignores any answer that
/// arrives after a newer search was started.
class GlobalSearchController extends ChangeNotifier {
  /// The shortest query worth asking the server about.
  static const minLength = 2;

  final SearchApi api;
  final Duration debounce;

  GlobalSearchController(
    this.api, {
    this.debounce = const Duration(milliseconds: 350),
  });

  Timer? _timer;
  int _generation = 0;
  String _words = '';
  SearchResults? _results;
  bool _loading = false;
  String? _error;
  bool _disposed = false;

  /// The latest answer; kept on screen while a newer one is on its way.
  SearchResults? get results => _results;

  /// Waiting for the pause, or for the server.
  bool get loading => _loading;
  String? get error => _error;

  /// Call with the text as it changes.
  void onChanged(String text) {
    final words = text.trim();
    // Same words, only spacing or letter case changed
    if (words.toLowerCase() == _words.toLowerCase()) return;
    _words = words;
    _timer?.cancel();
    final generation = ++_generation;
    _error = null;

    if (words.length < minLength) {
      _results = null;
      _loading = false;
    } else {
      _loading = true;
      _timer = Timer(debounce, () => _ask(words, generation));
    }
    _notify();
  }

  /// Asks again after a failure.
  void retry() {
    final words = _words;
    if (words.length < minLength) return;
    _timer?.cancel();
    final generation = ++_generation;
    _error = null;
    _loading = true;
    _notify();
    unawaited(_ask(words, generation));
  }

  Future<void> _ask(String words, int generation) async {
    try {
      final results = await api.search(words);
      if (generation != _generation) return;
      _results = results;
      _error = null;
    } on AuthException catch (error) {
      if (generation != _generation) return;
      _results = null;
      _error = error.message;
    }
    _loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
