import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/user_avatar.dart';
import '../models/feed_post.dart';

/// A post laid out like Instagram's: who, the photos (swipe through them,
/// double-tap to like), the actions, how many liked, then the caption and a
/// way into the comments.
class FeedPostCard extends StatefulWidget {
  /// Captions longer than this fold until "selengkapnya".
  static const foldAfter = 140;

  final FeedPost post;
  final VoidCallback onLike;

  /// A double tap on a photo; it must only ever add a like.
  final VoidCallback onDoubleTapLike;
  final VoidCallback onComment;
  final VoidCallback? onDelete;

  const FeedPostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onDoubleTapLike,
    required this.onComment,
    this.onDelete,
  });

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  int _page = 0;
  bool _expanded = false;

  @override
  void dispose() {
    _pages.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _doubleTap() {
    _burst.forward(from: 0);
    widget.onDoubleTapLike();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    return Container(
      key: Key('post-${post.id}'),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: AppColors.neutralBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.neutral400),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(post),
          if (post.images.isNotEmpty) _photos(post),
          _actions(post),
          _likes(post),
          _caption(post),
          _commentsLink(post),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text(
              relativeTime(post.createdAt),
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(FeedPost post) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
    child: Row(
      children: [
        UserAvatar(name: post.author, imageUrl: post.authorAvatarUrl, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary900,
                ),
              ),
              if (post.authorUsername.isNotEmpty)
                Text(
                  '@${post.authorUsername}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              if (post.challengeTitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.leaf,
                        size: 12,
                        color: AppColors.secondary600,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          post.challengeTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondary600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (widget.onDelete != null)
          PopupMenuButton<String>(
            key: Key('post-menu-${post.id}'),
            tooltip: 'Lainnya',
            icon: const Icon(LucideIcons.ellipsis),
            onSelected: (_) => widget.onDelete!(),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'delete', child: Text('Hapus postingan')),
            ],
          ),
      ],
    ),
  );

  Widget _photos(FeedPost post) {
    final many = post.images.length > 1;
    return AspectRatio(
      aspectRatio: 1,
      child: GestureDetector(
        key: Key('post-image-${post.id}'),
        onDoubleTap: _doubleTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pages,
              itemCount: post.images.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, i) => AppNetworkImage(post.images[i]),
            ),
            if (many)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${_page + 1}/${post.images.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (many)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < post.images.length; i++)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _page ? Colors.white : Colors.white54,
                        ),
                      ),
                  ],
                ),
              ),
            AnimatedBuilder(
              animation: _burst,
              builder: (context, _) {
                if (!_burst.isAnimating) return const SizedBox.shrink();
                final t = _burst.value;
                return IgnorePointer(
                  child: Center(
                    child: Opacity(
                      opacity: (1 - t).clamp(0, 1),
                      child: Transform.scale(
                        scale: reduceMotion(context)
                            ? 1
                            : 0.6 + 0.8 * Curves.easeOutBack.transform(t),
                        child: const Icon(
                          Icons.favorite,
                          key: Key('like-burst'),
                          size: 96,
                          color: Colors.white,
                          shadows: [
                            Shadow(blurRadius: 16, color: Colors.black38),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(FeedPost post) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
    child: Row(
      children: [
        IconButton(
          tooltip: post.likedByMe ? 'Batal suka' : 'Suka',
          onPressed: widget.onLike,
          icon: AnimatedSwitcher(
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              post.likedByMe ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(post.likedByMe),
              size: 28,
              color: post.likedByMe
                  ? AppColors.tertiary700
                  : AppColors.secondary900,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Komentar',
          onPressed: widget.onComment,
          icon: const Icon(
            Icons.mode_comment_outlined,
            size: 26,
            color: AppColors.secondary900,
          ),
        ),
      ],
    ),
  );

  Widget _likes(FeedPost post) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
    child: Text(
      post.likeCount > 0 ? '${post.likeCount} suka' : 'Jadi yang pertama suka',
      key: Key('post-likes-${post.id}'),
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: AppColors.secondary900,
      ),
    ),
  );

  Widget _caption(FeedPost post) {
    final long = post.content.length > FeedPostCard.foldAfter;
    final folded = long && !_expanded;
    final text = folded
        ? '${post.content.substring(0, FeedPostCard.foldAfter).trimRight()}…'
        : post.content;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: post.authorUsername.isEmpty
                      ? post.author
                      : post.authorUsername,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
                const TextSpan(text: '  '),
                TextSpan(text: text),
              ],
            ),
            style: const TextStyle(height: 1.4, color: AppColors.foreground),
          ),
          if (folded)
            GestureDetector(
              onTap: () => setState(() => _expanded = true),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'selengkapnya',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _commentsLink(FeedPost post) {
    final count = post.commentCount;
    final label = count == 0
        ? 'Tambah komentar…'
        : count == 1
        ? 'Lihat 1 komentar'
        : 'Lihat semua $count komentar';
    return InkWell(
      onTap: widget.onComment,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
        child: Text(label, style: const TextStyle(color: AppColors.textMuted)),
      ),
    );
  }
}
