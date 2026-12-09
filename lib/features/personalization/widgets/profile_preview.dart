import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/user_avatar.dart';

/// How the user will look in SELARAS, updating as they fill in the steps: the
/// picture and name now, then each answer as a chip.
class ProfilePreview extends StatelessWidget {
  final String name;
  final String username;
  final String avatarUrl;

  /// Answers picked so far, shown as chips.
  final List<String> chips;

  /// Tap the picture to change it; `null` leaves it as it is.
  final VoidCallback? onPhotoTap;

  /// Whether to say "Kamu akan ditampilkan seperti ini di SELARAS!".
  final bool showCaption;

  const ProfilePreview({
    super.key,
    required this.name,
    required this.username,
    required this.avatarUrl,
    this.chips = const [],
    this.onPhotoTap,
    this.showCaption = true,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Stack(
      clipBehavior: Clip.none,
      children: [
        UserAvatar(name: name, imageUrl: avatarUrl, size: 64),
        if (onPhotoTap != null)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.secondary700,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.neutral50, width: 2),
              ),
              child: const Icon(
                LucideIcons.camera,
                size: 12,
                color: AppColors.neutral50,
              ),
            ),
          ),
      ],
    );

    return AppCard(
      key: const Key('profile-preview'),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primary200, AppColors.neutral50],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showCaption) ...[
            const Row(
              children: [
                Icon(
                  LucideIcons.sparkles,
                  size: 16,
                  color: AppColors.secondary600,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kamu akan ditampilkan seperti ini di SELARAS!',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              if (onPhotoTap == null)
                avatar
              else
                Semantics(
                  button: true,
                  label: 'Ganti foto profil',
                  child: InkWell(
                    key: const Key('personal-photo'),
                    customBorder: const CircleBorder(),
                    onTap: onPhotoTap,
                    child: avatar,
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary900,
                      ),
                    ),
                    Text(
                      '@$username',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.neutral900),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SmoothSize(
            child: chips.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final chip in chips)
                          Container(
                            key: ValueKey('preview-chip-$chip'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondary700,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              chip,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral50,
                              ),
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
