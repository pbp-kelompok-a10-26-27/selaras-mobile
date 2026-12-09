import 'package:flutter/foundation.dart';

import '../data/challenges_api.dart';
import '../models/challenge_todo.dart';

/// The checklist of one challenge: loading it and ticking steps. A tick shows
/// at once and is put back, with the reason, if the server says no.
class ChallengeTodosController extends ChangeNotifier {
  final String slug;
  final ChallengesApi api;
  final VoidCallback? onUnauthorized;

  List<ChallengeTodo> _todos = const [];
  bool _joined = false;
  bool _completed = false;
  bool _loaded = false;
  String? _token;
  int _request = 0;
  bool _disposed = false;
  final Set<int> _busy = {};

  ChallengeTodosController({
    required this.slug,
    ChallengesApi? api,
    this.onUnauthorized,
  }) : api = api ?? ChallengesApi();

  List<ChallengeTodo> get todos => _todos;
  bool get joined => _joined;
  bool get completed => _completed;

  /// Whether there is a checklist to show. A challenge without steps, or one
  /// that could not be read, shows nothing.
  bool get hasTodos => _loaded && _todos.isNotEmpty;
  TodoProgress get progress => TodoProgress(
    done: _todos.where((todo) => todo.done).length,
    total: _todos.length,
  );

  Future<void> load({String? token}) async {
    _token = token;
    final request = ++_request;
    try {
      final list = await api.getTodos(slug, token: token);
      if (request != _request || _disposed) return;
      _todos = list.todos;
      _joined = list.joined;
      _completed = list.completed;
    } on ChallengesException catch (error) {
      if (request != _request || _disposed) return;
      if (error.isUnauthorized && token != null) onUnauthorized?.call();
      _todos = const [];
    }
    _loaded = true;
    _notify();
  }

  void _set(int id, bool done) {
    _todos = [
      for (final todo in _todos)
        todo.id == id ? todo.copyWith(done: done) : todo,
    ];
    _notify();
  }

  /// Flips a step. Returns the server's answer, or null when the tap was
  /// ignored (one is already on its way). Throws [ChallengesException] after
  /// putting the step back.
  Future<TodoTickResult?> toggle(ChallengeTodo todo) async {
    final token = _token;
    if (token == null || _busy.contains(todo.id)) return null;
    final done = !todo.done;
    _busy.add(todo.id);
    _set(todo.id, done);
    try {
      final result = await api.setTodo(slug, todo.id, done: done, token: token);
      if (_disposed) return result;
      _todos = result.todos;
      _completed = _completed || result.challengeCompleted;
      _notify();
      return result;
    } on ChallengesException catch (error) {
      if (!_disposed) _set(todo.id, !done);
      if (error.isUnauthorized) onUnauthorized?.call();
      rethrow;
    } finally {
      _busy.remove(todo.id);
    }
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
