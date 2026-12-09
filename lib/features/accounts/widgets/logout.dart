import 'package:flutter/material.dart';

import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/feedback.dart';
import '../state/auth_scope.dart';

/// Asks for confirmation, signs out and returns to the first page, which then
/// shows sign in.
Future<void> confirmAndLogout(BuildContext context) async {
  final auth = AuthScope.of(context);
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showConfirmSheet(
    context,
    title: 'Mau keluar dulu?',
    message: 'Nanti kamu perlu masuk lagi buat buka fitur akunmu.',
    confirmLabel: 'Ya, keluar',
    danger: true,
  );
  if (!confirmed) return;

  final revoked = await auth.logout();
  navigator.popUntil((route) => route.isFirst);
  showToast(
    messenger,
    type: revoked ? ToastType.success : ToastType.warning,
    title: 'Kamu udah keluar',
    message: revoked
        ? 'Sampai ketemu lagi, ya!'
        : 'Servernya lagi nggak kejangkau, jadi sesi di sana belum dicabut.',
  );
}
