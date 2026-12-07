import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../data/notification_api.dart';

/// The number on the bell. It follows the signed-in user and checks again
/// every [interval] while the app is on screen.
class UnreadController extends ChangeNotifier {
  static const Duration interval = Duration(minutes: 1);

  final AuthController _auth;
  final NotificationApi _api;
  Timer? _timer;
  String? _userId;
  int _count = 0;

  /// Bumped whenever the count is set, so a slower answer cannot undo it.
  int _version = 0;
  bool _paused = false;
  bool _disposed = false;

  UnreadController(this._auth) : _api = NotificationApi(_auth.api) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  int get count => _count;

  void _onAuthChanged() {
    final id = _auth.user?.id;
    if (id == _userId) return;
    _userId = id;
    update(0);
    _schedule();
    if (id != null) unawaited(refresh());
  }

  void _schedule() {
    _timer?.cancel();
    _timer = _userId == null || _paused
        ? null
        : Timer.periodic(interval, (_) => refresh());
  }

  /// Quietly does nothing on failure: a background check must not interrupt,
  /// or sign anybody out.
  Future<void> refresh() async {
    final token = _auth.token;
    if (token == null || _disposed) return;
    final version = ++_version;
    try {
      final count = await _api.unreadCount(token);
      if (version == _version && token == _auth.token) update(count);
    } on AuthException {
      // The next action the user takes will report what is wrong
    }
  }

  void update(int count) {
    _version++;
    final next = count < 0 ? 0 : count;
    if (_disposed || next == _count) return;
    _count = next;
    notifyListeners();
  }

  /// The app went to the background.
  void pause() {
    _paused = true;
    _schedule();
  }

  void resume() {
    _paused = false;
    _schedule();
    unawaited(refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
