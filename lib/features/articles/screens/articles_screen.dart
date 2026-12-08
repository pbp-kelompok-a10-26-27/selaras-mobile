import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/left_drawer.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../models/article.dart';
import '../state/reader_progress.dart';
import '../widgets/article_card.dart';
import 'article_detail_screen.dart';
import 'my_articles_screen.dart';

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

  Future<void> _loadCatalog() async {
    await Future.wait([_loadArticles(), _loadTaxonomy()]);
  }

  Future<void> _loadTaxonomy() async {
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
    final hasFilters =
        _search.text.isNotEmpty || _category != null || _tag != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Articles & Education',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      drawer: const LeftDrawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _search,
                            onChanged: _onSearchChanged,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => unawaited(_loadArticles()),
                            decoration: const InputDecoration(
                              labelText: 'Cari artikel',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _CatalogFilter(
                                label: 'Kategori',
                                selected: _category?.slug,
                                selectedLabel: _category?.name,
                                options: {
                                  for (final item in _categories)
                                    item.slug: item.name,
                                },
                                onSelect: (slug) {
                                  _category = slug == ''
                                      ? null
                                      : _categories
                                            .where((item) => item.slug == slug)
                                            .firstOrNull;
                                  unawaited(_loadArticles());
                                },
                              ),
                              _CatalogFilter(
                                label: 'Tag',
                                selected: _tag?.slug,
                                selectedLabel: _tag?.name,
                                options: {
                                  for (final item in _tags)
                                    item.slug: item.name,
                                },
                                onSelect: (slug) {
                                  _tag = slug == ''
                                      ? null
                                      : _tags
                                            .where((item) => item.slug == slug)
                                            .firstOrNull;
                                  unawaited(_loadArticles());
                                },
                              ),
                              if (hasFilters)
                                TextButton(
                                  onPressed: _reset,
                                  child: const Text('Reset filter'),
                                ),
                            ],
                          ),
                          if (_token != null) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: _openMyArticles,
                                child: const Text('My Articles'),
                              ),
                            ),
                            _ReaderStatsPanel(progress: _progress),
                          ],
                          if (_taxonomyError case final String error)
                            _CatalogMessage(
                              message: error,
                              actionLabel: 'Muat ulang filter',
                              onRetry: _loadTaxonomy,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (_loading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (_articleError case final String error)
                    SliverToBoxAdapter(
                      child: _CatalogMessage(
                        message: error,
                        actionLabel: 'Coba lagi',
                        onRetry: _loadArticles,
                      ),
                    )
                  else if (_articles.isEmpty)
                    SliverToBoxAdapter(
                      child: _CatalogMessage(
                        message: hasFilters
                            ? 'Tidak ada artikel yang cocok.'
                            : 'Belum ada artikel yang tersedia.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverList.separated(
                        itemCount: _articles.length,
                        itemBuilder: (_, index) {
                          final article = _articles[index];
                          return ListenableBuilder(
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
                        },
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogFilter extends StatelessWidget {
  final String label;
  final String? selected;
  final String? selectedLabel;
  final Map<String, String> options;
  final ValueChanged<String> onSelect;

  const _CatalogFilter({
    required this.label,
    required this.selected,
    required this.selectedLabel,
    required this.options,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      enabled: options.isNotEmpty || selected != null,
      tooltip: 'Filter ${label.toLowerCase()}',
      initialValue: selected ?? '',
      onSelected: onSelect,
      itemBuilder: (_) => [
        PopupMenuItem(value: '', child: Text('Semua ${label.toLowerCase()}')),
        for (final option in options.entries)
          PopupMenuItem(value: option.key, child: Text(option.value)),
      ],
      child: Chip(
        label: Text(
          selectedLabel == null ? label : '$label: $selectedLabel',
          overflow: TextOverflow.ellipsis,
        ),
        avatar: const Icon(Icons.expand_more, size: 18),
        backgroundColor: selected == null
            ? null
            : Theme.of(context).colorScheme.secondaryContainer,
      ),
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
