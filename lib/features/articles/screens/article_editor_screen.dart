import 'dart:async';

import 'package:flutter/material.dart';

import '../../accounts/state/auth_controller.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/article_api.dart';
import '../data/article_image_picker.dart';
import '../models/article.dart';
import '../widgets/article_theme.dart';
import '../models/article_draft.dart';
import '../widgets/article_card.dart';

class ArticleEditorScreen extends StatefulWidget {
  final ArticleApi api;
  final OwnedArticle? article;
  final Future<ArticleImage?> Function() pickImage;

  const ArticleEditorScreen({
    super.key,
    required this.api,
    this.article,
    this.pickImage = pickArticleImage,
  });

  @override
  State<ArticleEditorScreen> createState() => _ArticleEditorScreenState();
}

class _ArticleEditorScreenState extends State<ArticleEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _summary = TextEditingController();
  final _content = TextEditingController();
  final _newTags = TextEditingController();
  final _tagIds = <int>{};
  late final String? _token;
  var _started = false;
  var _loading = false;
  var _saving = false;
  var _selectingImage = false;
  var _clearImage = false;
  String? _loadError;
  String? _saveError;
  String? _imageError;
  Map<String, String> _fieldErrors = const {};
  List<ArticleCategory> _categories = const [];
  List<Tag> _tags = const [];
  int? _categoryId;
  Uri? _existingImage;
  ArticleImage? _image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final auth = AuthScope.of(context);
    _token = auth.token;
    if (_token != null && _canWrite(auth)) unawaited(_load());
  }

  bool _canWrite(AuthController auth) =>
      _token != null &&
      auth.token == _token &&
      auth.isSignedIn &&
      (widget.article?.canManage(isAdmin: auth.user?.isAdmin == true) ?? true);

  Future<void> _load() async {
    final auth = AuthScope.of(context);
    if (_loading || !_canWrite(auth)) return;
    final token = _token!;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final article = widget.article;
      // Wait for the lookups together so errors from every request are handled.
      final (categories, tags, detail) = await (
        widget.api.fetchCategories(token: token, forForm: true),
        widget.api.fetchTags(token: token),
        article == null
            ? Future<ArticleDetail?>.value()
            : widget.api.fetchDetail(article.slug, token: token),
      ).wait;
      if (!mounted || !_canWrite(auth)) return;
      final byId = {for (final tag in tags) tag.id: tag};
      if (detail != null) {
        _title.text = detail.title;
        _summary.text = detail.summary;
        _content.text = detail.content;
        _categoryId = detail.category.id;
        _existingImage = detail.imageUrl;
        for (final tag in detail.tags) {
          byId[tag.id] = tag;
          _tagIds.add(tag.id);
        }
      }
      setState(() {
        _categories = categories;
        _tags = byId.values.toList()..sort((a, b) => a.name.compareTo(b.name));
        _loading = false;
      });
    } on ParallelWaitError<
      (List<ArticleCategory>?, List<Tag>?, ArticleDetail?),
      (AsyncError?, AsyncError?, AsyncError?)
    > catch (failure) {
      if (!mounted || !_canWrite(auth)) return;
      final (categories, tags, detail) = failure.errors;
      final error = (categories ?? tags ?? detail)?.error;
      setState(() {
        _loadError = error is ArticleApiException
            ? error.message
            : 'Form artikel gagal dimuat.';
        _loading = false;
      });
      if (error is ArticleApiException && error.statusCode == 401) {
        await auth.expire();
      }
    }
  }

  Future<void> _pickImage() async {
    if (_selectingImage || _saving) return;
    final auth = AuthScope.of(context);
    setState(() {
      _selectingImage = true;
      _imageError = null;
      _clearError('image');
    });
    try {
      final image = await widget.pickImage();
      if (image == null || !mounted || !_canWrite(auth)) return;
      final error = validateImageSelection(image);
      setState(() {
        _imageError = error;
        if (error == null) {
          _image = image;
          _clearImage = false;
        }
      });
    } on ArticleImageException catch (error) {
      if (mounted && _canWrite(auth)) {
        setState(() => _imageError = error.message);
      }
    } catch (error, stackTrace) {
      debugPrint('Pemilih gambar artikel gagal: $error');
      debugPrintStack(stackTrace: stackTrace, maxFrames: 8);
      if (mounted && _canWrite(auth)) {
        setState(
          () => _imageError = 'Gambar gagal dibuka. Coba pilih kembali.',
        );
      }
    } finally {
      if (mounted) setState(() => _selectingImage = false);
    }
  }

  void _clearError(String field) {
    if (_fieldErrors.containsKey(field)) {
      _fieldErrors = {..._fieldErrors}..remove(field);
    }
  }

  Future<void> _save(ArticleStatus status) async {
    if (_saving || _selectingImage) return;
    final auth = AuthScope.of(context);
    if (!_canWrite(auth)) return;
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      unawaited(
        Scrollable.ensureVisible(
          invalid.first.context,
          duration: const Duration(milliseconds: 250),
          alignment: 0.15,
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _fieldErrors = const {};
    });
    try {
      final saved = await widget.api.saveArticle(
        ArticleDraft(
          title: _title.text.trim(),
          summary: _summary.text.trim(),
          content: _content.text.trim(),
          categoryId: _categoryId!,
          tagIds: Set.of(_tagIds),
          newTags: _newTags.text.trim(),
          image: _image,
          clearImage: _clearImage,
          status: status,
        ),
        token: _token!,
        slug: widget.article?.slug,
      );
      if (mounted && _canWrite(auth)) Navigator.of(context).pop(saved);
    } on ArticleApiException catch (error) {
      if (!mounted || !_canWrite(auth)) return;
      setState(() {
        _saveError = error.message;
        _fieldErrors = error.fieldErrors;
      });
      if (error.statusCode == 401) await auth.expire();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _content.dispose();
    _newTags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ArticleTheme(builder: _build);

  Widget _build(BuildContext context) {
    final auth = AuthScope.of(context);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.article == null ? 'Buat artikel' : 'Edit artikel'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: switch ((_canWrite(auth), _loading, _loadError)) {
                (false, _, _) => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Sesi berubah atau artikel tidak dapat diedit. Kembali ke My Articles.',
                  ),
                ),
                (_, true, _) => const CircularProgressIndicator(
                  semanticsLabel: 'Memuat form artikel',
                ),
                (_, _, final String error) => ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(error, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _load,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
                _ => _editor(auth.user?.isAdmin == true),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _editor(bool isAdmin) {
    final selectedCategory =
        _categories.any((category) => category.id == _categoryId)
        ? _categoryId
        : null;
    final busy = _saving || _selectingImage;
    return Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Naskah artikel', style: articleHeading(25)),
            const SizedBox(height: 10),
            _textField(
              'Judul',
              'title',
              _title,
              validator: (value) {
                final length = (value ?? '').trim().runes.length;
                if (length == 0) return 'Judul wajib diisi.';
                return length > 200 ? 'Judul maksimal 200 karakter.' : null;
              },
            ),
            _textField('Ringkasan (opsional)', 'summary', _summary, lines: 3),
            _textField(
              'Isi artikel',
              'content',
              _content,
              lines: 7,
              validator: (value) {
                return (value ?? '').trim().isEmpty
                    ? 'Isi artikel wajib diisi.'
                    : null;
              },
            ),
            Text('Kategori dan topik', style: articleHeading(22)),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              key: const Key('article-category'),
              initialValue: selectedCategory,
              isExpanded: true,
              decoration: _decoration('Kategori', 'category'),
              items: [
                for (final category in _categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      _categoryId = value;
                      _clearError('category');
                    }),
              validator: (value) =>
                  value == null ? 'Pilih kategori artikel.' : null,
            ),
            if (_categories.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Belum ada kategori artikel yang tersedia.'),
              ),
            const SizedBox(height: 16),
            if (_tags.isNotEmpty) ...[
              Text(
                'Tag artikel',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final tag in _tags)
                    FilterChip(
                      label: Text(tag.name, overflow: TextOverflow.ellipsis),
                      selected: _tagIds.contains(tag.id),
                      onSelected: _saving
                          ? null
                          : (selected) => setState(() {
                              if (selected) {
                                _tagIds.add(tag.id);
                              } else {
                                _tagIds.remove(tag.id);
                              }
                              _clearError('tags');
                            }),
                    ),
                ],
              ),
            ],
            _errorText(_fieldErrors['tags']),
            const SizedBox(height: 12),
            _textField(
              'Tag baru (opsional)',
              'new_tags',
              _newTags,
              helper: 'Pisahkan tag dengan koma.',
              validator: _validateNewTags,
            ),
            Text(
              'Gambar (opsional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Text(
              'JPEG, PNG, WEBP, atau GIF. Maksimal 5 MB dan 20 megapiksel.',
            ),
            const SizedBox(height: 8),
            if (_image case final ArticleImage image)
              SizedBox(
                height: 176,
                child: Image.memory(
                  image.bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Center(
                    child: Text('Pratinjau gambar tidak tersedia.'),
                  ),
                ),
              )
            else if (!_clearImage && _existingImage != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ArticleCover(url: _existingImage, maxHeight: 176),
              ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: busy ? null : _pickImage,
                  child: Text(
                    _selectingImage ? 'Membuka pemilih…' : 'Pilih gambar',
                  ),
                ),
                if (_image != null || (!_clearImage && _existingImage != null))
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            if (_image != null) {
                              _image = null;
                            } else {
                              _clearImage = true;
                            }
                            _clearError('image');
                            _imageError = null;
                          }),
                    child: Text(
                      _image != null ? 'Batalkan pilihan' : 'Hapus gambar',
                    ),
                  ),
                if (_clearImage)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => _clearImage = false),
                    child: const Text('Urungkan hapus gambar'),
                  ),
              ],
            ),
            _errorText(
              _imageError ??
                  _fieldErrors['image'] ??
                  _fieldErrors['clear_image'],
            ),
            const SizedBox(height: 16),
            _errorText(_saveError),
            _errorText(_fieldErrors['status']),
            if (_saving)
              const LinearProgressIndicator(
                semanticsLabel: 'Menyimpan artikel',
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: busy ? null : () => _save(ArticleStatus.draft),
                  child: const Text('Simpan draf'),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => _save(
                          isAdmin
                              ? ArticleStatus.published
                              : ArticleStatus.pending,
                        ),
                  child: Text(isAdmin ? 'Terbitkan' : 'Kirim untuk review'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
    String label,
    String field,
    TextEditingController controller, {
    int lines = 1,
    String? helper,
    FormFieldValidator<String>? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: ValueKey('article-$field'),
      controller: controller,
      decoration: _decoration(label, field).copyWith(helperText: helper),
      readOnly: _saving,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 4,
      validator: validator,
      onChanged: (_) => setState(() => _clearError(field)),
    ),
  );

  InputDecoration _decoration(String label, String field) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    errorText: _fieldErrors[field],
    errorMaxLines: 4,
  );

  Widget _errorText(String? message) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        );

  String? _validateNewTags(String? value) {
    final names = (value ?? '')
        .split(',')
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty);
    if (names.any((name) => name.runes.length > 100)) {
      return 'Setiap nama tag maksimal 100 karakter.';
    }
    if (names.map((name) => name.toLowerCase()).toSet().length !=
        names.length) {
      return 'Nama tag baru tidak boleh berulang.';
    }
    return null;
  }
}
