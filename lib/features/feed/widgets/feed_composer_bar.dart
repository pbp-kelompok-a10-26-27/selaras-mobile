import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/user_avatar.dart';

/// The bar at the top of the feed that opens the post composer, like "What is
/// happening?" on Twitter.
class FeedComposerBar extends StatelessWidget {
  /// `null` for a guest, who is asked to sign in when they tap.
  final String? name;
  final String avatarUrl;
  final VoidCallback onTap;

  const FeedComposerBar({
    super.key,
    required this.name,
    required this.avatarUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        key: const Key('feed-composer-bar'),
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            UserAvatar(name: name ?? '', imageUrl: avatarUrl, size: 40),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Apa kabar hijau hari ini?',
                style: TextStyle(fontSize: 15, color: AppColors.neutral900),
              ),
            ),
            const Icon(
              LucideIcons.image,
              size: 22,
              color: AppColors.secondary600,
            ),
          ],
        ),
      ),
    );
  }
}
