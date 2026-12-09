import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/user_avatar.dart';
import '../models/home_data.dart';
import 'home_cards.dart';

/// "Feed terpopuler": the posts people liked and commented on most, as cards
/// to scroll through. Tapping one opens the feed.
class PopularFeeds extends StatelessWidget {
  /// How many to show at most.
  static const limit = 5;

  final List<TrendingFeed> feeds;
  final VoidCallback onOpen;

  const PopularFeeds({super.key, required this.feeds, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    if (feeds.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('popular-feeds'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionTitle(
          'Feed terpopuler',
          actionLabel: 'Semua',
          onAction: onOpen,
        ),
        CardRail(
          width: 260,
          children: [
            for (final feed in feeds.take(limit))
              _FeedCard(feed: feed, onTap: onOpen),
          ],
        ),
      ],
    );
  }
}

class _FeedCard extends StatelessWidget {
  final TrendingFeed feed;
  final VoidCallback onTap;

  const _FeedCard({required this.feed, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                name: feed.authorName,
                imageUrl: feed.authorAvatarUrl,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feed.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary900,
                      ),
                    ),
                    if (feed.authorUsername.isNotEmpty)
                      Text(
                        '@${feed.authorUsername}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.neutral900,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            feed.excerpt,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(height: 1.4, color: AppColors.foreground),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Count(
                icon: LucideIcons.heart,
                count: feed.likeCount,
                label: 'disukai',
              ),
              const SizedBox(width: 16),
              _Count(
                icon: LucideIcons.messageCircle,
                count: feed.commentCount,
                label: 'komentar',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final IconData icon;
  final int count;
  final String label;

  const _Count({required this.icon, required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count $label',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.tertiary700),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary800,
            ),
          ),
        ],
      ),
    );
  }
}
