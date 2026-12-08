import 'package:flutter/material.dart';

import '../data/article_api.dart';
import '../models/article.dart';
import '../state/reader_progress.dart';
import '../widgets/article_admin_list.dart';
import '../widgets/article_card.dart';
import 'article_detail_screen.dart';

class ArticleReviewScreen extends StatelessWidget {
  final ArticleApi api;
  final ReaderProgress progress;
  final VoidCallback onChanged;

  const ArticleReviewScreen({
    super.key,
    required this.api,
    required this.progress,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => ArticleAdminList<Article>(
    title: 'Review artikel',
    emptyMessage: 'Tidak ada artikel yang menunggu review.',
    fetch: (token) => api.fetchReviewQueue(token: token),
    itemBuilder: (context, article, reload) => ArticleCard(
      article: article,
      isRead: false,
      pendingReview: true,
      onTap: () async {
        if (articleAdminToken(context) == null) return;
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ArticleDetailScreen(
              slug: article.slug,
              api: api,
              progress: progress,
              review: true,
            ),
          ),
        );
        if (changed == true && context.mounted) {
          onChanged();
          await reload();
        }
      },
    ),
  );
}
