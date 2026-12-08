import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/article.dart';

class ArticleCard extends StatelessWidget {
  final Article article;

  const ArticleCard({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = article.imageUrl;
    final publishedAt = article.publishedAt;
    final metadata = [
      if (article.authorName.isNotEmpty) article.authorName,
      if (publishedAt != null)
        MaterialLocalizations.of(context)
            .formatMediumDate(publishedAt.toLocal()),
    ];

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 2,
            child: imageUrl == null
                ? const _CoverPlaceholder()
                : Image.network(
                    imageUrl.toString(),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const _CoverPlaceholder(),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.category.name,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.secondary500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (article.summary.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    article.summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (metadata.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    metadata.join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.primary200,
      child: Center(
        child: Icon(Icons.menu_book_outlined, color: AppColors.secondary500),
      ),
    );
  }
}
