import '../../../core/navigation/route_names.dart';

/// Where in the app a notification leads.
class NotificationTarget {
  final String route;
  final String label;

  const NotificationTarget(this.route, this.label);
}

/// Translates the website path of a notification into a page of the app, or
/// `null` when there is none. Anything that is not a plain path is ignored.
NotificationTarget? notificationTarget(String url) {
  if (!url.startsWith('/') || url.startsWith('//') || url.startsWith('/\\')) {
    return null;
  }
  final uri = Uri.tryParse(url);
  if (uri == null || uri.pathSegments.isEmpty) return null;
  return switch (uri.pathSegments.first) {
    'feed' => const NotificationTarget(AppRoutes.feed, 'Buka Feed'),
    'accounts' when uri.fragment == 'badges' => const NotificationTarget(
      AppRoutes.badges,
      'Lihat lencana',
    ),
    'accounts' => const NotificationTarget(AppRoutes.accounts, 'Buka akun'),
    'challenges' => const NotificationTarget(
      AppRoutes.challenges,
      'Buka Challenge',
    ),
    'donations' => const NotificationTarget(AppRoutes.donations, 'Buka Donasi'),
    'articles' => const NotificationTarget(AppRoutes.articles, 'Buka Artikel'),
    'helpdesk' => const NotificationTarget(AppRoutes.helpdesk, 'Buka Bantuan'),
    _ => null,
  };
}
