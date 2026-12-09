import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../state/auth_controller.dart';
import '../state/auth_scope.dart';
import '../utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../widgets/auth_switch_link.dart';
import '../widgets/auth_scaffold.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import 'auth_form_mixin.dart';

/// Argument telling the register page it was opened from the sign-in page.
const String openedFromLogin = 'from-login';

/// Sign in with username and password.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with AuthFormMixin {
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final valid = validate({
      'username': AuthValidators.requiredField(
        _username.text,
        'Isi username kamu.',
      ),
      'password': _password.text.isEmpty ? 'Isi kata sandi kamu.' : null,
    });
    if (!valid) return;

    final auth = AuthScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await submit(
      () =>
          auth.login(username: _username.text.trim(), password: _password.text),
      fields: {'username', 'password'},
    );
    if (!ok) return;

    TextInput.finishAutofillContext();
    navigator.popUntil((route) => route.isFirst);
    showToast(
      messenger,
      title: 'Kamu udah masuk',
      message: 'Senang ketemu lagi, ${auth.user?.name ?? ''}!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    // As the first page there is nowhere to go back to, so offer guest browsing
    final isGate =
        auth.status == AuthStatus.signedOut && !Navigator.of(context).canPop();

    return AuthScaffold(
      icon: LucideIcons.leaf,
      eyebrow: 'Gaya hidup berkelanjutan',
      tagline:
          'Lanjutkan perjalananmu menuju hidup yang lebih tenang dan sadar.',
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeading(
              title: 'Selamat datang lagi!',
              subtitle: 'Masuk ke akun SELARAS kamu untuk melanjutkan.',
            ),
            FormBanner(
              message: formError == null ? auth.notice : null,
              tone: BannerTone.info,
            ),
            FormBanner(message: formError),
            Shake(
              trigger: rejections,
              child: Column(
                children: [
                  AppTextField(
                    key: const Key('login-username'),
                    controller: _username,
                    label: 'Username',
                    icon: LucideIcons.user,
                    enabled: !submitting,
                    errorText: fieldErrors['username'],
                    autofillHints: const [AutofillHints.username],
                    onChanged: (_) => clearError('username'),
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    key: const Key('login-password'),
                    controller: _password,
                    label: 'Kata sandi',
                    icon: LucideIcons.lock,
                    isPassword: true,
                    enabled: !submitting,
                    errorText: fieldErrors['password'],
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onChanged: (_) => clearError('password'),
                    onSubmitted: _signIn,
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: submitting
                    ? null
                    : () => Navigator.pushNamed(
                        context,
                        AppRoutes.forgotPassword,
                      ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary600,
                ),
                child: const Text(
                  'Lupa kata sandi?',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 6),
            AppButton(
              label: 'Masuk',
              iconRight: LucideIcons.arrowRight,
              loading: submitting,
              onPressed: _signIn,
            ),
            const SizedBox(height: 22),
            const Divider(color: AppColors.neutral400),
            const SizedBox(height: 10),
            AuthSwitchLink(
              prompt: 'Belum punya akun?',
              action: 'Daftar sekarang',
              onPressed: submitting
                  ? null
                  : () => Navigator.pushNamed(
                      context,
                      AppRoutes.register,
                      arguments: openedFromLogin,
                    ),
            ),
            if (isGate)
              TextButton(
                onPressed: submitting ? null : auth.continueAsGuest,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.neutral900,
                ),
                child: const Text('Jelajahi dulu tanpa akun'),
              ),
          ],
        ),
      ),
    );
  }
}
