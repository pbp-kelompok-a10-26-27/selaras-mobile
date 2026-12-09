import 'package:flutter/material.dart';

import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../models/article.dart';
import '../widgets/article_admin_list.dart';
import '../widgets/article_theme.dart';

class CategoryManagementScreen extends StatefulWidget {
  final ArticleApi api;
  final VoidCallback onChanged;

  const CategoryManagementScreen({
    super.key,
    required this.api,
    required this.onChanged,
  });

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  var _busy = false;

  Future<void> _mutate(
    BuildContext context,
    Future<void> Function() reload, {
    ManagedArticleCategory? category,
    bool delete = false,
  }) async {
    if (_busy) return;
    final token = articleAdminToken(context);
    if (token == null) return;
    final auth = AuthScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      if (delete) {
        final item = category!;
        final confirmed = await confirmArticleAction(
          context,
          'Hapus kategori?',
          'Kategori “${item.name}” akan dihapus.',
          'Hapus',
          danger: true,
        );
        if (!confirmed ||
            !context.mounted ||
            articleAdminToken(context) != token) {
          return;
        }
        await widget.api.deleteCategory(item.id, token: token);
      } else {
        final name = await showDialog<String>(
          context: context,
          builder: (_) => _CategoryNameDialog(category: category),
        );
        if (name == null ||
            !context.mounted ||
            articleAdminToken(context) != token) {
          return;
        }
        await widget.api.saveCategory(name, token: token, id: category?.id);
      }
      if (!mounted || auth.token != token) return;
      widget.onChanged();
      messenger.showSnackBar(
        SnackBar(
          content: Text(delete ? 'Kategori dihapus.' : 'Kategori tersimpan.'),
        ),
      );
      await reload();
    } on ArticleApiException catch (error) {
      if (!mounted || auth.token != token) return;
      final message = error.statusCode == 409
          ? 'Kategori masih dipakai artikel dan tidak bisa dihapus.'
          : error.fieldErrors['name'] ?? error.message;
      messenger.showSnackBar(SnackBar(content: Text(message)));
      if (error.statusCode == 401) await auth.expire();
      if (error.statusCode == 409) await reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: ArticleAdminList<ManagedArticleCategory>(
      title: 'Kelola kategori',
      emptyMessage: 'Belum ada kategori artikel.',
      fetch: (token) => widget.api.fetchManagedCategories(token: token),
      action: (context, reload) => FilledButton.icon(
        onPressed: _busy ? null : () => _mutate(context, reload),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('Tambah kategori'),
      ),
      itemBuilder: (context, category, reload) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(category.name, style: articleHeading(22)),
              const SizedBox(height: 6),
              Text('${category.total} artikel · ${category.published} terbit'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _mutate(context, reload, category: category),
                    child: const Text('Ganti nama'),
                  ),
                  if (category.total == 0)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _mutate(
                              context,
                              reload,
                              category: category,
                              delete: true,
                            ),
                      child: const Text('Hapus'),
                    )
                  else
                    const Chip(
                      label: Text('Dipakai'),
                      avatar: Icon(Icons.lock_outline, size: 16),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CategoryNameDialog extends StatefulWidget {
  final ManagedArticleCategory? category;

  const _CategoryNameDialog({required this.category});

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.category == null ? 'Tambah kategori' : 'Ganti nama kategori',
    ),
    scrollable: true,
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _name,
        decoration: const InputDecoration(labelText: 'Nama kategori'),
        onFieldSubmitted: (_) => _submit(),
        validator: (value) {
          final length = (value ?? '').trim().runes.length;
          if (length == 0) return 'Nama kategori wajib diisi.';
          if (length > 100) return 'Nama kategori maksimal 100 karakter.';
          return null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Simpan')),
    ],
  );
}
