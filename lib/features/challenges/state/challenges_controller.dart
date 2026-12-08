import 'package:flutter/foundation.dart';

import '../data/challenges_api.dart';
import '../models/challenge.dart';
import '../models/community_goal.dart';
import '../models/weather_advice.dart';

/// Filter options matching `apps.challenges.views.challenge_list`.
enum ChallengeStatusFilter {
  all('all', 'Semua'),
  active('active', 'Berjalan'),
  upcoming('upcoming', 'Segera'),
  my('my', 'Challenge saya'),
  ended('ended', 'Selesai');

  final String apiValue;
  final String label;

  const ChallengeStatusFilter(this.apiValue, this.label);
}

/// Curated Indonesian city coordinates for weather suggestions without
/// requiring platform GPS plugins.
class WeatherLocationPreset {
  final String label;
  final double latitude;
  final double longitude;

  const WeatherLocationPreset({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  static const List<WeatherLocationPreset> presets = [
    WeatherLocationPreset(
      label: 'Jakarta (bawaan)',
      latitude: -6.2088,
      longitude: 106.8456,
    ),
    WeatherLocationPreset(
      label: 'Depok (Kampus UI)',
      latitude: -6.3649,
      longitude: 106.8286,
    ),
    WeatherLocationPreset(
      label: 'Bandung',
      latitude: -6.9175,
      longitude: 107.6191,
    ),
    WeatherLocationPreset(
      label: 'Yogyakarta',
      latitude: -7.7956,
      longitude: 110.3695,
    ),
    WeatherLocationPreset(
      label: 'Surabaya',
      latitude: -7.2575,
      longitude: 112.7521,
    ),
    WeatherLocationPreset(
      label: 'Semarang',
      latitude: -6.9667,
      longitude: 110.4167,
    ),
    WeatherLocationPreset(
      label: 'Denpasar',
      latitude: -8.6705,
      longitude: 115.2126,
    ),
    WeatherLocationPreset(
      label: 'Makassar',
      latitude: -5.1477,
      longitude: 119.4327,
    ),
    WeatherLocationPreset(label: 'Medan', latitude: 3.5952, longitude: 98.6722),
  ];
}

/// Manages catalog, search/status filters, community goals, and weather advice.
class ChallengesController extends ChangeNotifier {
  final ChallengesApi api;
  final VoidCallback? onUnauthorized;

  List<Challenge> _challenges = const [];
  List<CommunityGoal> _communityGoals = const [];
  WeatherAdvice? _weather;
  WeatherLocationPreset? _selectedLocation;

  String _searchQuery = '';
  ChallengeStatusFilter _statusFilter = ChallengeStatusFilter.all;
  String? _token;
  bool _isSignedIn = false;

  bool _isLoading = false;
  bool _isFiltering = false;
  bool _isWeatherLoading = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;

  int _listRequestId = 0;
  int _weatherRequestId = 0;
  bool _disposed = false;

  ChallengesController({ChallengesApi? api, this.onUnauthorized})
    : api = api ?? ChallengesApi();

  List<Challenge> get challenges => _challenges;
  List<CommunityGoal> get communityGoals => _communityGoals;
  WeatherAdvice? get weather => _weather;
  WeatherLocationPreset? get selectedLocation => _selectedLocation;

  String get searchQuery => _searchQuery;
  ChallengeStatusFilter get statusFilter => _statusFilter;
  bool get isSignedIn => _isSignedIn;
  bool get isLoading => _isLoading;
  bool get isFiltering => _isFiltering;
  bool get isWeatherLoading => _isWeatherLoading;
  bool get hasLoadedOnce => _hasLoadedOnce;
  String? get errorMessage => _errorMessage;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _statusFilter != ChallengeStatusFilter.all;

  List<ChallengeStatusFilter> get availableFilters => [
    ChallengeStatusFilter.all,
    ChallengeStatusFilter.active,
    ChallengeStatusFilter.upcoming,
    if (_isSignedIn) ChallengeStatusFilter.my,
    ChallengeStatusFilter.ended,
  ];

  /// Syncs auth changes from `AuthScope` and reloads when the session changes.
  Future<void> syncAuth({
    required String? token,
    required bool isSignedIn,
  }) async {
    final changed =
        !_hasLoadedOnce || _token != token || _isSignedIn != isSignedIn;
    _token = token;
    _isSignedIn = isSignedIn;
    if (!_isSignedIn && _statusFilter == ChallengeStatusFilter.my) {
      _statusFilter = ChallengeStatusFilter.all;
    }
    if (changed) {
      await loadAll();
    }
  }

  /// Loads catalog, community goals, and weather advice in parallel.
  /// Community goals and weather degrade gracefully if unavailable.
  Future<void> loadAll() async {
    _isLoading = !_hasLoadedOnce;
    _errorMessage = null;
    _notify();

    await Future.wait([
      _fetchChallenges(showFilterSpinner: _hasLoadedOnce),
      _fetchCommunityGoals(),
      _fetchWeather(),
    ]);

    _hasLoadedOnce = true;
    _isLoading = false;
    _notify();
  }

  /// Pull-to-refresh entry point.
  Future<void> refresh() => loadAll();

  /// Updates the active status filter and reloads challenges.
  Future<void> setStatusFilter(ChallengeStatusFilter filter) async {
    if (filter == ChallengeStatusFilter.my && !_isSignedIn) return;
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    await _fetchChallenges(showFilterSpinner: true);
  }

  /// Updates the keyword query and reloads challenges.
  Future<void> setSearchQuery(String query) async {
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    await _fetchChallenges(showFilterSpinner: true);
  }

  /// Clears search and status filters, then reloads challenges.
  Future<void> clearFilters() async {
    if (!hasActiveFilters) return;
    _searchQuery = '';
    _statusFilter = ChallengeStatusFilter.all;
    await _fetchChallenges(showFilterSpinner: true);
  }

  /// Changes the weather location preset (or resets to default Jakarta when
  /// [preset] is `null` or the Jakarta preset) and refreshes weather advice.
  Future<void> selectLocation(WeatherLocationPreset? preset) async {
    _selectedLocation = preset;
    await _fetchWeather();
  }

  Future<void> _fetchChallenges({required bool showFilterSpinner}) async {
    final requestId = ++_listRequestId;
    if (showFilterSpinner) {
      _isFiltering = true;
      _errorMessage = null;
      _notify();
    }

    try {
      final items = await api.listChallenges(
        search: _searchQuery,
        status: _statusFilter.apiValue,
        token: _token,
      );
      if (requestId != _listRequestId || _disposed) return;
      _challenges = items;
      _errorMessage = null;
    } on ChallengesException catch (error) {
      if (requestId != _listRequestId || _disposed) return;
      if (error.isUnauthorized && _token != null) {
        onUnauthorized?.call();
      }
      _errorMessage = error.message;
    } finally {
      if (requestId == _listRequestId && !_disposed) {
        _isFiltering = false;
        _notify();
      }
    }
  }

  Future<void> _fetchCommunityGoals() async {
    try {
      final goals = await api.getCommunityGoals(token: _token);
      if (_disposed) return;
      _communityGoals = goals;
      _notify();
    } on ChallengesException {
      // Optional section: keep existing/empty goals without blocking catalog.
    }
  }

  Future<void> _fetchWeather() async {
    final requestId = ++_weatherRequestId;
    _isWeatherLoading = true;
    _notify();

    try {
      final preset = _selectedLocation;
      final isDefault =
          preset == null || preset == WeatherLocationPreset.presets.first;
      final fetched = await api.getWeather(
        lat: isDefault ? null : preset.latitude,
        lon: isDefault ? null : preset.longitude,
      );
      if (requestId != _weatherRequestId || _disposed) return;

      // Preserve the chosen city's friendly name when backend returns generic "Lokasimu".
      final label = !isDefault && fetched.locationLabel == 'Lokasimu'
          ? preset.label
          : fetched.locationLabel;

      _weather = WeatherAdvice(
        temperature: fetched.temperature,
        condition: fetched.condition,
        icon: fetched.icon,
        isOutdoorFriendly: fetched.isOutdoorFriendly,
        suggestion: fetched.suggestion,
        locationLabel: label,
        isCustomLocation: !isDefault || fetched.isCustomLocation,
        latitude: fetched.latitude,
        longitude: fetched.longitude,
        isFallback: fetched.isFallback,
      );
    } on ChallengesException {
      // Weather advice is supplementary; keep previous data or stay hidden.
    } finally {
      if (requestId == _weatherRequestId && !_disposed) {
        _isWeatherLoading = false;
        _notify();
      }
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
