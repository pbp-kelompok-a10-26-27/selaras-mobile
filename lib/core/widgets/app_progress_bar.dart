import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'motion.dart';

/// A rounded progress bar that fills smoothly and reads out its percentage.
class AppProgressBar extends StatelessWidget {
  /// From 0 to 1.
  final double value;

  /// What is being measured, for screen readers.
  final String label;

  const AppProgressBar({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);

    return Semantics(
      container: true,
      label: label,
      value: '${(target * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target),
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, fill, _) => LinearProgressIndicator(
            value: fill,
            minHeight: 8,
            backgroundColor: AppColors.neutral400,
            color: AppColors.secondary500,
            semanticsLabel: '',
            semanticsValue: '',
          ),
        ),
      ),
    );
  }
}
