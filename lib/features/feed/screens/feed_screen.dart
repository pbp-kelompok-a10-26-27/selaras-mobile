import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../models/feed_post.dart';
import '../services/feed_api.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final FeedApi _api = FeedApi();
  final List<FeedPost> _posts = [];
  String? _token;
  String? _error;
  int _page = 0;
  int _totalPages = 1;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _loadPosts({bool loadMore = false}) async {
    if (_loadingMore || (loadMore && _page >= _totalPages)) return;
    setState(() {
      if (loadMore) {
        _loadingMore = true;
      } else {
        _loading = true;
      }
      _error = null;
    });
    try {
      final result = await _api.fetchPosts(page: loadMore ? _page + 1 : 1);
      if (!mounted) return;
      setState(() {
        if (loadMore) {
          _posts.addAll(result.posts);
        } else {
          _posts
            ..clear()
            ..addAll(result.posts);
        }
        _page = result.page;
        _totalPages = result.totalPages;
      });
    } on FeedApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
        if (_posts.isNotEmpty) _showMessage(error.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<String?> _requireLogin() async {
    if (_token != null) return _token;
    final token = await _showLoginDialog();
    if (token != null && mounted) setState(() => _token = token);
    return token;
  }

  Future<String?> _showLoginDialog() async {
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();
    String? error;
    bool submitting = false;
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (usernameController.text.trim().isEmpty ||
                  passwordController.text.isEmpty) {
                setDialogState(() => error = 'Isi username dan password.');
                return;
              }
              setDialogState(() {
                submitting = true;
                error = null;
              });
              try {
                final token = await _api.login(
                  usernameController.text.trim(),
                  passwordController.text,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, token);
              } on FeedApiException catch (exception) {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    submitting = false;
                    error = exception.message;
                  });
                }
              }
            }

            return AlertDialog(
              title: const Text('Masuk ke SELARAS'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: usernameController,
                    decoration: const InputDecoration(labelText: 'Username'),
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                  ),
                  TextField(
                    controller: passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    onSubmitted: (_) => submit(),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: submitting ? null : submit,
                  child: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Masuk'),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      usernameController.dispose();
      passwordController.dispose();
    }
  }

  Future<void> _createPost() async {
    final token = await _requireLogin();
    if (token == null || !mounted) return;
    final created = await showDialog<FeedPost>(
      context: context,
      builder: (context) => _FeedComposerDialog(
        onSubmit: (content, image) async {
          try {
            return await _api.createPost(
              content: content,
              token: token,
              image: image,
            );
          } on FeedApiException catch (error) {
            _handleError(error);
            rethrow;
          }
        },
      ),
    );
    if (created != null && mounted) {
      setState(() => _posts.insert(0, created));
      _showMessage('Postingan berhasil dibuat.');
    }
  }

  Future<void> _toggleLike(FeedPost post) async {
    final token = await _requireLogin();
    if (token == null || !mounted) return;
    try {
      final result = await _api.toggleLike(
        postId: post.id,
        currentlyLiked: post.likedByMe,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        final index = _posts.indexWhere((item) => item.id == post.id);
        if (index >= 0) {
          _posts[index] = post.copyWith(
            likeCount: result.likeCount,
            likedByMe: result.liked,
          );
        }
      });
    } on FeedApiException catch (error) {
      _handleError(error);
    }
  }

  Future<void> _deletePost(FeedPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus postingan?'),
        content: const Text('Postingan ini akan dihapus dari Feed.'),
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
    if (confirmed != true) return;
    final token = _token;
    if (token == null) return;
    try {
      await _api.deletePost(postId: post.id, token: token);
      if (mounted) {
        setState(() => _posts.removeWhere((item) => item.id == post.id));
      }
    } on FeedApiException catch (error) {
      _handleError(error);
    }
  }

  Future<void> _openComments(FeedPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _FeedCommentsSheet(
        api: _api,
        post: post,
        requireLogin: _requireLogin,
        onError: _handleError,
        onCommentAdded: () {
          final index = _posts.indexWhere((item) => item.id == post.id);
          if (index >= 0) {
            setState(() {
              _posts[index] = _posts[index].copyWith(
                commentCount: _posts[index].commentCount + 1,
              );
            });
          }
        },
      ),
    );
  }

  Future<void> _logout() async {
    final token = _token;
    if (token == null) return;
    try {
      await _api.logout(token);
      _showMessage('Berhasil keluar.');
    } on FeedApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _token = null);
    }
  }

  void _handleError(FeedApiException error) {
    if (error.statusCode == 401 && mounted) {
      setState(() => _token = null);
    }
    _showMessage(error.message);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildFeed() {
    if (_loading && _posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _posts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: _loadPosts,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }
    if (_posts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: const [
          Icon(Icons.forum_outlined, size: 48, color: AppColors.secondary500),
          SizedBox(height: 12),
          Text(
            'Belum ada postingan. Jadilah yang pertama berbagi cerita!',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: _posts.length + (_page < _totalPages ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _posts.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _loadingMore
                  ? const CircularProgressIndicator()
                  : OutlinedButton(
                      onPressed: () => _loadPosts(loadMore: true),
                      child: const Text('Muat postingan lainnya'),
                    ),
            ),
          );
        }
        final post = _posts[index];
        return _FeedPostCard(
          post: post,
          onLike: () => _toggleLike(post),
          onComment: () => _openComments(post),
          onDelete: post.isOwner ? () => _deletePost(post) : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feed Komunitas'),
        actions: [
          TextButton.icon(
            onPressed: _token == null ? _requireLogin : _logout,
            icon: Icon(_token == null ? Icons.login : Icons.logout),
            label: Text(_token == null ? 'Masuk' : 'Keluar'),
          ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _loadPosts, child: _buildFeed()),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPost,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Buat postingan'),
      ),
    );
  }
}

class _FeedPostCard extends StatelessWidget {
  const _FeedPostCard({
    required this.post,
    required this.onLike,
    required this.onComment,
    this.onDelete,
  });

  final FeedPost post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: AppColors.neutralBackground,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary200,
                  foregroundColor: AppColors.secondary700,
                  child: Text(
                    post.author.isEmpty
                        ? '?'
                        : post.author.substring(0, 1).toUpperCase(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.author,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _formatDate(post.createdAt),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  PopupMenuButton<String>(
                    onSelected: (_) => onDelete!(),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus postingan'),
                      ),
                    ],
                  ),
              ],
            ),
            if (post.challengeTitle != null) ...[
              const SizedBox(height: 12),
              Chip(
                avatar: const Icon(Icons.eco_outlined, size: 18),
                label: Text(post.challengeTitle!),
                visualDensity: VisualDensity.compact,
              ),
            ],
            const SizedBox(height: 12),
            Text(post.content, style: const TextStyle(height: 1.45)),
            if (post.imageUrl != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  post.imageUrl!,
                  width: double.infinity,
                  height: 230,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(
                    height: 100,
                    child: Center(child: Icon(Icons.broken_image_outlined)),
                  ),
                ),
              ),
            ],
            const Divider(height: 24),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onLike,
                  icon: Icon(
                    post.likedByMe ? Icons.favorite : Icons.favorite_border,
                    color: post.likedByMe ? Colors.red : AppColors.textMuted,
                  ),
                  label: Text('${post.likeCount}'),
                ),
                TextButton.icon(
                  onPressed: onComment,
                  icon: const Icon(Icons.mode_comment_outlined),
                  label: Text('${post.commentCount} komentar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} $hour:$minute';
  }
}

