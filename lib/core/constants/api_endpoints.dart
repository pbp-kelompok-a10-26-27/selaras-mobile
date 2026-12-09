import 'package:flutter/foundation.dart';

/// Django REST Framework API endpoints for the SELARAS backend.
/// Corresponds to backend routing defined in selaras-web (config/urls.py).
class ApiEndpoints {
  // Base URLs for development and deployment environments
  static const String localBaseUrl = "http://127.0.0.1:8000";
  static const String androidEmulatorBaseUrl = "http://10.0.2.2:8000";
  static const String productionBaseUrl =
      "https://steven-dyanizha-selaras-web.pws.cs.ui.ac.id";

  /// Override at build time, e.g.
  /// `flutter run --dart-define=API_BASE_URL=https://example.com`
  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Active base URL. Defaults to the local Django server (the emulator's alias
  /// for the host machine on Android, localhost elsewhere) until the DRF API is
  /// deployed to production.
  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return androidEmulatorBaseUrl;
    }
    return localBaseUrl;
  }

  static String get _v1 => "$baseUrl/api/v1";

  // User dashboard (home) and admin dashboard
  static String get dashboard => "$_v1/dashboard/";
  static String get home => "${dashboard}home/";
  static String get search => "${dashboard}search/";
  static String get trending => "${dashboard}trending/";

  // Module Endpoints (DRF v1 API)
  static String get articles => "$_v1/articles/";
  static String get challenges => "$_v1/challenges/";
  static String challengeDetail(String slug) =>
      "$_v1/challenges/${Uri.encodeComponent(slug)}/";
  static String challengeJoin(String slug) =>
      "$_v1/challenges/${Uri.encodeComponent(slug)}/join/";
  static String challengeLeave(String slug) =>
      "$_v1/challenges/${Uri.encodeComponent(slug)}/leave/";
  static String challengeProgress(String slug) =>
      "$_v1/challenges/${Uri.encodeComponent(slug)}/progress/";
  static String challengeTodos(String slug) =>
      "$_v1/challenges/${Uri.encodeComponent(slug)}/todos/";
  static String challengeTodo(String slug, int id) =>
      "$_v1/challenges/${Uri.encodeComponent(slug)}/todos/$id/";
  static String get myTodos => "$_v1/challenges/my-todos/";
  static String get challengeHistory => "$_v1/challenges/history/";
  static String get challengeFeaturedBadge => "$_v1/challenges/badges/feature/";
  static String get challengeCommunityGoals =>
      "$_v1/challenges/community-goals/";
  static String get challengeWeather => "$_v1/challenges/weather/";
  static String get donations => "$_v1/donations/";
  static String get donationCampaigns => "$_v1/donations/campaigns/";
  static String get feeds => "$_v1/feed/";
  static String get feedPosts => "${feeds}posts/";
  static String feedPost(String id) => "$feedPosts${Uri.encodeComponent(id)}/";
  static String feedPostLike(String id) => "${feedPost(id)}like/";
  static String feedPostComments(String id) => "${feedPost(id)}comments/";
  static String get helpdeskTickets => "$_v1/helpdesk/tickets/";
  static String get ticketStats => "${helpdeskTickets}stats/";
  static String ticket(String id) => "$helpdeskTickets$id/";
  static String ticketMessages(String id) => "${ticket(id)}messages/";

  // Token-protected modules (answer 401 without an `Authorization: Token` header)
  static String get accountProfile => "$_v1/accounts/me/";
  static String get notifications => "$_v1/notifications/";
  static String get unreadCount => "${notifications}unread-count/";
  static String get readAllNotifications => "${notifications}read-all/";
  static String readNotification(String id) => "$notifications$id/read/";

  // Authentication endpoints (DRF, token based)
  static String get login => "$_v1/accounts/login/";
  static String get register => "$_v1/accounts/register/";
  static String get logout => "$_v1/accounts/logout/";
  static String get passwordChange => "$_v1/accounts/password/change/";
  static String get passwordReset => "$_v1/accounts/password/reset/";

  // Profile endpoints (token required)
  static String get profileSummary => "$_v1/accounts/me/summary/";
  static String get avatar => "$_v1/accounts/me/avatar/";
  static String get personalization => "$_v1/accounts/me/personalization/";
  static String get personalizationOptions =>
      "$_v1/accounts/personalization/options/";
  static String get badges => "$_v1/accounts/me/badges/";
  static String get featuredBadge => "$_v1/accounts/me/badges/featured/";
}
