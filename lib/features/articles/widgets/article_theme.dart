import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/utils/dates.dart';

String formatArticleDate(DateTime date) => shortDate(date.toLocal());

TextStyle articleHeading(double size, {Color color = AppColors.foreground}) =>
    AppFonts.heading.copyWith(
      fontSize: size,
      color: color,
      fontFamilyFallback: const [
        'Georgia',
        'Noto Serif',
        'serif',
        AppFonts.sans,
      ],
    );

class ArticlePill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool accent;

  const ArticlePill({
    super.key,
    required this.label,
    this.icon,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      color: accent ? AppColors.primary100 : AppColors.neutral50,
      border: Border.all(
        color: accent ? AppColors.primary300 : AppColors.neutral400,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon case final IconData symbol) ...[
          Icon(symbol, size: 15, color: AppColors.secondary700),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppColors.secondary900),
          ),
        ),
      ],
    ),
  );
}

class ArticleRings extends StatelessWidget {
  final Color color;

  const ArticleRings({super.key, required this.color});

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: CustomPaint(painter: _ArticleRingsPainter(color)));
}

class _ArticleRingsPainter extends CustomPainter {
  final Color color;

  const _ArticleRingsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .89, size.height * .1);
    final paint = Paint()
      ..color = color.withValues(alpha: .30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, size.height * .42, paint);
    canvas.drawCircle(center, size.height * .66, paint);
  }

  @override
  bool shouldRepaint(_ArticleRingsPainter oldDelegate) =>
      color != oldDelegate.color;
}
