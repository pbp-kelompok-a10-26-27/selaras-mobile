import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../models/article.dart';
import '../state/reader_progress.dart';
import '../widgets/article_card.dart';
import '../widgets/article_catalog_hero.dart';
import 'article_editor_screen.dart';
import 'article_detail_screen.dart';
import 'my_articles_screen.dart';
import 'article_review_screen.dart';
import 'category_management_screen.dart';
import '../widgets/article_theme.dart';
import '../../../core/widgets/app_states.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

class ArticlesScreen extends StatefulWidget {
  final ArticleApi api;

  const ArticlesScreen({super.key, this.api = const ArticleApi()});

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  final _search = TextEditingController();
  late final ReaderProgress _progress;
  Timer? _debounce;
  String? _token;
  var _initialized = false;
  var _articleRequest = 0;
  var _taxonomyRequest = 0;

  ArticleCategory? _category;
  Tag? _tag;
  List<ArticleCategory> _categories = const [];
  List<Tag> _tags = const [];
  List<Article> _articles = const [];
  var _loading = true;
  // A preserved State may have no value for fields added by hot reload.
  bool? _showCategories;
  bool? _showTopics;
  String? _articleError;
  String? _taxonomyError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    if (!_initialized) _progress = ReaderProgress(widget.api, auth);
    final token = auth.isSignedIn ? auth.token : null;
    if (_initialized && token == _token) return;
    _initialized = true;
    _token = token;
    _categories = const [];
    _tags = const [];
    unawaited(_loadCatalog());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _progress.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([_loadCatalog(), _progress.refreshStats()]);
  }

  Future<void> _writeArticle() async {
    if (_token == null) return;
    final saved = await Navigator.of(context).push<OwnedArticle>(
      MaterialPageRoute(builder: (_) => ArticleEditorScreen(api: widget.api)),
    );
    if (saved != null && mounted) await _refresh();
  }

  void _openMyArticles() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MyArticlesScreen(
          api: widget.api,
          onChanged: () {
            if (mounted) unawaited(_refresh());
          },
        ),
      ),
    );
  }

  void _openAdmin({required bool categories}) {
    if (AuthScope.of(context).user?.isAdmin != true || _token == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => categories
            ? CategoryManagementScreen(
                api: widget.api,
                onChanged: _adminChanged,
              )
            : ArticleReviewScreen(
                api: widget.api,
                progress: _progress,
                onChanged: _adminChanged,
              ),
      ),
    );
  }

  void _adminChanged() {
    if (mounted) unawaited(_reloadAfterAdminChange());
  }

  Future<void> _reloadAfterAdminChange() async {
    final token = _token;
    await Future.wait([
      _loadTaxonomy(reconcile: true),
      _progress.refreshStats(),
    ]);
    if (mounted && token == _token) await _loadArticles();
  }

  Future<void> _loadCatalog() async {
    await Future.wait([_loadArticles(), _loadTaxonomy()]);
  }

  Future<void> _loadTaxonomy({bool reconcile = false}) async {
    final request = ++_taxonomyRequest;
    setState(() => _taxonomyError = null);
    try {
      final (categories, tags) = await (
        widget.api.fetchCategories(token: _token),
        widget.api.fetchTags(token: _token),
      ).wait;
      if (!mounted || request != _taxonomyRequest) return;
      setState(() {
        _categories = categories;
        _tags = tags;
        if (reconcile) {
          _category = categories
              .where((category) => category.id == _category?.id)
              .firstOrNull;
          _tag = tags.where((tag) => tag.id == _tag?.id).firstOrNull;
        }
      });
    } on ParallelWaitError<
      (List<ArticleCategory>?, List<Tag>?),
      (AsyncError?, AsyncError?)
    > catch (error) {
      if (!mounted || request != _taxonomyRequest) return;
      final (categories, tags) = error.values;
      final (categoryError, tagError) = error.errors;
      final failure = categoryError?.error ?? tagError?.error;
      setState(() {
        _categories = categories ?? _categories;
        _tags = tags ?? _tags;
        _taxonomyError = failure is ArticleApiException
            ? failure.message
            : 'Gagal memuat filter artikel.';
      });
    }
  }

  Future<void> _loadArticles() async {
    _debounce?.cancel();
    final request = ++_articleRequest;
    setState(() {
      _loading = true;
      _articleError = null;
    });
    try {
      final articles = await widget.api.fetchArticles(
        token: _token,
        search: _search.text,
        category: _category?.slug,
        tag: _tag?.slug,
      );
      if (!mounted || request != _articleRequest) return;
      setState(() {
        _articles = articles;
        _loading = false;
      });
    } on ArticleApiException catch (error) {
      if (!mounted || request != _articleRequest) return;
      setState(() {
        _articleError = error.message;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    // The previous response is obsolete as soon as the query changes.
    _articleRequest++;
    setState(() {
      _loading = true;
      _articleError = null;
    });
    _debounce = Timer(const Duration(milliseconds: 350), _loadArticles);
  }

  void _reset() {
    _search.clear();
    _category = null;
    _tag = null;
    unawaited(_loadArticles());
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = AuthScope.of(context).user?.isAdmin == true;
    final hasFilters =
        _search.text.isNotEmpty || _category != null || _tag != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Artikel',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns = width >= 1024 ? 3 : (width >= 680 ? 2 : 1);
                final gutter = width >= 680 ? 24.0 : 16.0;
                final gap = columns == 1 ? 14.0 : 18.0;
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ArticleCatalogHero(
                                actions: _token == null
                                    ? null
                                    : _catalogActions(isAdmin),
                              ),
                              const SizedBox(height: 10),
                              _filterPanel(hasFilters, columns > 1),
                              if (_token != null)
                                _ReaderStatsPanel(progress: _progress),
                              const SizedBox(height: 16),
                              Text(
                                'Temukan cerita pilihan',
                                style: articleHeading(27),
                              ),
                              if (!_loading && _articleError == null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${_articles.length} artikel',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (_loading)
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          sliver: const SliverToBoxAdapter(
                            child: AppListSkeleton(
                              height: 180,
                              semanticsLabel: 'Memuat artikel',
                            ),
                          ),
                        )
                      else if (_articleError case final String error)
                        SliverToBoxAdapter(
                          child: AppMessageState.error(
                            message: error,
                            onRetry: _loadArticles,
                          ),
                        )
                      else if (_articles.isEmpty)
                        SliverToBoxAdapter(
                          child: AppMessageState(
                            icon: LucideIcons.bookOpen,
                            title: hasFilters ? 'Nggak ketemu' : 'Masih kosong',
                            message: hasFilters
                                ? 'Tidak ada artikel yang cocok.'
                                : 'Belum ada artikel yang tersedia.',
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 24),
                          sliver: SliverList.separated(
                            itemCount:
                                (_articles.length + columns - 1) ~/ columns,
                            itemBuilder: (_, row) => Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (
                                  var column = 0;
                                  column < columns;
                                  column++
                                ) ...[
                                  if (column > 0) SizedBox(width: gap),
                                  Expanded(
                                    child:
                                        row * columns + column <
                                            _articles.length
                                        ? _articleCard(
                                            _articles[row * columns + column],
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                            separatorBuilder: (_, _) => SizedBox(height: gap),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _catalogActions(bool isAdmin) {
    final outline = OutlinedButton.styleFrom(
      foregroundColor: AppColors.neutral50,
      side: const BorderSide(color: AppColors.secondary300),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary300,
            foregroundColor: AppColors.secondary900,
          ),
          onPressed: _writeArticle,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tulis artikel'),
        ),
        OutlinedButton(
          style: outline,
          onPressed: _openMyArticles,
          child: const Text('Artikel Saya'),
        ),
        if (isAdmin) ...[
          OutlinedButton(
            style: outline,
            onPressed: () => _openAdmin(categories: false),
            child: const Text('Review artikel'),
          ),
          OutlinedButton(
            style: outline,
            onPressed: () => _openAdmin(categories: true),
            child: const Text('Kelola kategori'),
          ),
        ],
      ],
    );
  }

  Widget _filterPanel(bool hasFilters, bool wide) {
    final search = TextField(
      controller: _search,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => unawaited(_loadArticles()),
      decoration: const InputDecoration(
        labelText: 'Cari artikel',
        hintText: 'Judul, ringkasan, atau kategori',
        prefixIcon: Icon(Icons.search),
      ),
    );
    final categories = _categories
        .map((item) => (slug: item.slug, label: item.name))
        .toList();
    final topics = _tags
        .map((item) => (slug: item.slug, label: '#${item.name}'))
        .toList();
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(wide ? 18 : 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _loadArticles,
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Jelajahi artikel'),
                  ),
                ],
              )
            else
              search,
            const Divider(height: 18, color: AppColors.neutral400),
            _FilterGroup(
              title: 'Kategori',
              options: categories,
              selected: _category?.slug,
              visibleLimit: wide ? 8 : 4,
              expanded: _showCategories == true,
              onExpand: () =>
                  setState(() => _showCategories = _showCategories != true),
              onSelect: (slug) {
                _category = _categories
                    .where((item) => item.slug == slug)
                    .firstOrNull;
                unawaited(_loadArticles());
              },
            ),
            const Divider(height: 18, color: AppColors.neutral400),
            _FilterGroup(
              title: 'Topik',
              options: topics,
              selected: _tag?.slug,
              visibleLimit: wide ? 10 : 4,
              expanded: _showTopics == true,
              onExpand: () => setState(() => _showTopics = _showTopics != true),
              onSelect: (slug) {
                _tag = _tags.where((item) => item.slug == slug).firstOrNull;
                unawaited(_loadArticles());
              },
            ),
            if (hasFilters)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _reset,
                  child: const Text('Reset filter'),
                ),
              ),
            if (_taxonomyError case final String error)
              _CatalogMessage(
                message: error,
                actionLabel: 'Muat ulang filter',
                onRetry: _loadTaxonomy,
              ),
          ],
        ),
      ),
    );
  }

  Widget _articleCard(Article article) => ListenableBuilder(
    listenable: _progress,
    builder: (context, _) => ArticleCard(
      article: article,
      isRead: _progress.isRead(article),
      onTap: () => ArticleDetailScreen.open(
        context,
        slug: article.slug,
        api: widget.api,
        progress: _progress,
      ),
    ),
  );
}

