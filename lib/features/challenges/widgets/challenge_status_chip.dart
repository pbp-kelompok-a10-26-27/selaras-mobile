import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../models/challenge.dart';

/// Status pill showing whether a challenge is active, upcoming, or ended.
class ChallengeStatusChip extends StatelessWidget {
  final ChallengeStatus status;

  const ChallengeStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (
      Color background,
      Color border,
      Color foreground,
      IconData icon,
    ) = switch (status) {
      ChallengeStatus.active => (
        AppColors.primary100,
        AppColors.primary300,
        AppColors.secondary900,
        LucideIcons.flame,
      ),
      ChallengeStatus.upcoming => (
        const Color(0xFFFFF7ED),
        const Color(0xFFFDBA74),
        const Color(0xFF9A3412),
        LucideIcons.calendarClock,
      ),
      ChallengeStatus.ended => (
        AppColors.neutral300,
        AppColors.neutral400,
        AppColors.neutral900,
        LucideIcons.award,
      ),
      ChallengeStatus.draft => (
        AppColors.neutral300,
        AppColors.neutral400,
        AppColors.neutral800,
        LucideIcons.filePen,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill for challenge metadata (duration, goal type, joined state).
class ChallengeMetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;

  const ChallengeMetaPill({
    super.key,
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = highlighted
        ? AppColors.secondary700
        : AppColors.primary50;
    final border = highlighted ? AppColors.secondary700 : AppColors.neutral400;
    final foreground = highlighted
        ? AppColors.neutral50
        : AppColors.secondary900;
    final iconColor = highlighted
        ? AppColors.primary300
        : AppColors.secondary600;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
