import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../accounts/state/auth_controller.dart';
import '../../accounts/state/auth_scope.dart';
import '../models/feed_post.dart';
import '../services/feed_api.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../widgets/feed_comment_tile.dart';
import '../widgets/feed_composer_bar.dart';
import '../widgets/feed_post_card.dart';
import 'post_composer_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final FeedApi _api = FeedApi();
  final List<FeedPost> _posts = [];
  late AuthController _auth;
  String? _token;
  String? _error;
  int _request = 0;
  bool _started = false;
  int _page = 0;
  int _totalPages = 1;
  bool _loading = true;
  bool _loadingMore = false;

  /// Reloads when someone signs in or out, so likes and ownership match.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auth = AuthScope.of(context);
    final token = _auth.isSignedIn ? _auth.token : null;
    if (_started && token == _token) return;
    _started = true;
    _token = token;
    _loadingMore = false;
    _loadPosts();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _loadPosts({bool loadMore = false}) async {
    if (_loadingMore || (loadMore && _page >= _totalPages)) return;
    // Only the newest request may update the list
    final request = ++_request;
    setState(() {
      if (loadMore) {
        _loadingMore = true;
      } else {
        _loading = true;
      }
      _error = null;
    });
    try {
      final result = await _api.fetchPosts(
        page: loadMore ? _page + 1 : 1,
        token: _token,
      );
      if (!mounted || request != _request) return;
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
      if (!mounted || request != _request) return;
      // Signing out changes the token, which reloads the public feed
      if (error.statusCode == 401 && _token != null) {
        await _auth.expire();
        return;
      }
      setState(() => _error = error.message);
      if (_posts.isNotEmpty) _showMessage(error.message);
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  /// The signed-in token, or null after sending a guest to the sign-in page.
  Future<String?> _requireLogin() async {
    if (_token != null) return _token;
    await Navigator.of(context).pushNamed(AppRoutes.login);
    return null;
  }

  Future<void> _createPost() async {
    final token = await _requireLogin();
    if (token == null || !mounted) return;
    final created = await Navigator.of(context).push<FeedPost>(
      MaterialPageRoute(
        builder: (context) => PostComposerScreen(
          onSubmit: (content, images) async {
            try {
              return await _api.createPost(
                content: content,
                token: token,
                images: images,
              );
            } on FeedApiException catch (error) {
              if (error.statusCode == 401 && mounted) _auth.expire();
              rethrow;
            }
          },
        ),
      ),
    );
    if (created != null && mounted) {
      setState(() => _posts.insert(0, created));
      _showMessage('Postinganmu udah tayang!');
    }
  }

  /// Posts whose like is on its way to the server, so a quick second tap
  /// cannot send a contradicting request.
  final Set<String> _liking = {};

  void _replace(String id, FeedPost Function(FeedPost) change) {
    final index = _posts.indexWhere((item) => item.id == id);
    if (index >= 0) _posts[index] = change(_posts[index]);
  }

  /// The heart answers at once; the server's count replaces ours when it
  /// replies, and a failure puts everything back.
  Future<void> _toggleLike(FeedPost post, {bool onlyLike = false}) async {
    final token = await _requireLogin();
    if (token == null || !mounted) return;
    if (_liking.contains(post.id)) return;
    final current = _posts.firstWhere(
      (item) => item.id == post.id,
      orElse: () => post,
    );
    if (onlyLike && current.likedByMe) return;
    final wasLiked = current.likedByMe;
    _liking.add(post.id);
    setState(() {
      _replace(
        post.id,
        (p) => p.copyWith(
          likedByMe: !wasLiked,
          likeCount: p.likeCount + (wasLiked ? -1 : 1),
        ),
      );
    });
    try {
      final result = await _api.toggleLike(
        postId: post.id,
        currentlyLiked: wasLiked,
        token: token,
      );
      if (!mounted) return;
      setState(() {
        _replace(
          post.id,
          (p) =>
              p.copyWith(likeCount: result.likeCount, likedByMe: result.liked),
        );
      });
    } on FeedApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _replace(
          post.id,
          (p) => p.copyWith(
            likedByMe: wasLiked,
            likeCount: p.likeCount + (wasLiked ? 1 : -1),
          ),
        );
      });
      _handleError(error);
    } finally {
      _liking.remove(post.id);
    }
  }

  Future<void> _deletePost(FeedPost post) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Hapus postingan?',
      message: 'Postingan ini akan dihapus dari Feed.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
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

  void _handleError(FeedApiException error) {
    if (error.statusCode == 401 && mounted) _auth.expire();
    _showMessage(error.message);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _composerBar() => FeedComposerBar(
    name: _auth.user?.displayName,
    avatarUrl: _auth.user?.avatarUrl ?? '',
    onTap: _createPost,
  );

  Widget _buildFeed() {
    if (_loading && _posts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _composerBar(),
          const AppListSkeleton(height: 150, semanticsLabel: 'Memuat Feed'),
        ],
      );
    }
    if (_error != null && _posts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          _composerBar(),
          AppMessageState.error(message: _error!, onRetry: _loadPosts),
        ],
      );
    }
    if (_posts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          _composerBar(),
          const AppMessageState(
            icon: LucideIcons.messagesSquare,
            title: 'Feed masih sepi',
            message:
                'Belum ada postingan. Jadilah yang pertama berbagi cerita!',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: 1 + _posts.length + (_page < _totalPages ? 1 : 0),
      itemBuilder: (context, position) {
        if (position == 0) return _composerBar();
        final index = position - 1;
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
        return FeedPostCard(
          key: ValueKey(post.id),
          post: post,
          onLike: () => _toggleLike(post),
          onDoubleTapLike: () => _toggleLike(post, onlyLike: true),
          onComment: () => _openComments(post),
          onDelete: post.isOwner ? () => _deletePost(post) : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feed')),
      body: RefreshIndicator(onRefresh: _loadPosts, child: _buildFeed()),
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
                  ? const AppListSkeleton(
                      count: 3,
                      height: 64,
                      semanticsLabel: 'Memuat komentar',
                    )
                  : _error != null && _comments.isEmpty
                  ? Center(child: Text(_error!))
                  : _comments.isEmpty
                  ? const AppMessageState(
                      icon: LucideIcons.messageCircle,
                      title: 'Belum ada komentar',
                      message: 'Jadi yang pertama nanggepin, yuk.',
                    )
                  : ListView(
                      children: [
                        for (final comment in _comments)
                          FeedCommentTile(comment: comment),
                      ],
                    ),
            ),
            if (_error != null && _comments.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.tertiary900),
                ),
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
