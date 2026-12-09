import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/utils/dates.dart' as dates;
import '../../../core/utils/rupiah.dart' as money;
import '../../../core/utils/rupiah.dart' show groupThousands;
import '../models/challenge.dart';
import '../models/challenge_badge.dart';

/// Visual palette for a [ChallengeBadge] medal.
class BadgeTonePalette {
  final Color background;
  final Color border;
  final Color foreground;

  const BadgeTonePalette({
    required this.background,
    required this.border,
    required this.foreground,
  });
}

/// Formatting and visual mapping helpers for the Challenges module.
class ChallengeFormatters {
  /// Formats an integer with Indonesian dot thousand separators, e.g. `150.000`.
  static String number(int value) => groupThousands(value);

  /// Formats an integer amount as Indonesian Rupiah, e.g. `Rp 50.000`.
  static String rupiah(int amount) => money.rupiah(amount);

  /// Formats a date like `5 Des 2026`.
  static String shortDate(DateTime date) => dates.shortDate(date.toLocal());

  /// Formats a date like `Sabtu, 5 Desember 2026`.
  static String fullDateWithWeekday(DateTime date) =>
      dates.dateWithWeekday(date.toLocal());

  /// Formats a date range like `1 Des 2026 – 14 Des 2026`.
  static String dateRange(DateTime start, DateTime end) =>
      '${shortDate(start)} – ${shortDate(end)}';

  /// Formats a progress value with its unit (`Rp 50.000` or `3 artikel`).
  static String progressValue(
    int value, {
    required bool isMoney,
    String unit = '',
  }) {
    if (isMoney) return rupiah(value);
    if (unit.isEmpty) return number(value);
    return '${number(value)} $unit';
  }

  /// Maps Lucide icon slugs from `selaras-web` (`Badge.ICON_CHOICES`,
  /// `Challenge.goal_icon`, and `weather.py`) to [LucideIcons].
  static IconData lucideIcon(String name) {
    return switch (name.trim().toLowerCase()) {
      'award' => LucideIcons.award,
      'medal' => LucideIcons.medal,
      'trophy' => LucideIcons.trophy,
      'crown' => LucideIcons.crown,
      'gem' => LucideIcons.gem,
      'star' => LucideIcons.star,
      'sparkles' => LucideIcons.sparkles,
      'flame' => LucideIcons.flame,
      'zap' => LucideIcons.zap,
      'leaf' => LucideIcons.leaf,
      'sprout' => LucideIcons.sprout,
      'trees' => LucideIcons.trees,
      'recycle' => LucideIcons.recycle,
      'droplets' => LucideIcons.droplets,
      'sun' => LucideIcons.sun,
      'cloud-sun' => LucideIcons.cloudSun,
      'cloud' => LucideIcons.cloud,
      'cloud-rain' => LucideIcons.cloudRain,
      'cloud-lightning' => LucideIcons.cloudLightning,
      'bike' => LucideIcons.bike,
      'mountain' => LucideIcons.mountain,
      'book-open' => LucideIcons.bookOpen,
      'hand-heart' => LucideIcons.handHeart,
      'heart' => LucideIcons.heart,
      'message-circle' => LucideIcons.messageCircle,
      'shield-check' => LucideIcons.shieldCheck,
      'calendar-check' => LucideIcons.calendarCheck,
      'image-plus' => LucideIcons.imagePlus,
      'target' => LucideIcons.target,
      _ => LucideIcons.award,
    };
  }

  /// Returns visual colors for a [BadgeTone].
  /// Gold tokens are kept local to Challenges until shared in [AppColors].
  static BadgeTonePalette badgePalette(BadgeTone tone) {
    return switch (tone) {
      BadgeTone.primary => const BadgeTonePalette(
        background: AppColors.primary100,
        border: AppColors.primary300,
        foreground: AppColors.primary800,
      ),
      BadgeTone.secondary => const BadgeTonePalette(
        background: AppColors.secondary100,
        border: AppColors.secondary300,
        foreground: AppColors.secondary800,
      ),
      BadgeTone.tertiary => const BadgeTonePalette(
        background: AppColors.tertiary200,
        border: AppColors.tertiary400,
        foreground: AppColors.tertiary900,
      ),
      BadgeTone.gold => const BadgeTonePalette(
        background: AppColors.goldSurface,
        border: AppColors.gold,
        foreground: AppColors.goldText,
      ),
    };
  }

  /// Target mobile route for auto-tracked goal types.
  static String? actionRouteForGoal(ChallengeGoalType goalType) {
    return switch (goalType) {
      ChallengeGoalType.checkIn => null,
      ChallengeGoalType.articlesRead => AppRoutes.articles,
      ChallengeGoalType.donationAmount => AppRoutes.donations,
      ChallengeGoalType.postsCreated ||
      ChallengeGoalType.likesReceived ||
      ChallengeGoalType.commentsWritten => AppRoutes.feed,
    };
  }

  /// Default Indonesian CTA label mirroring `apps.challenges.metrics.ACTION_URLS`.
  static String actionLabelForGoal(ChallengeGoalType goalType) {
    return switch (goalType) {
      ChallengeGoalType.checkIn => 'Catat progres hari ini',
      ChallengeGoalType.articlesRead => 'Baca artikel',
      ChallengeGoalType.donationAmount => 'Donasi sekarang',
      ChallengeGoalType.postsCreated => 'Bagikan cerita',
      ChallengeGoalType.likesReceived => 'Buka feed',
      ChallengeGoalType.commentsWritten => 'Ikut ngobrol',
    };
  }
}
