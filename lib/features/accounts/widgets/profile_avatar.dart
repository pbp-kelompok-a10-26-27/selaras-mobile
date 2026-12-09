import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../models/app_user.dart';

/// The profile picture (or initials) with the completion ring around it and a
/// camera button to change it.
class ProfileAvatar extends StatelessWidget {
  final AppUser user;

  /// Profile completion, 0 to 100.
  final int percent;
  final VoidCallback? onEdit;
  final double size;

  /// Set when the picture sits on the green header.
  final bool onDark;

  const ProfileAvatar({
    super.key,
    required this.user,
    required this.percent,
    this.onEdit,
    this.size = 84,
    this.onDark = false,
  });

  String get _initials {
    final names = [user.firstName, user.lastName]
        .where((name) => name.isNotEmpty)
        .map((name) => name.characters.first)
        .join();
    return (names.isEmpty ? user.username.characters.take(2).string : names)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = Text(
      _initials,
      // Part of the picture, so it does not grow with the system font size
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: size * 0.3,
        fontWeight: FontWeight.w700,
        color: AppColors.neutral50,
      ),
    );

    final picture = SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: percent / 100,
            strokeWidth: size < 48 ? 2 : 4,
            backgroundColor: onDark
                ? AppColors.secondary400
                : AppColors.neutral400,
            color: onDark ? AppColors.primary300 : AppColors.primary500,
            semanticsLabel: 'Kelengkapan profil',
          ),
          Padding(
            padding: EdgeInsets.all(size < 48 ? 3 : 7),
            child: ClipOval(
              child: ColoredBox(
                color: onDark ? AppColors.primary700 : AppColors.secondary700,
                child: Center(
                  child: user.avatarUrl.isEmpty
                      ? initials
                      : Image.network(
                          user.avatarUrl,
                          width: size,
                          height: size,
                          fit: BoxFit.cover,
                          semanticLabel: 'Foto profil',
                          errorBuilder: (_, _, _) => initials,
                        ),
                ),
              ),
            ),
          ),
          if (onEdit != null)
            const Align(
              alignment: Alignment.bottomRight,
              child: CircleAvatar(
                radius: 13,
                backgroundColor: AppColors.neutral50,
                child: Icon(
                  LucideIcons.camera,
                  size: 15,
                  color: AppColors.secondary800,
                ),
              ),
            ),
        ],
      ),
    );

    if (onEdit == null) return picture;
    // The whole picture is the target, not just the little camera
    return Tooltip(
      message: 'Ganti foto profil',
      child: Semantics(
        button: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onEdit,
          child: picture,
        ),
      ),
    );
  }
}
