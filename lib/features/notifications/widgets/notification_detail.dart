import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../accounts/utils/dates.dart';
import '../models/app_notification.dart';
import '../utils/notification_target.dart';
import 'notification_avatar.dart';

/// A whole notification, with the way to what it is about.
class NotificationDetail extends StatelessWidget {
  final AppNotification notification;
  final ValueChanged<NotificationTarget> onOpen;

  const NotificationDetail({
    super.key,
    required this.notification,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final target = notificationTarget(notification.url);
    final actor = notification.actorName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: NotificationAvatar(notification: notification, size: 64)),
        const SizedBox(height: 14),
        Text(
          notification.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.secondary900,
          ),
        ),
        if (notification.message.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.neutralSurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              notification.message,
              style: const TextStyle(
                height: 1.5,
                color: AppColors.secondary900,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            if (actor != null) Text('Dari $actor', style: _meta),
            Text(
              '${formatDate(notification.createdAt)} · '
              '${clockTime(notification.createdAt)}',
              style: _meta,
            ),
          ],
        ),
        if (target != null) ...[
          const SizedBox(height: 18),
          AppButton(
            label: target.label,
            iconRight: LucideIcons.arrowRight,
            onPressed: () => onOpen(target),
          ),
        ],
      ],
    );
  }

  static const TextStyle _meta = TextStyle(
    fontSize: 12.5,
    color: AppColors.neutral900,
  );
}