class _FeedComposerDialog extends StatefulWidget {
  const _FeedComposerDialog({required this.onSubmit});

  final Future<FeedPost> Function(String content, XFile? image) onSubmit;

  @override
  State<_FeedComposerDialog> createState() => _FeedComposerDialogState();
}

class _FeedComposerDialogState extends State<_FeedComposerDialog> {
  final TextEditingController _contentController = TextEditingController();
  XFile? _image;
  Uint8List? _imageBytes;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (mounted) {
        setState(() {
          _image = image;
          _imageBytes = bytes;
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Foto tidak dapat dibuka.');
      }
    }
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      setState(() => _error = 'Isi postingan tidak boleh kosong.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final post = await widget.onSubmit(content, _image);
      if (mounted) Navigator.pop(context, post);
    } on FeedApiException catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = error.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buat postingan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _contentController,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: const InputDecoration(
                hintText: 'Ceritakan progres atau kegiatanmu...',
                border: OutlineInputBorder(),
              ),
            ),
            if (_imageBytes != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  _imageBytes!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _submitting ? null : _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: Text(_image == null ? 'Tambah foto' : 'Ganti foto'),
              ),
            ),
            if (_error != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Kirim'),
        ),
      ],
    );
  }
}

class _FeedCommentsSheet extends StatefulWidget {
  const _FeedCommentsSheet({
    required this.api,
    required this.post,
    required this.requireLogin,
    required this.onError,
    required this.onCommentAdded,
  });

  final FeedApi api;
  final FeedPost post;
  final Future<String?> Function() requireLogin;
  final void Function(FeedApiException error) onError;
  final VoidCallback onCommentAdded;

  @override
  State<_FeedCommentsSheet> createState() => _FeedCommentsSheetState();
}

class _FeedCommentsSheetState extends State<_FeedCommentsSheet> {
  final TextEditingController _commentController = TextEditingController();
  List<FeedComment> _comments = [];
  String? _error;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final comments = await widget.api.fetchComments(widget.post.id);
      if (mounted) setState(() => _comments = comments);
    } on FeedApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;
    final token = await widget.requireLogin();
    if (token == null || !mounted) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final comment = await widget.api.addComment(
        postId: widget.post.id,
        content: content,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _comments = [..._comments, comment];
        _commentController.clear();
      });
      widget.onCommentAdded();
    } on FeedApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
        widget.onError(error);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          children: [
            Text('Komentar', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _comments.isEmpty
                  ? Center(child: Text(_error!))
                  : _comments.isEmpty
                  ? const Center(child: Text('Belum ada komentar.'))
                  : ListView(
                      children: _comments
                          .map(
                            (comment) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comment.author,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(comment.content),
                                  for (final reply in comment.replies)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 18,
                                        top: 8,
                                      ),
                                      child: Text(
                                        '${reply.author}: ${reply.content}',
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            if (_error != null && _comments.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Tulis komentar...',
                      counterText: '',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _sending ? null : _sendComment,
                  icon: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
