import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/challenges_api.dart';
import '../models/challenge.dart';

/// Manages loading and mutations (join, leave, check-in) for a single challenge.
class ChallengeDetailController extends ChangeNotifier {
  final String slug;
  final ChallengesApi api;
  final VoidCallback? onUnauthorized;
  final VoidCallback? onMutated;

  ChallengeDetail? _detail;
  String? _token;
  bool _isSignedIn = false;

  bool _isLoading = false;
  bool _isJoining = false;
  bool _isLeaving = false;
  bool _isSubmittingCheckIn = false;
  bool _hasLoadedOnce = false;
  bool _mutated = false;
  String? _errorMessage;

  int _requestId = 0;
  bool _disposed = false;

  ChallengeDetailController({
    required this.slug,
    ChallengesApi? api,
    this.onUnauthorized,
    this.onMutated,
  }) : api = api ?? ChallengesApi();

  ChallengeDetail? get detail => _detail;
  bool get isSignedIn => _isSignedIn;
  bool get isLoading => _isLoading;
  bool get isJoining => _isJoining;
  bool get isLeaving => _isLeaving;
  bool get isSubmittingCheckIn => _isSubmittingCheckIn;
  bool get isBusy => _isJoining || _isLeaving || _isSubmittingCheckIn;
  bool get mutated => _mutated;
  String? get errorMessage => _errorMessage;

  /// Syncs auth changes from `AuthScope` and loads/reloads detail as needed.
  Future<void> syncAuth({
    required String? token,
    required bool isSignedIn,
  }) async {
    final changed =
        !_hasLoadedOnce || _token != token || _isSignedIn != isSignedIn;
    _token = token;
    _isSignedIn = isSignedIn;
    if (changed) {
      await load();
    }
  }

  /// Fetches the latest challenge detail.
  Future<void> load({bool silent = false}) async {
    final requestId = ++_requestId;
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      _notify();
    }

    try {
      final fetched = await api.getChallengeDetail(slug, token: _token);
      if (requestId != _requestId || _disposed) return;
      _detail = fetched;
      _errorMessage = null;
      _hasLoadedOnce = true;
    } on ChallengesException catch (error) {
      if (requestId != _requestId || _disposed) return;
      if (error.isUnauthorized && _token != null) {
        onUnauthorized?.call();
      }
      _errorMessage = error.message;
      _hasLoadedOnce = true;
    } finally {
      if (requestId == _requestId && !_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  /// Pull-to-refresh entry point.
  Future<void> refresh() => load(silent: _detail != null);

  /// Joins the challenge and refreshes detail state.
  Future<String> join() async {
    final token = _requireToken();
    _isJoining = true;
    _notify();
    try {
      final result = await api.joinChallenge(slug, token: token);
      _markMutated();
      if (result.detail != null) {
        _detail = result.detail;
      } else {
        await load(silent: true);
      }
      return result.message.isNotEmpty
          ? result.message
          : 'Kamu sudah bergabung di challenge ini. Semangat!';
    } on ChallengesException catch (error) {
      if (error.isUnauthorized) onUnauthorized?.call();
      rethrow;
    } finally {
      _isJoining = false;
      _notify();
    }
  }

  /// Leaves the challenge and refreshes detail state.
  Future<void> leave() async {
    final token = _requireToken();
    _isLeaving = true;
    _notify();
    try {
      await api.leaveChallenge(slug, token: token);
      _markMutated();
      await load(silent: true);
    } on ChallengesException catch (error) {
      if (error.isUnauthorized) onUnauthorized?.call();
      rethrow;
    } finally {
      _isLeaving = false;
      _notify();
    }
  }

  /// Records or updates today's check-in reflection and reloads detail.
  Future<CheckInSubmissionResult> submitCheckIn(String notes) async {
    final token = _requireToken();
    _isSubmittingCheckIn = true;
    _notify();
    try {
      final result = await api.submitCheckIn(slug, notes: notes, token: token);
      _markMutated();
      await load(silent: true);
      return result;
    } on ChallengesException catch (error) {
      if (error.isUnauthorized) onUnauthorized?.call();
      rethrow;
    } finally {
      _isSubmittingCheckIn = false;
      _notify();
    }
  }

  /// A checklist step changed: the challenge may now be complete and a badge
  /// earned, so reload quietly and tell whoever shows the list of challenges.
  void noteTodoChanged() {
    _markMutated();
    unawaited(load(silent: true));
  }

  String _requireToken() {
    final token = _token;
    if (token == null || token.isEmpty) {
      throw const ChallengesException(
        'Masuk dulu untuk melanjutkan aksi ini.',
        statusCode: 401,
      );
    }
    return token;
  }

  void _markMutated() {
    _mutated = true;
    onMutated?.call();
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
