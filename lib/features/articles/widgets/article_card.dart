import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/article.dart';

class ArticleCard extends StatelessWidget {
  final Article article;

  final bool isRead;
  final VoidCallback onTap;

  const ArticleCard({
    super.key,
    required this.article,
    required this.isRead,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArticleCover(url: article.imageUrl),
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
                  if (isRead) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Sudah dibaca',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.secondary500,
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
      ),
    );
  }
}

class ArticleCover extends StatelessWidget {
  final Uri? url;

  const ArticleCover({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(
      color: AppColors.primary200,
      child: Center(
        child: Icon(Icons.menu_book_outlined, color: AppColors.secondary500),
      ),
    );

    return AspectRatio(
      aspectRatio: 2,
      child: url == null
          ? fallback
          : Image.network(
              url.toString(),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
