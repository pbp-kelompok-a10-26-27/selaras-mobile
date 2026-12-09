import 'package:flutter/foundation.dart';

import '../data/auth_api.dart';
import '../data/profile_api.dart';
import '../models/app_user.dart';
import '../models/badge_collection.dart';
import '../models/profile_summary.dart';
import 'auth_controller.dart';

/// The profile data and actions behind one account page.
class ProfileController extends ChangeNotifier {
  final AuthController auth;
  final ProfileApi api;

  ProfileController(this.auth) : api = ProfileApi(auth.api);

  ProfileSummary? _summary;
  BadgeCollection? _badges;
  String? _error;
  bool _loading = false;
  bool _disposed = false;

  ProfileSummary? get summary => _summary;
  BadgeCollection? get badges => _badges;

  /// Why the last [load] failed; older data is kept.
  String? get error => _error;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    _error = null;
    _notify();
    try {
      // Both at once; the first failure is the one reported
      final results = await auth.authorized(
        (token) => Future.wait<Object>([api.summary(token), api.badges(token)]),
      );
      _summary = results[0] as ProfileSummary;
      _badges = results[1] as BadgeCollection;
    } on AuthException catch (error) {
      _error = error.message;
    } finally {
      _loading = false;
      _notify();
    }
  }

  Future<void> save({
    required String firstName,
    required String lastName,
    required String email,
    required String bio,
  }) async {
    await auth.updateUser(
      await auth.authorized(
        (token) => api.update(
          token,
          firstName: firstName,
          lastName: lastName,
          email: email,
          bio: bio,
        ),
      ),
    );
  }

  Future<void> uploadAvatar(Uint8List png) async {
    await auth.updateUser(
      await auth.authorized((token) => api.uploadAvatar(token, png)),
    );
  }

  Future<void> removeAvatar() async {
    await auth.authorized(api.removeAvatar);
    final user = auth.user;
    if (user == null) return;
    await auth.updateUser(
      AppUser.fromJson({...user.toJson(), 'avatar_url': ''}),
    );
  }

  /// Returns the badge that was featured before, so the change can be undone.
  Future<int?> setFeatured(int? earnedBadgeId) async {
    final previous = _badges?.featuredId;
    await auth.authorized(
      (token) => api.setFeaturedBadge(token, earnedBadgeId),
    );
    _badges = _badges?.withFeatured(earnedBadgeId);
    _notify();
    return previous;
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
