import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/api_endpoints.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_controller.dart';
import '../models/home_data.dart';

/// Loads the user dashboard. Guests are asked for without a token and get the
/// public sections.
class HomeController extends ChangeNotifier {
  final AuthController _auth;

  HomeData? _data;
  String? _error;
  int _generation = 0;
  bool _disposed = false;

  HomeController(this._auth);

  /// Kept while refreshing, and after a failed refresh.
  HomeData? get data => _data;
  String? get error => _error;

  Future<void> load() async {
    final generation = ++_generation;
    _error = null;
    _notify();
    try {
      final data = _auth.isSignedIn
          ? await _auth.authorized(_fetch)
          : await _fetch(null);
      if (generation != _generation) return;
      _data = data;
    } on AuthException catch (error) {
      if (generation != _generation) return;
      _error = error.message;
    }
    _notify();
  }

  Future<HomeData> _fetch(String? token) async {
    final body = await _auth.api.send(
      http.Request('GET', Uri.parse(ApiEndpoints.home)),
      token: token,
    );
    try {
      return HomeData.fromJson(body);
    } on TypeError {
      throw const AuthException(
        'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.',
      );
    } on FormatException {
      throw const AuthException(
        'Jawaban server agak aneh. Coba lagi sebentar lagi, ya.',
      );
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