class _FilterGroup extends StatelessWidget {
  final String title;
  final List<({String slug, String label})> options;
  final String? selected;
  final int visibleLimit;
  final bool expanded;
  final VoidCallback onExpand;
  final ValueChanged<String?> onSelect;

  const _FilterGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.visibleLimit,
    required this.expanded,
    required this.onExpand,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final visible = expanded ? options : options.take(visibleLimit).toList();
    final hiddenSelected = options
        .skip(visibleLimit)
        .where((item) => item.slug == selected)
        .firstOrNull;
    Widget chip(String label, String? slug) => ChoiceChip(
      label: Text(label, overflow: TextOverflow.ellipsis),
      selected: selected == slug,
      showCheckmark: false,
      side: BorderSide(
        color: selected == slug ? AppColors.primary500 : AppColors.neutral400,
      ),
      shape: title == 'Topik'
          ? const StadiumBorder()
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onSelected: (value) {
        if (value) onSelect(slug);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            chip('Semua', null),
            for (final item in visible) chip(item.label, item.slug),
            if (!expanded && hiddenSelected != null)
              chip(hiddenSelected.label, hiddenSelected.slug),
            if (options.length > visibleLimit)
              TextButton(
                onPressed: onExpand,
                child: Text(
                  expanded
                      ? 'Tampilkan lebih sedikit'
                      : 'Lihat semua ${title.toLowerCase()}',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _CatalogMessage extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onRetry;

  const _CatalogMessage({
    required this.message,
    this.actionLabel,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          if (actionLabel case final String label)
            TextButton(onPressed: onRetry, child: Text(label)),
        ],
      ),
    );
  }
}

class _ReaderStatsPanel extends StatelessWidget {
  final ReaderProgress progress;

  const _ReaderStatsPanel({required this.progress});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) {
        final stats = progress.stats;
        final error = progress.statsError;
        if (stats == null && !progress.statsLoading && error == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Statistik bacaan',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (stats != null) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text('${stats.read} artikel dibaca'),
                        Text('${stats.mine} artikel milikmu'),
                      ],
                    ),
                  ],
                  if (progress.statsLoading) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(
                      semanticsLabel: 'Memuat statistik',
                    ),
                  ],
                  if (error != null)
                    _CatalogMessage(
                      message: error,
                      actionLabel: 'Muat ulang statistik',
                      onRetry: progress.refreshStats,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
