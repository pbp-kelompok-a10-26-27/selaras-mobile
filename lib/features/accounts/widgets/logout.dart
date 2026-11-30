import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../state/auth_scope.dart';
import 'feedback.dart';

/// Asks for confirmation, signs out and returns to the first page, which then
/// shows sign in.
Future<void> confirmAndLogout(BuildContext context) async {
  final auth = AuthScope.of(context);
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.neutral50,
      icon: const Icon(LucideIcons.logOut, color: AppColors.secondary600),
      title: const Text('Keluar dari SELARAS?'),
      content: const Text(
        'Kamu perlu masuk lagi untuk membuka fitur akunmu.',
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: AppColors.neutral900),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.secondary700,
            foregroundColor: AppColors.neutral50,
          ),
          child: const Text('Keluar'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final revoked = await auth.logout();
  navigator.popUntil((route) => route.isFirst);
  showToast(
    messenger,
    type: revoked ? ToastType.success : ToastType.warning,
    title: 'Kamu sudah keluar',
    message: revoked
        ? 'Sampai jumpa lagi!'
        : 'Server tidak terjangkau, jadi sesi di server belum dicabut.',
  );
}
