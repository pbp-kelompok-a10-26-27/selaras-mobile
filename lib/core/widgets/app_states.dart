import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import 'app_button.dart';
import 'motion.dart';

/// Nothing to show, or something went wrong: say which, and what to do next.
class AppMessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppMessageState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  /// Loading failed: show why and let the user try again.
  const AppMessageState.error({
    super.key,
    required this.message,
    required VoidCallback onRetry,
    this.title = 'Gagal memuat',
    String retryLabel = 'Coba lagi',
  }) : icon = LucideIcons.wifiOff,
       actionLabel = retryLabel,
       onAction = onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primary200,
            child: Icon(icon, size: 28, color: AppColors.secondary700),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.5, color: AppColors.neutral900),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            AppButton(
              label: actionLabel!,
              size: AppButtonSize.small,
              expand: false,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// A gently pulsing placeholder the size of the content still loading.
class AppSkeleton extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const AppSkeleton({
    super.key,
    required this.height,
    this.width,
    this.radius = 14,
  });

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => Container(
        height: widget.height,
        width: widget.width ?? double.infinity,
        decoration: BoxDecoration(
          color: Color.lerp(
            AppColors.neutral400,
            AppColors.primary100,
            _pulse.value,
          ),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Card-sized placeholders shown while a list or page loads.
class AppListSkeleton extends StatelessWidget {
  final int count;
  final double height;

  /// Read out by screen readers while loading.
  final String semanticsLabel;

  const AppListSkeleton({
    super.key,
    this.count = 3,
    this.height = 110,
    this.semanticsLabel = 'Memuat',
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppSkeleton(height: height),
            ),
        ],
      ),
    );
  }
}
