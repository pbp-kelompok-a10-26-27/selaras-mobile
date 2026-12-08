import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';

/// Article surfaces use the palette, pills and display typography of the web templates.
class ArticleTheme extends StatelessWidget {
  final WidgetBuilder builder;

  const ArticleTheme({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.neutral400),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: AppColors.neutral50,
        colorScheme: theme.colorScheme.copyWith(
          primary: AppColors.secondary700,
          onPrimary: AppColors.neutral50,
          primaryContainer: AppColors.primary200,
          onPrimaryContainer: AppColors.primary900,
          secondary: AppColors.secondary700,
          secondaryContainer: AppColors.secondary100,
          onSecondaryContainer: AppColors.secondary900,
          surface: AppColors.neutral50,
          surfaceContainerHighest: AppColors.primary100,
          onSurface: AppColors.foreground,
          outline: AppColors.neutral500,
          error: AppColors.tertiary900,
          errorContainer: AppColors.tertiary200,
        ),
        appBarTheme: theme.appBarTheme.copyWith(
          backgroundColor: AppColors.neutral50,
          foregroundColor: AppColors.secondary900,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: articleHeading(24),
        ),
        cardTheme: theme.cardTheme.copyWith(
          color: AppColors.neutral50,
          surfaceTintColor: Colors.transparent,
          elevation: 1,
          shadowColor: AppColors.secondary900.withValues(alpha: .12),
          shape: border,
        ),
        chipTheme: theme.chipTheme.copyWith(
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.neutral400),
          backgroundColor: AppColors.neutral50,
          selectedColor: AppColors.primary200,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.secondary700,
            foregroundColor: AppColors.neutral50,
            shape: buttonShape,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.secondary700,
            side: const BorderSide(color: AppColors.neutral400),
            shape: buttonShape,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.neutral50,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.neutral400),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary600, width: 2),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.neutral50,
          shape: border,
        ),
      ),
      child: Builder(builder: builder),
    );
  }
}

String formatArticleDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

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
