import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Rounded horizontal progress indicator matching SELARAS web progress bars.
class ChallengeProgressBar extends StatelessWidget {
  final int percent;
  final double height;
  final String? semanticsLabel;

  const ChallengeProgressBar({
    super.key,
    required this.percent,
    this.height = 8,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = percent.clamp(0, 100);
    final fillColor = clamped >= 100
        ? AppColors.secondary700
        : AppColors.primary600;

    return Semantics(
      label: semanticsLabel,
      value: '$clamped%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: clamped / 100.0,
          minHeight: height,
          backgroundColor: AppColors.primary200,
          valueColor: AlwaysStoppedAnimation<Color>(fillColor),
        ),
      ),
    );
  }
}
