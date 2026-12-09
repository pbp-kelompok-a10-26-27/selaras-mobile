import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../state/auth_scope.dart';
import '../utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../widgets/auth_switch_link.dart';
import '../widgets/auth_scaffold.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../widgets/password_strength.dart';
import 'auth_form_mixin.dart';
import 'login_screen.dart';
import '../../personalization/screens/personalization_screen.dart';

/// Create a new account (the server always gives it the "user" role).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with AuthFormMixin {
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final valid = validate({
      'username': AuthValidators.username(_username.text),
      'email': AuthValidators.email(_email.text),
      'password': AuthValidators.newPassword(_password.text),
      'password_confirm': AuthValidators.confirmation(
        _confirm.text,
        _password.text,
      ),
    });
    if (!valid) return;

    final auth = AuthScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await submit(
      () => auth.register(
        username: _username.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        passwordConfirm: _confirm.text,
      ),
      fields: {'username', 'email', 'password', 'password_confirm'},
    );
    if (!ok) return;

    TextInput.finishAutofillContext();
    // Beranda stays underneath; the steps lead back to it
    unawaited(
      navigator.pushAndRemoveUntil<void>(
        MaterialPageRoute(
          settings: const RouteSettings(name: AppRoutes.personalization),
          builder: (_) => const PersonalizationScreen(),
        ),
        (route) => route.isFirst,
      ),
    );
    showToast(
      messenger,
      title: 'Yeay, akunmu udah jadi!',
      message: 'Selamat datang di SELARAS, ${auth.user?.username ?? ''}!',
    );
  }

  void _toLogin() {
    if (ModalRoute.of(context)?.settings.arguments == openedFromLogin) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mismatch =
        _confirm.text.isNotEmpty &&
        _confirm.text.length >= _password.text.length &&
        _confirm.text != _password.text;

    return AuthScaffold(
      icon: LucideIcons.sprout,
      eyebrow: 'Gabung komunitas',
      tagline:
          'Mulai perjalananmu bersama ribuan orang yang memilih hidup lebih '
          'berkelanjutan.',
      panelOnRight: true,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeading(
              title: 'Halo, salam kenal!',
              subtitle: 'Mulai bangun kebiasaan baik, satu langkah kecil setiap hari.',
            ),
            FormBanner(message: formError),
            Shake(
              trigger: rejections,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    key: const Key('register-username'),
                    controller: _username,
                    label: 'Username',
                    icon: LucideIcons.user,
                    enabled: !submitting,
                    errorText: fieldErrors['username'],
                    autofillHints: const [AutofillHints.newUsername],
                    onChanged: (_) => clearError('username'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    key: const Key('register-email'),
                    controller: _email,
                    label: 'Alamat email',
                    icon: LucideIcons.mail,
                    enabled: !submitting,
                    errorText: fieldErrors['email'],
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    onChanged: (_) => clearError('email'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    key: const Key('register-password'),
                    controller: _password,
                    label: 'Kata sandi',
                    icon: LucideIcons.lock,
                    isPassword: true,
                    enabled: !submitting,
                    errorText: fieldErrors['password'],
                    autofillHints: const [AutofillHints.newPassword],
                    onChanged: (_) => clearError('password'),
                  ),
                  const SizedBox(height: 10),
                  PasswordStrengthMeter(password: _password.text),
                  const SizedBox(height: 14),
                  AppTextField(
                    key: const Key('register-confirm'),
                    controller: _confirm,
                    label: 'Ulangi kata sandi',
                    icon: LucideIcons.shieldCheck,
                    isPassword: true,
                    enabled: !submitting,
                    errorText:
                        fieldErrors['password_confirm'] ??
                        (mismatch ? 'Kedua kata sandi tidak sama.' : null),
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    onChanged: (_) => clearError('password_confirm'),
                    onSubmitted: _register,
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
            AppButton(
              label: 'Buat akun',
              iconRight: LucideIcons.arrowRight,
              loading: submitting,
              onPressed: _register,
            ),
            const SizedBox(height: 22),
            const Divider(color: AppColors.neutral400),
            const SizedBox(height: 10),
            AuthSwitchLink(
              prompt: 'Sudah punya akun?',
              action: 'Masuk',
              onPressed: submitting ? null : _toLogin,
            ),
          ],
        ),
      ),
    );
  }
}
