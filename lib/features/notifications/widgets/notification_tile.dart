import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/motion.dart';
import '../models/app_notification.dart';
import 'notification_avatar.dart';

/// One row of the inbox. Tap to read, swipe left or hold to mark as read.
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onOpen;
  final VoidCallback onMarkRead;

  /// Shown beside the list on wide screens.
  final bool selected;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.onOpen,
    required this.onMarkRead,
    this.selected = false,
  });

  Future<void> _menu(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final choice = await showOptionSheet<String>(
      context,
      title: notification.kindLabel,
      options: [
        const SheetOption(
          value: 'open',
          label: 'Lihat detail',
          icon: LucideIcons.eye,
        ),
        if (!notification.isRead)
          const SheetOption(
            value: 'read',
            label: 'Tandai dibaca',
            icon: LucideIcons.check,
          ),
      ],
    );
    if (choice == 'open') onOpen();
    if (choice == 'read') onMarkRead();
  }

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final radius = BorderRadius.circular(18);

    final row = AnimatedContainer(
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: unread ? AppColors.primary200 : AppColors.neutral50,
        borderRadius: radius,
        border: Border.all(
          color: selected
              ? AppColors.secondary600
              : unread
              ? AppColors.primary200
              : AppColors.neutral400,
          width: selected ? 2 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onOpen,
          onLongPress: () => _menu(context),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NotificationAvatar(notification: notification),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: TextStyle(
                          height: 1.35,
                          fontWeight: unread
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: AppColors.secondary900,
                        ),
                      ),
                      if (notification.message.isNotEmpty)
                        Text(
                          notification.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: AppColors.neutral900,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        relativeTime(notification.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.neutral900,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unread)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 6),
                    child: Semantics(
                      label: 'Belum dibaca',
                      child: const SizedBox.square(
                        dimension: 10,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.secondary600,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      selected: selected,
      customSemanticsActions: {
        if (unread)
          const CustomSemanticsAction(label: 'Tandai dibaca'): onMarkRead,
      },
      child: Dismissible(
        key: ValueKey('swipe-${notification.id}'),
        direction: unread ? DismissDirection.endToStart : DismissDirection.none,
        // The row stays: it only changes to read
        confirmDismiss: (_) async {
          HapticFeedback.mediumImpact();
          onMarkRead();
          return false;
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.secondary700,
            borderRadius: radius,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.checkCheck, color: AppColors.neutral50),
              SizedBox(width: 8),
              Text(
                'Dibaca',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral50,
                ),
              ),
            ],
          ),
        ),
        child: row,
      ),
    );
  }
}
