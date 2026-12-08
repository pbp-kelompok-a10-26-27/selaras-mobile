import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../models/article.dart';
import '../state/reader_progress.dart';
import '../widgets/article_card.dart';

class ArticleDetailScreen extends StatefulWidget {
  final String slug;
  final ArticleApi api;
  final ReaderProgress progress;

  const ArticleDetailScreen({
    super.key,
    required this.slug,
    required this.api,
    required this.progress,
  });

  static void open(
    BuildContext context, {
    required String slug,
    required ArticleApi api,
    required ReaderProgress progress,
  }) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ArticleDetailScreen(slug: slug, api: api, progress: progress),
      ),
    );
  }

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  String? _token;
  bool _initialized = false;
  int _request = 0;
  ArticleDetail? _article;
  String? _error;
  String? _markError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    final token = auth.isSignedIn ? auth.token : null;
    if (_initialized && token == _token) return;
    _initialized = true;
    _token = token;
    unawaited(_load());
  }

  Future<void> _load() async {
    final request = ++_request;
    final auth = AuthScope.of(context);
    final token = _token;
    setState(() {
      _article = null;
      _error = null;
      _markError = null;
    });
    try {
      final article = await widget.api.fetchDetail(widget.slug, token: token);
      if (mounted && request == _request && auth.token == token) {
        setState(() => _article = article);
      }
    } on ArticleApiException catch (error) {
      if (mounted && request == _request && auth.token == token) {
        setState(() => _error = error.message);
        await widget.progress.handleUnauthorized(error, token);
      }
    }
  }

  Future<void> _finish(ArticleDetail article) async {
    final auth = AuthScope.of(context);
    if (!auth.isSignedIn) {
      await Navigator.of(context).pushNamed(AppRoutes.login);
      return;
    }
    if (_token != auth.token) return;

    setState(() => _markError = null);
    try {
      final saved = await widget.progress.markFinished(article);
      if (saved && mounted && ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Artikel ditandai sudah dibaca.')),
        );
      }
    } on ArticleApiException catch (error) {
      if (mounted && identical(_article, article)) {
        setState(() => _markError = error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final article = _article;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail artikel')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: switch ((article, error)) {
              (final ArticleDetail article, _) => ListenableBuilder(
                listenable: widget.progress,
                builder: (_, _) => _reader(context, article),
              ),
              (_, final String error) => ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(24),
                children: [
                  Text(error, textAlign: TextAlign.center),
                  TextButton(onPressed: _load, child: const Text('Coba lagi')),
                ],
              ),
              _ => const CircularProgressIndicator(
                semanticsLabel: 'Memuat artikel',
              ),
            },
          ),
        ),
      ),
    );
  }

  Widget _reader(BuildContext context, ArticleDetail article) {
    final theme = Theme.of(context);
    final publishedAt = article.publishedAt;
    final metadata = [
      if (article.authorName.isNotEmpty) article.authorName,
      if (publishedAt != null)
        MaterialLocalizations.of(context)
            .formatMediumDate(publishedAt.toLocal()),
      '${article.readingMinutes} menit baca',
    ];
    final progress = widget.progress;
    final read = progress.isRead(article);
    final marking = progress.isMarking(article.slug);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text(
          article.category.name,
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppColors.secondary500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          article.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          metadata.join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ArticleCover(url: article.imageUrl),
        ),
        if (article.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final tag in article.tags)
                Chip(label: Text(tag.name, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ],
        const SizedBox(height: 20),
        SelectableText(
          article.content,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.65),
        ),
        const SizedBox(height: 24),
        if (_token == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              AuthScope.of(context).notice ??
                  'Masuk untuk menyimpan status bacaan.',
            ),
          ),
        if (_markError case final String error)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        FilledButton(
          onPressed: read || marking ? null : () => unawaited(_finish(article)),
          child: Text(
            read
                ? 'Sudah dibaca'
                : (marking ? 'Menyimpan…' : 'Selesai membaca'),
            textAlign: TextAlign.center,
          ),
        ),
        if (article.relatedArticles.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Artikel terkait', style: theme.textTheme.titleLarge),
          for (final related in article.relatedArticles)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ArticleCard(
                article: related,
                isRead: progress.isRead(related),
                onTap: () => ArticleDetailScreen.open(
                  context,
                  slug: related.slug,
                  api: widget.api,
                  progress: progress,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
