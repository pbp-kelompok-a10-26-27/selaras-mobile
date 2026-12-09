import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/user_avatar.dart';
import '../models/feed_post.dart';

/// A comment and its replies, the way a thread reads on Twitter: the picture
/// on the left, a line running down to the replies, then name, @username and
/// time above what was said.
class FeedCommentTile extends StatelessWidget {
  final FeedComment comment;

  const FeedCommentTile({super.key, required this.comment});

  @override
  Widget build(BuildContext context) {
    final replies = comment.replies;
    return Column(
      children: [
        _Entry(comment: comment, avatarSize: 40, connected: replies.isNotEmpty),
        for (var i = 0; i < replies.length; i++)
          _Entry(
            comment: replies[i],
            avatarSize: 32,
            connected: i < replies.length - 1,
          ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  final FeedComment comment;
  final double avatarSize;

  /// Whether the thread line continues below to the next entry.
  final bool connected;

  const _Entry({
    required this.comment,
    required this.avatarSize,
    required this.connected,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                UserAvatar(
                  name: comment.author,
                  imageUrl: comment.authorAvatarUrl,
                  size: avatarSize,
                ),
                if (connected)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.neutral400,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Wraps instead of overflowing on a narrow screen or big text
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        comment.author,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary900,
                        ),
                      ),
                      if (comment.authorUsername.isNotEmpty)
                        Text(
                          '@${comment.authorUsername}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.neutral800,
                          ),
                        ),
                      Text(
                        '· ${relativeTime(comment.createdAt)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.neutral800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    comment.content,
                    style: const TextStyle(
                      height: 1.4,
                      color: AppColors.foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
