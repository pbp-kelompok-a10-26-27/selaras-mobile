enum NotificationFilter { all, unread }

/// One entry of the inbox.
class AppNotification {
  final String id;
  final String kind;
  final String kindLabel;
  final String title;
  final String message;

  /// The website's path for what this is about; may be empty.
  final String url;

  /// A Lucide icon name and a colour family, chosen by the server.
  final String icon;
  final String tone;

  final String? actorName;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.kind,
    required this.kindLabel,
    required this.title,
    required this.message,
    required this.url,
    required this.icon,
    required this.tone,
    required this.actorName,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        kind: json['kind'] as String,
        kindLabel: json['kind_display'] as String? ?? 'Notifikasi',
        title: json['title'] as String,
        message: json['message'] as String? ?? '',
        url: json['url'] as String? ?? '',
        icon: json['icon'] as String? ?? 'bell',
        tone: json['tone'] as String? ?? 'neutral',
        actorName: json['actor_name'] as String?,
        isRead: json['is_read'] as bool,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );

  AppNotification asRead() => AppNotification(
    id: id,
    kind: kind,
    kindLabel: kindLabel,
    title: title,
    message: message,
    url: url,
    icon: icon,
    tone: tone,
    actorName: actorName,
    isRead: true,
    createdAt: createdAt,
  );
}

class NotificationPage {
  final List<AppNotification> items;
  final int total;
  final bool hasMore;

  /// Unread across the whole inbox, not just this page.
  final int unread;

  const NotificationPage({
    required this.items,
    required this.total,
    required this.hasMore,
    required this.unread,
  });

  factory NotificationPage.fromJson(Map<String, dynamic> json) =>
      NotificationPage(
        items: [
          for (final item in json['results'] as List)
            AppNotification.fromJson(item as Map<String, dynamic>),
        ],
        total: json['count'] as int,
        hasMore: json['next'] != null,
        unread: json['unread'] as int,
      );
}
