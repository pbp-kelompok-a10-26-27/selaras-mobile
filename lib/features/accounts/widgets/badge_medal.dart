import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/badge_collection.dart';
import 'profile_icons.dart';

/// A round medal in the badge's tone; grey while it is still locked.
class BadgeMedal extends StatelessWidget {
  final BadgeInfo badge;
  final double size;
  final bool locked;

  const BadgeMedal({
    super.key,
    required this.badge,
    this.size = 52,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground) = locked
        ? (AppColors.neutral400, AppColors.neutral800)
        : switch (badge.tone) {
            'secondary' => (AppColors.secondary500, AppColors.neutral50),
            'tertiary' => (AppColors.tertiary300, AppColors.tertiary900),
            'gold' => (AppColors.orange, AppColors.secondary900),
            _ => (AppColors.primary300, AppColors.secondary900),
          };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.neutral50, width: 3),
      ),
      child: Icon(
        profileIcon(badge.icon),
        size: size * 0.46,
        color: foreground,
      ),
    );
  }
}
