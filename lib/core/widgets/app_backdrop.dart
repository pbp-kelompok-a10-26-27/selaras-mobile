import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

/// The forest-green wash behind a module's header. White text on every stop is
/// well above 4.5:1.
const LinearGradient brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.secondary700, AppColors.secondary500],
);

/// The header background: [brandGradient] with a few faint leaves.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    Widget leaf(double size, double turns) => Transform.rotate(
      angle: turns,
      child: Icon(
        LucideIcons.leaf,
        size: size,
        color: AppColors.primary300.withValues(alpha: 0.16),
      ),
    );

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: brandGradient),
          child: Stack(
            children: [
              Positioned(right: -18, top: -10, child: leaf(120, 0.3)),
              Positioned(left: -24, bottom: -14, child: leaf(90, -1.1)),
            ],
          ),
        ),
      ),
    );
  }
}
