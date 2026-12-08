import 'package:flutter/foundation.dart';

import '../data/challenges_api.dart';
import '../models/challenge_badge.dart';
import '../models/challenge_history.dart';

/// Tab filters matching `apps.challenges.views.challenge_history`.
enum ChallengeHistoryTab {
  all('all', 'Semua'),
  ongoing('ongoing', 'Berjalan'),
  completed('completed', 'Selesai');

  final String apiValue;
  final String label;

  const ChallengeHistoryTab(this.apiValue, this.label);
}

/// Manages user's challenge history, stats, tab filtering, and featured badge.
class ChallengeHistoryController extends ChangeNotifier {
  final ChallengesApi api;
  final VoidCallback? onUnauthorized;

  ChallengeHistory? _history;
  ChallengeHistoryTab _activeTab = ChallengeHistoryTab.all;
  String? _token;
  bool _isSignedIn = false;

  bool _isLoading = false;
  bool _isSwitchingTab = false;
  bool _hasLoadedOnce = false;
  int? _updatingBadgeId;
  String? _errorMessage;

  int _requestId = 0;
  bool _disposed = false;

  ChallengeHistoryController({ChallengesApi? api, this.onUnauthorized})
    : api = api ?? ChallengesApi();

  ChallengeHistory? get history => _history;
  ChallengeHistoryTab get activeTab => _activeTab;
  bool get isSignedIn => _isSignedIn;
  bool get isLoading => _isLoading;
  bool get isSwitchingTab => _isSwitchingTab;
  int? get updatingBadgeId => _updatingBadgeId;
  String? get errorMessage => _errorMessage;

  /// Syncs auth state from `AuthScope` and loads history when signed in.
  Future<void> syncAuth({
    required String? token,
    required bool isSignedIn,
  }) async {
    final changed =
        !_hasLoadedOnce || _token != token || _isSignedIn != isSignedIn;
    _token = token;
    _isSignedIn = isSignedIn;

    if (!_isSignedIn || _token == null) {
      _history = null;
      _errorMessage = null;
      _isLoading = false;
      _hasLoadedOnce = true;
      _notify();
      return;
    }

    if (changed) {
      await load();
    }
  }

  /// Fetches history for the current tab.
  Future<void> load({bool showTabSpinner = false}) async {
    final token = _token;
    if (token == null || token.isEmpty) return;

    final requestId = ++_requestId;
    if (showTabSpinner) {
      _isSwitchingTab = true;
    } else {
      _isLoading = true;
    }
    _errorMessage = null;
    _notify();

    try {
      final fetched = await api.getHistory(
        tab: _activeTab.apiValue,
        token: token,
      );
      if (requestId != _requestId || _disposed) return;
      _history = fetched;
      _errorMessage = null;
      _hasLoadedOnce = true;
    } on ChallengesException catch (error) {
      if (requestId != _requestId || _disposed) return;
      if (error.isUnauthorized) onUnauthorized?.call();
      _errorMessage = error.message;
      _hasLoadedOnce = true;
    } finally {
      if (requestId == _requestId && !_disposed) {
        _isLoading = false;
        _isSwitchingTab = false;
        _notify();
      }
    }
  }

  /// Pull-to-refresh entry point.
  Future<void> refresh() => load(showTabSpinner: _history != null);

  /// Switches the participation filter tab and reloads.
  Future<void> setTab(ChallengeHistoryTab tab) async {
    if (_activeTab == tab) return;
    _activeTab = tab;
    await load(showTabSpinner: true);
  }

  /// Toggles [target] as the user's featured badge (or clears it if already
  /// featured). Returns a user-facing status message.
  Future<String> toggleFeaturedBadge(UserBadge target) async {
    final token = _token;
    if (token == null || token.isEmpty) {
      throw const ChallengesException(
        'Masuk dulu untuk mengatur lencana utama.',
        statusCode: 401,
      );
    }

    final willFeature = !target.isFeatured;
    _updatingBadgeId = target.id;
    _notify();

    try {
      await api.setFeaturedBadge(willFeature ? target.id : null, token: token);
      final current = _history;
      if (current != null && !_disposed) {
        final updatedBadges = [
          for (final badge in current.userBadges)
            badge.copyWith(isFeatured: willFeature && badge.id == target.id),
        ];
        _history = ChallengeHistory(
          stats: current.stats,
          participations: current.participations,
          userBadges: updatedBadges,
        );
      }
      return willFeature
          ? 'Lencana “${target.badge.name}” dipasang sebagai lencana utama.'
          : 'Lencana utama dilepas.';
    } on ChallengesException catch (error) {
      if (error.isUnauthorized) onUnauthorized?.call();
      rethrow;
    } finally {
      _updatingBadgeId = null;
      _notify();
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
