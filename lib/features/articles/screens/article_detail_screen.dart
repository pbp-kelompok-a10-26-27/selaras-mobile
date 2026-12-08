import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../models/article.dart';
import '../state/reader_progress.dart';
import '../widgets/article_card.dart';
import '../widgets/article_admin_list.dart';
import '../widgets/article_theme.dart';

class ArticleDetailScreen extends StatefulWidget {
  final String slug;
  final ArticleApi api;
  final ReaderProgress progress;
  final bool review;

  const ArticleDetailScreen({
    super.key,
    required this.slug,
    required this.api,
    required this.progress,
    this.review = false,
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
  final _reviewNote = TextEditingController();
  String? _reviewError;
  bool _reviewing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    final token = widget.review
        ? articleAdminToken(context)
        : (auth.isSignedIn ? auth.token : null);
    if (_initialized && token == _token) return;
    _initialized = true;
    _token = token;
    _reviewNote.clear();
    _reviewError = null;
    if (!widget.review || token != null) unawaited(_load());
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
  void dispose() {
    _reviewNote.dispose();
    super.dispose();
  }

  Future<void> _submitReview(
    BuildContext context,
    ArticleReviewDecision decision,
  ) async {
    if (_reviewing) return;
    final token = articleAdminToken(context);
    if (token == null || token != _token) return;
    final auth = AuthScope.of(context);
    final note = _reviewNote.text.trim();
    final rejected = decision == ArticleReviewDecision.reject;
    if ((rejected && note.isEmpty) || note.runes.length > 1000) {
      setState(
        () => _reviewError = note.isEmpty
            ? 'Catatan wajib diisi jika artikel dikembalikan.'
            : 'Catatan maksimal 1000 karakter.',
      );
      return;
    }

    setState(() {
      _reviewing = true;
      _reviewError = null;
    });
    final action = rejected ? 'Kembalikan' : 'Terbitkan';
    try {
      final confirmed = await confirmArticleAction(
        context,
        '$action artikel?',
        rejected
            ? 'Artikel dikembalikan kepada penulis untuk direvisi.'
            : 'Artikel akan tampil di katalog publik.',
        action,
      );
      if (!confirmed ||
          !context.mounted ||
          articleAdminToken(context) != token) {
        return;
      }
      await widget.api.reviewArticle(
        widget.slug,
        token: token,
        decision: decision,
        note: note,
      );
      if (!context.mounted || articleAdminToken(context) != token) return;
      _closeReview(
        context,
        rejected
            ? 'Artikel dikembalikan untuk revisi.'
            : 'Artikel diterbitkan.',
      );
    } on ArticleApiException catch (error) {
      if (!context.mounted || articleAdminToken(context) != token) return;
      if (error.statusCode == 409) {
        _closeReview(context, error.message);
      } else {
        setState(
          () =>
              _reviewError = error.fieldErrors['review_note'] ?? error.message,
        );
        if (error.statusCode == 401) await auth.expire();
      }
    } finally {
      if (mounted) setState(() => _reviewing = false);
    }
  }

  void _closeReview(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(true);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ArticleTheme(builder: _build);

  Widget _build(BuildContext context) {
    final article = _article;
    final error = _error;
    return PopScope(
      canPop: !_reviewing,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.review ? 'Review artikel' : 'Detail artikel'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: widget.review && _token == null
                  ? const Text('Halaman ini khusus admin.')
                  : switch ((article, error)) {
                      (final ArticleDetail article, _) => ListenableBuilder(
                        listenable: widget.progress,
                        builder: (_, _) => _reader(context, article),
                      ),
                      (_, final String error) => ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(24),
                        children: [
                          Text(error, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                      _ => const CircularProgressIndicator(
                        semanticsLabel: 'Memuat artikel',
                      ),
                    },
            ),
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
      if (publishedAt != null) formatArticleDate(publishedAt),
      '${article.readingMinutes} menit baca',
    ];
    final progress = widget.progress;
    final read = progress.isRead(article);
    final marking = progress.isMarking(article.slug);
    final notice = _token == null ? AuthScope.of(context).notice : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        if (!widget.review && notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(notice, style: theme.textTheme.bodyMedium),
          ),
        Text(
          article.category.name,
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppColors.secondary500,
          ),
        ),
        const SizedBox(height: 6),
        Text(article.title, style: articleHeading(34)),
        const SizedBox(height: 8),
        Text(
          metadata.join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ArticleCover(
            url: article.imageUrl,
            tone: article.id % 4,
            maxHeight: 320,
          ),
        ),
        if (article.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final tag in article.tags)
                ArticlePill(label: '#${tag.name}'),
            ],
          ),
        ],
        const SizedBox(height: 20),
        SelectableText(
          article.content,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.65),
        ),
        const SizedBox(height: 24),
        if (widget.review)
          _reviewControls(context)
        else ...[
          if (_token == null && notice == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: const Text('Masuk untuk menyimpan status bacaan.'),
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
            onPressed: read || marking
                ? null
                : () => unawaited(_finish(article)),
            child: Text(
              read
                  ? 'Sudah dibaca'
                  : (marking ? 'Menyimpan…' : 'Selesai membaca'),
              textAlign: TextAlign.center,
            ),
          ),
        ],
        if (!widget.review && article.relatedArticles.isNotEmpty) ...[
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

  Widget _reviewControls(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Keputusan review',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reviewNote,
            readOnly: _reviewing,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: 'Catatan review',
              helperText: 'Wajib saat dikembalikan. Maksimal 1000 karakter.',
              helperMaxLines: 2,
              errorText: _reviewError,
              errorMaxLines: 4,
            ),
            onChanged: (_) {
              if (_reviewError != null) setState(() => _reviewError = null);
            },
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: _reviewing
                    ? null
                    : () =>
                          _submitReview(context, ArticleReviewDecision.approve),
                child: const Text('Terbitkan'),
              ),
              OutlinedButton(
                onPressed: _reviewing
                    ? null
                    : () =>
                          _submitReview(context, ArticleReviewDecision.reject),
                child: const Text('Kembalikan'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
