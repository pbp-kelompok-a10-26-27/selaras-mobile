import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../models/app_notification.dart';

/// The server names icons the way the website does.
IconData notificationIcon(String name) => switch (name) {
  'heart' => LucideIcons.heart,
  'message-circle' => LucideIcons.messageCircle,
  'reply' => LucideIcons.reply,
  'award' => LucideIcons.award,
  'trophy' => LucideIcons.trophy,
  'inbox' => LucideIcons.inbox,
  'badge-check' => LucideIcons.badgeCheck,
  'circle-alert' => LucideIcons.circleAlert,
  'file-pen-line' => LucideIcons.filePenLine,
  'book-open-check' => LucideIcons.bookOpenCheck,
  'shield-alert' => LucideIcons.shieldAlert,
  _ => LucideIcons.bell,
};

/// Background and icon colour of a tone.
(Color, Color) notificationTone(String tone) => switch (tone) {
  'primary' => (AppColors.primary200, AppColors.secondary800),
  'secondary' => (AppColors.secondary200, AppColors.secondary800),
  'tertiary' => (AppColors.tertiary300, AppColors.tertiary900),
  'gold' => (
    Color.alphaBlend(
      AppColors.orange.withValues(alpha: 0.4),
      AppColors.neutral50,
    ),
    AppColors.secondary900,
  ),
  'danger' => (AppColors.tertiary900, AppColors.neutral50),
  _ => (AppColors.neutral400, AppColors.secondary900),
};

/// Who it is from with what they did in the corner, or just what happened.
class NotificationAvatar extends StatelessWidget {
  final AppNotification notification;
  final double size;

  const NotificationAvatar({
    super.key,
    required this.notification,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = notificationTone(notification.tone);
    final icon = notificationIcon(notification.icon);
    final name = notification.actorName?.trim() ?? '';

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: name.isEmpty
            ? CircleAvatar(
                backgroundColor: background,
                child: Icon(icon, size: size * 0.45, color: foreground),
              )
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CircleAvatar(
                      backgroundColor: AppColors.secondary600,
                      child: Text(
                        name
                            .split(RegExp(r'\s+'))
                            .take(2)
                            .map((word) => word.characters.first)
                            .join()
                            .toUpperCase(),
                        // Part of the picture, so it keeps its size
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: size * 0.32,
                          fontWeight: FontWeight.w700,
                          color: AppColors.neutral50,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: size * 0.5,
                      height: size * 0.5,
                      decoration: BoxDecoration(
                        color: background,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.neutral50,
                          width: 2,
                        ),
                      ),
                      child: Icon(icon, size: size * 0.25, color: foreground),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
