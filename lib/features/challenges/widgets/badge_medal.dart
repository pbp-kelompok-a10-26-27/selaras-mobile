import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../models/challenge_badge.dart';
import '../utils/challenge_formatters.dart';

/// Visual medal representation of a [ChallengeBadge], matching the web tones.
class BadgeMedal extends StatelessWidget {
  final ChallengeBadge badge;
  final double size;
  final bool locked;

  const BadgeMedal({
    super.key,
    required this.badge,
    this.size = 48,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = ChallengeFormatters.badgePalette(badge.tone);
    final background = locked ? AppColors.neutral300 : palette.background;
    final border = locked ? AppColors.neutral400 : palette.border;
    final foreground = locked ? AppColors.neutral700 : palette.foreground;
    final iconSize = (size * 0.45).clamp(14.0, 32.0);

    return Semantics(
      label: locked
          ? 'Lencana ${badge.name} (terkunci)'
          : 'Lencana ${badge.name}',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(size * 0.3),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Icon(
              ChallengeFormatters.lucideIcon(badge.icon),
              size: iconSize,
              color: foreground,
            ),
          ),
          if (locked)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.neutral50,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.neutral400),
                ),
                child: const Icon(
                  LucideIcons.lock,
                  size: 11,
                  color: AppColors.neutral800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
