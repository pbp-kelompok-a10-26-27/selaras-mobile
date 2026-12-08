import 'package:flutter/material.dart';

import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import 'article_theme.dart';

String? articleAdminToken(BuildContext context) {
  final auth = AuthScope.of(context);
  return auth.isSignedIn && auth.user?.isAdmin == true ? auth.token : null;
}

Future<bool> confirmArticleAction(
  BuildContext context,
  String title,
  String message,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

class ArticleAdminList<T> extends StatefulWidget {
  final String title;
  final String emptyMessage;
  final Future<List<T>> Function(String token) fetch;
  final Widget Function(
    BuildContext context,
    T item,
    Future<void> Function() reload,
  )
  itemBuilder;
  final Widget Function(BuildContext context, Future<void> Function() reload)?
  action;

  const ArticleAdminList({
    super.key,
    required this.title,
    required this.emptyMessage,
    required this.fetch,
    required this.itemBuilder,
    this.action,
  });

  @override
  State<ArticleAdminList<T>> createState() => _ArticleAdminListState<T>();
}

class _ArticleAdminListState<T> extends State<ArticleAdminList<T>> {
  String? _token;
  List<T>? _items;
  String? _error;
  var _loading = false;
  var _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = articleAdminToken(context);
    if (token == _token) return;
    _token = token;
    _items = null;
    _error = null;
    _request++;
    if (token != null) _load();
  }

  Future<void> _load() async {
    final token = articleAdminToken(context);
    if (token == null) return;
    final auth = AuthScope.of(context);
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    bool current() =>
        mounted &&
        request == _request &&
        auth.token == token &&
        auth.user?.isAdmin == true;
    try {
      final items = await widget.fetch(token);
      if (current()) setState(() => _items = items);
    } on ArticleApiException catch (error) {
      if (!current()) return;
      setState(() => _error = error.message);
      if (error.statusCode == 401) await auth.expire();
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ArticleTheme(
    builder: (context) {
      final items = _items;
      final action = widget.action;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _token == null
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Halaman ini khusus admin.'),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          if (action != null)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  0,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: action(context, _load),
                                ),
                              ),
                            ),
                          SliverPadding(
                            padding: const EdgeInsets.all(16),
                            sliver: switch ((_loading, _error, items)) {
                              (true, _, _) => const SliverToBoxAdapter(
                                child: Center(
                                  child: CircularProgressIndicator(),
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
                              (_, _, final List<T> rows) when rows.isNotEmpty =>
                                SliverList.separated(
                                  itemCount: rows.length,
                                  itemBuilder: (context, index) => widget
                                      .itemBuilder(context, rows[index], _load),
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                ),
                              _ => SliverToBoxAdapter(
                                child: Text(
                                  widget.emptyMessage,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            },
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      );
    },
  );
}
