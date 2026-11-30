import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../state/auth_scope.dart';
import '../utils/validators.dart';
import '../widgets/auth_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/feedback.dart';
import '../widgets/motion.dart';
import '../widgets/password_strength.dart';
import '../widgets/success_check.dart';
import 'auth_form_mixin.dart';
import 'login_screen.dart';

/// Replace the password of the signed-in account.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen>
    with AuthFormMixin {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _done = false;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// The button waits for the requirements, as on the website.
  bool get _ready =>
      _current.text.isNotEmpty &&
      AuthValidators.newPassword(_password.text) == null &&
      _password.text == _confirm.text;

  Future<void> _save() async {
    if (!_ready) return;
    final auth = AuthScope.of(context);
    final navigator = Navigator.of(context);

    final ok = await submit(
      () => auth.changePassword(
        oldPassword: _current.text,
        newPassword: _password.text,
        newPasswordConfirm: _confirm.text,
      ),
      fields: {'old_password', 'new_password', 'new_password_confirm'},
    );

    if (ok && mounted) {
      TextInput.finishAutofillContext();
      setState(() => _done = true);
    } else if (!auth.isSignedIn) {
      // The token was rejected: back to the start, which shows sign in
      navigator.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Opened without a session (e.g. by a deep link)
    if (!AuthScope.of(context).isSignedIn) return const LoginScreen();

    return AuthScaffold(
      icon: _done ? LucideIcons.partyPopper : LucideIcons.keyRound,
      eyebrow: _done ? 'Beres!' : 'Keamanan akun',
      tagline:
          'Kata sandi yang kuat menjaga progres, cerita, dan donasimu '
          'tetap aman.',
      child: _done ? _success() : _form(),
    );
  }

  Widget _form() {
    final mismatch =
        _confirm.text.isNotEmpty &&
        _confirm.text.length >= _password.text.length &&
        _confirm.text != _password.text;

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeading(
            title: 'Ganti kata sandi',
            subtitle: 'Masukkan kata sandi lama, lalu buat yang baru.',
          ),
          FormBanner(message: formError),
          Shake(
            trigger: rejections,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  key: const Key('change-current'),
                  controller: _current,
                  label: 'Kata sandi saat ini',
                  icon: LucideIcons.lock,
                  isPassword: true,
                  enabled: !submitting,
                  errorText: fieldErrors['old_password'],
                  autofillHints: const [AutofillHints.password],
                  onChanged: (_) => clearError('old_password'),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  key: const Key('change-new'),
                  controller: _password,
                  label: 'Kata sandi baru',
                  icon: LucideIcons.keyRound,
                  isPassword: true,
                  enabled: !submitting,
                  errorText: fieldErrors['new_password'],
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => clearError('new_password'),
                ),
                const SizedBox(height: 10),
                PasswordStrengthMeter(password: _password.text),
                const SizedBox(height: 14),
                AuthTextField(
                  key: const Key('change-confirm'),
                  controller: _confirm,
                  label: 'Ulangi kata sandi baru',
                  icon: LucideIcons.shieldCheck,
                  isPassword: true,
                  enabled: !submitting,
                  errorText:
                      fieldErrors['new_password_confirm'] ??
                      (mismatch ? 'Kedua kata sandi tidak sama.' : null),
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => clearError('new_password_confirm'),
                  onSubmitted: _save,
                ),
                const SizedBox(height: 14),
                PasswordChecklist(
                  password: _password.text,
                  confirmation: _confirm.text,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AuthButton(
            label: 'Simpan kata sandi',
            iconRight: LucideIcons.arrowRight,
            loading: submitting,
            onPressed: _ready ? _save : null,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: submitting
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
            style: TextButton.styleFrom(foregroundColor: AppColors.neutral900),
            child: const Text('Lupa kata sandi lama?'),
          ),
        ],
      ),
    );
  }

  Widget _success() {
    return Column(
      children: [
        const SuccessCheck(),
        const SizedBox(height: 20),
        const AuthHeading(
          textAlign: TextAlign.center,
          title: 'Kata sandi berhasil diganti',
          subtitle:
              'Kamu tetap masuk di perangkat ini. Perangkat lain harus masuk '
              'lagi dengan kata sandi baru.',
        ),
        AuthButton(
          label: 'Selesai',
          iconRight: LucideIcons.arrowRight,
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
    );
  }
}
