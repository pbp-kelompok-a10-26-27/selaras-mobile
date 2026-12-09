import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// A person's picture in a circle, or their initials when there is none (or it
/// will not load), in a colour picked from their name so people look distinct.
class UserAvatar extends StatelessWidget {
  final String name;

  /// Address of the picture; `null` or empty means none.
  final String? imageUrl;
  final double size;

  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 40,
  });

  static const _colors = [
    AppColors.secondary500,
    AppColors.secondary300,
    AppColors.primary700,
    AppColors.tertiary800,
    AppColors.neutral900,
  ];

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    return words.take(2).map((w) => w.characters.first).join().toUpperCase();
  }

  Color get _color =>
      _colors[name.runes.fold(0, (sum, rune) => sum + rune) % _colors.length];

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(imageUrl ?? '');
    final hasPicture =
        uri != null && (uri.isScheme('http') || uri.isScheme('https'));

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ClipOval(
          child: ColoredBox(
            color: _color,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Text(
                    _initials,
                    // Part of the picture, so it does not grow with the font
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: size * 0.38,
                      fontWeight: FontWeight.w700,
                      color: AppColors.neutral50,
                    ),
                  ),
                ),
                if (hasPicture)
                  Image.network(
                    imageUrl!,
                    fit: BoxFit.cover,
                    // The initials underneath stay if it will not load
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
