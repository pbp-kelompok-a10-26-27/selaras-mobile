import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';

enum ChallengeToastType { success, info, warning }

/// Floating SELARAS-styled feedback toast scoped to the Challenges module.
/// Kept local so Challenges does not depend on internal widgets of `accounts/`.
void showChallengeToast(
  ScaffoldMessengerState messenger, {
  required String title,
  required String message,
  ChallengeToastType type = ChallengeToastType.success,
}) {
  final (IconData icon, Color accent) = switch (type) {
    ChallengeToastType.success => (
      LucideIcons.circleCheck,
      AppColors.primary600,
    ),
    ChallengeToastType.info => (LucideIcons.info, AppColors.secondary400),
    ChallengeToastType.warning => (LucideIcons.triangleAlert, AppColors.orange),
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        backgroundColor: AppColors.neutral50,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.neutral400),
        ),
        content: Row(
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary900,
                    ),
                  ),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.neutral900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
}

/// Reusable empty/error card for Challenges lists and detail views.
class ChallengeStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool isError;

  const ChallengeStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg = isError ? AppColors.tertiary200 : AppColors.primary100;
    final badgeFg = isError ? AppColors.tertiary900 : AppColors.secondary700;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 24, color: badgeFg),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppFonts.heading.copyWith(
              fontSize: 19,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.neutral900,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon ?? LucideIcons.refreshCw, size: 16),
              label: Text(actionLabel!),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary700,
                foregroundColor: AppColors.neutral50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
