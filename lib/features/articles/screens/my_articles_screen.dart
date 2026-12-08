import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/route_names.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../models/article.dart';
import '../widgets/article_theme.dart';
import '../../../core/constants/app_colors.dart';
import 'article_editor_screen.dart';

class MyArticlesScreen extends StatefulWidget {
  final ArticleApi api;
  final VoidCallback onChanged;

  const MyArticlesScreen({
    super.key,
    required this.api,
    required this.onChanged,
  });

  @override
  State<MyArticlesScreen> createState() => _MyArticlesScreenState();
}

class _MyArticlesScreenState extends State<MyArticlesScreen> {
  String? _token;
  ArticleStatus? _filter;
  OwnedArticles? _data;
  String? _error;
  var _loading = false;
  var _request = 0;
  var _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    final token = auth.isSignedIn ? auth.token : null;
    if (_token == token) return;
    _token = token;
    _data = null;
    _error = null;
    _filter = null;
    _request++;
    if (token != null) unawaited(_load());
  }

  Future<void> _load() async {
    final auth = AuthScope.of(context);
    final token = _token;
    if (token == null || token != auth.token) return;
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.fetchMine(token: token, status: _filter);
      if (!mounted || request != _request || auth.token != token) return;
      setState(() => _data = data);
    } on ArticleApiException catch (error) {
      if (!mounted || request != _request || auth.token != token) return;
      setState(() => _error = error.message);
      if (error.statusCode == 401) await auth.expire();
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _edit([OwnedArticle? article]) async {
    final auth = AuthScope.of(context);
    final token = _token;
    if (_busy ||
        token == null ||
        auth.token != token ||
        !(article?.canManage(isAdmin: auth.user?.isAdmin == true) ?? true)) {
      return;
    }
    setState(() => _busy = true);
    try {
      final saved = await Navigator.of(context).push<OwnedArticle>(
        MaterialPageRoute(
          builder: (_) =>
              ArticleEditorScreen(api: widget.api, article: article),
        ),
      );
      if (!mounted || auth.token != token) return;
      if (saved == null) {
        if (article != null) await _load();
        return;
      }
      _message('Artikel tersimpan · ${_statusLabel(saved.status)}');
      await _afterMutation();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(OwnedArticle article) async {
    final auth = AuthScope.of(context);
    final token = _token;
    if (_busy ||
        token == null ||
        auth.token != token ||
        !article.canManage(isAdmin: auth.user?.isAdmin == true)) {
      return;
    }
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hapus artikel?'),
          content: Text('“${article.title}” akan dihapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || auth.token != token) return;
      await widget.api.deleteArticle(article.slug, token: token);
      if (!mounted || auth.token != token) return;
      _message('Artikel dihapus.');
      await _afterMutation();
    } on ArticleApiException catch (error) {
      if (!mounted || auth.token != token) return;
      _message(error.message);
      if (error.statusCode == 401) {
        await auth.expire();
      } else if (error.statusCode == 403 || error.statusCode == 404) {
        await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _afterMutation() {
    widget.onChanged();
    return _load();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ArticleTheme(builder: _build);

  Widget _build(BuildContext context) {
    final auth = AuthScope.of(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('My Articles')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _token == null
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(auth.notice ?? 'Masuk untuk mengelola artikel.'),
                          TextButton(
                            onPressed: () =>
                                Navigator.pushNamed(context, AppRoutes.login),
                            child: const Text('Masuk'),
                          ),
                        ],
                      ),
                    )
                  : _list(auth.user?.isAdmin == true),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(bool isAdmin) {
    final data = _data;
    final counts = data?.counts;
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : _edit,
                    child: const Text('Buat artikel'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _statusFilter(null, 'Semua'),
                      for (final status in OwnedArticles.statuses)
                        _statusFilter(
                          status,
                          counts == null
                              ? _statusLabel(status)
                              : '${_statusLabel(status)} (${counts[status]})',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: switch ((_loading, _error, data?.results)) {
              (true, _, _) => const SliverToBoxAdapter(
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Memuat artikel milikmu',
                  ),
                ),
              ),
              (_, final String error, _) => SliverToBoxAdapter(
                child: Column(
                  children: [
                    Text(error, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _load,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
              (_, _, final List<OwnedArticle> articles)
                  when articles.isNotEmpty =>
                SliverList.separated(
                  itemCount: articles.length,
                  itemBuilder: (_, index) {
                    final article = articles[index];
                    final canManage = article.canManage(isAdmin: isAdmin);
                    return _OwnedArticleCard(
                      article: article,
                      onEdit: canManage && !_busy ? () => _edit(article) : null,
                      onDelete: canManage && !_busy
                          ? () => _delete(article)
                          : null,
                      canManage: canManage,
                    );
                  },
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                ),
              _ => SliverToBoxAdapter(
                child: Text(
                  _filter == null
                      ? 'Kamu belum punya artikel.'
                      : 'Tidak ada artikel dengan status ini.',
                  textAlign: TextAlign.center,
                ),
              ),
            },
          ),
        ],
      ),
    );
  }

  Widget _statusFilter(ArticleStatus? status, String label) => ChoiceChip(
    label: Text(label, overflow: TextOverflow.ellipsis),
    selected: _filter == status,
    onSelected: (selected) {
      if (!selected || _filter == status) return;
      _filter = status;
      unawaited(_load());
    },
  );
}

class _OwnedArticleCard extends StatelessWidget {
  final OwnedArticle article;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _OwnedArticleCard({
    required this.article,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = article.reviewNote?.trim();
    final color = switch (article.status) {
      ArticleStatus.published => AppColors.secondary100,
      ArticleStatus.pending => AppColors.orange.withValues(alpha: .20),
      ArticleStatus.rejected => AppColors.tertiary200,
      _ => AppColors.neutral50,
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(
              label: Text(_statusLabel(article.status)),
              backgroundColor: color,
            ),
            Text(article.title, style: articleHeading(22)),
            if (article.summary.isNotEmpty)
              Text(
                article.summary,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 4),
            Text(article.category.name, style: theme.textTheme.bodySmall),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Catatan review', style: theme.textTheme.titleSmall),
              Text(note),
            ],
            if (canManage)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(onPressed: onEdit, child: const Text('Edit')),
                  TextButton(onPressed: onDelete, child: const Text('Hapus')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String _statusLabel(ArticleStatus? status) => switch (status) {
  ArticleStatus.draft => 'Draf',
  ArticleStatus.pending => 'Menunggu review',
  ArticleStatus.published => 'Terbit',
  ArticleStatus.rejected => 'Perlu revisi',
  _ => 'Status tidak dikenal',
};
