import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import 'article_theme.dart';

class ArticleCatalogHero extends StatelessWidget {
  final Widget? actions;

  const ArticleCatalogHero({super.key, this.actions});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ArticlePill(
            label: 'Ruang belajar · Artikel & edukasi',
            icon: Icons.menu_book_outlined,
            accent: true,
          ),
          const SizedBox(height: 10),
          Text(
            'Belajar dari yang tumbuh.',
            style: articleHeading(wide ? 54 : 34),
          ),
          const SizedBox(height: 12),
          Text(
            'Cerita, pengetahuan, dan langkah kecil untuk hidup lebih selaras dengan bumi. '
            'Temukan inspirasi yang dekat dengan keseharianmu.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
              height: 1.55,
              fontSize: wide ? 17 : 14,
            ),
          ),
        ],
      );
      final quote = ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: const BoxDecoration(color: AppColors.secondary900),
          child: Stack(
            children: [
              const Positioned.fill(
                child: ArticleRings(color: AppColors.secondary300),
              ),
              Padding(
                padding: EdgeInsets.all(wide ? 24 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Perubahan besar sering bermula dari satu hal kecil.',
                      style: articleHeading(
                        wide ? 25 : 21,
                        color: AppColors.neutral50,
                      ),
                    ),
                    if (actions != null) ...[
                      const SizedBox(height: 12),
                      actions!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.tertiary100,
              AppColors.neutral50,
              AppColors.primary50,
            ],
          ),
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.all(wide ? 24 : 12),
          child: wide
              ? Row(
                  children: [
                    Expanded(flex: 6, child: text),
                    const SizedBox(width: 28),
                    Expanded(flex: 4, child: quote),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [text, const SizedBox(height: 10), quote],
                ),
        ),
      );
    },
  );
}
