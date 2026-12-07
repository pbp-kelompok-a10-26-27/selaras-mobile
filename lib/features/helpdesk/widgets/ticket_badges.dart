import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../models/ticket.dart';

/// How each status and priority looks. Every one has its own icon and name, so
/// colour is never the only clue.
extension TicketStatusLook on TicketStatus {
  IconData get icon => switch (this) {
    TicketStatus.open => LucideIcons.circleDot,
    TicketStatus.inProgress => LucideIcons.loader,
    TicketStatus.resolved => LucideIcons.circleCheck,
    TicketStatus.closed => LucideIcons.lock,
  };

  Color get tint => switch (this) {
    TicketStatus.open => Color.alphaBlend(
      AppColors.orange.withValues(alpha: 0.2),
      AppColors.neutral50,
    ),
    TicketStatus.inProgress => AppColors.tertiary200,
    TicketStatus.resolved => AppColors.primary200,
    TicketStatus.closed => AppColors.neutral400,
  };
}

extension TicketPriorityLook on TicketPriority {
  IconData get icon => switch (this) {
    TicketPriority.low => LucideIcons.arrowDown,
    TicketPriority.normal => LucideIcons.equal,
    TicketPriority.high => LucideIcons.arrowUp,
  };

  Color get tint => switch (this) {
    TicketPriority.low => AppColors.primary100,
    TicketPriority.normal => AppColors.secondary100,
    TicketPriority.high => AppColors.tertiary300,
  };
}

/// A small rounded label with an icon.
class TicketPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;

  TicketPill.status(TicketStatus status, {super.key})
    : icon = status.icon,
      label = status.label,
      tint = status.tint;

  TicketPill.priority(TicketPriority priority, {super.key})
    : icon = priority.icon,
      label = priority.label,
      tint = priority.tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: ShapeDecoration(color: tint, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.secondary900),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
