import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

/// A picture from the web, with a calm placeholder while there is none.
class AppNetworkImage extends StatelessWidget {
  final String? url;
  final IconData placeholder;

  const AppNetworkImage(
    this.url, {
    super.key,
    this.placeholder = LucideIcons.leaf,
  });

  @override
  Widget build(BuildContext context) {
    final empty = ColoredBox(
      color: AppColors.primary200,
      child: Center(
        child: Icon(placeholder, size: 28, color: AppColors.secondary600),
      ),
    );
    final uri = Uri.tryParse(url ?? '');
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return empty;
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => empty,
    );
  }
}
