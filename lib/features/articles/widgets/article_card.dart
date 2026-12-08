import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/article.dart';
import 'article_theme.dart';

class ArticleCard extends StatelessWidget {
  final Article article;
  final bool isRead;
  final bool pendingReview;
  final VoidCallback onTap;

  const ArticleCard({
    super.key,
    required this.article,
    required this.isRead,
    required this.onTap,
    this.pendingReview = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.textMuted,
    );
    final publishedAt = article.publishedAt;
    final minutes = switch (article) {
      ArticleDetail(:final readingMinutes) => readingMinutes,
      _ => null,
    };

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArticleCover(url: article.imageUrl, tone: article.id % 4),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ArticlePill(label: article.category.name, accent: true),
                      if (publishedAt != null)
                        Text(formatArticleDate(publishedAt), style: muted),
                      if (minutes != null)
                        Text('$minutes menit baca', style: muted),
                      if (pendingReview)
                        const ArticlePill(
                          label: 'Menunggu review',
                          icon: Icons.hourglass_empty,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(article.title, style: articleHeading(22)),
                  if (article.summary.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      article.summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (article.tags.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        for (final tag in article.tags.take(3))
                          ArticlePill(label: '#${tag.name}'),
                      ],
                    ),
                  ],
                  if (article.authorName.isNotEmpty || isRead) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        if (article.authorName.isNotEmpty)
                          Text(article.authorName, style: muted),
                        if (isRead)
                          Text(
                            'Sudah dibaca',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.secondary700,
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      foregroundColor: AppColors.secondary700,
                    ),
                    onPressed: onTap,
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward, size: 17),
                    label: Text(
                      pendingReview ? 'Baca untuk review' : 'Baca cerita',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ArticleCover extends StatelessWidget {
  final Uri? url;
  final int tone;
  final double? maxHeight;

  const ArticleCover({
    super.key,
    required this.url,
    this.tone = 0,
    this.maxHeight,
  });

  @override
  Widget build(BuildContext context) {
    final (start, end, icon) = switch (tone) {
      1 => (
        AppColors.tertiary300,
        AppColors.tertiary100,
        Icons.local_florist_outlined,
      ),
      2 => (
        const Color(0xFFCEE5F2),
        const Color(0xFFEEF7FB),
        Icons.water_drop_outlined,
      ),
      3 => (
        AppColors.secondary200,
        AppColors.secondary50,
        Icons.recycling_outlined,
      ),
      _ => (AppColors.primary200, AppColors.primary50, Icons.spa_outlined),
    };
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ArticleRings(color: AppColors.secondary300),
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.neutral50.withValues(alpha: .85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.neutral50),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(icon, size: 28, color: AppColors.secondary700),
              ),
            ),
          ),
        ],
      ),
    );

    final image = url == null
        ? fallback
        : Image.network(
            url.toString(),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => fallback,
          );
    final heightLimit = maxHeight;
    return heightLimit == null
        ? AspectRatio(aspectRatio: 16 / 9, child: image)
        : LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: (constraints.maxWidth * 9 / 16).clamp(0.0, heightLimit),
              child: image,
            ),
          );
  }
}
