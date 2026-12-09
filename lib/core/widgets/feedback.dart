import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import 'motion.dart';

enum BannerTone { error, info }

/// Inline message above or below a form. Grows in and out; `null` or an empty
/// [message] hides it.
class FormBanner extends StatelessWidget {
  final String? message;
  final BannerTone tone;
  final IconData? icon;

  const FormBanner({
    super.key,
    required this.message,
    this.tone = BannerTone.error,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final error = tone == BannerTone.error;
    final text = message ?? '';
    final color = error ? AppColors.tertiary900 : AppColors.secondary700;

    return SmoothSize(
      child: text.isEmpty
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: error ? AppColors.tertiary200 : AppColors.primary100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: error ? AppColors.tertiary300 : AppColors.primary200,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      icon ??
                          (error ? LucideIcons.circleAlert : LucideIcons.info),
                      size: 18,
                      color: color,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

enum ToastType { success, info, warning }

/// The website's toast, as a floating snack bar. Takes the messenger so it can
/// be shown after the calling page is gone.
void showToast(
  ScaffoldMessengerState messenger, {
  required String title,
  required String message,
  ToastType type = ToastType.success,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final (IconData icon, Color accent) = switch (type) {
    ToastType.success => (LucideIcons.circleCheck, AppColors.primary600),
    ToastType.info => (LucideIcons.info, AppColors.secondary400),
    ToastType.warning => (LucideIcons.triangleAlert, AppColors.orange),
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // Longer when there is something to undo. It still leaves by itself,
        // which a snack bar with an action would not do by default.
        duration: Duration(seconds: actionLabel == null ? 4 : 6),
        persist: false,
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: AppColors.secondary600,
                onPressed: () => onAction?.call(),
              ),
        backgroundColor: AppColors.neutral50,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.neutral400),
        ),
        content: Row(
          children: [
            Icon(icon, color: accent, size: 24),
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
