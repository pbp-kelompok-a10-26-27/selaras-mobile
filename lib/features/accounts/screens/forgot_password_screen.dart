import 'dart:async';

import 'package:flutter/material.dart';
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
import '../widgets/recovery_steps.dart';
import 'auth_form_mixin.dart';

/// Asks for a password reset link, then waits on the "check your email" step.
/// The new password itself is chosen on the web page the emailed link opens.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  /// Seconds before another link can be requested, as on the website.
  static const int resendCooldown = 30;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with AuthFormMixin {
  final _email = TextEditingController();
  bool _prefilled = false;

  /// The address a link was requested for; null while asking.
  String? _sentTo;
  Timer? _timer;
  int _remaining = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilled) {
      _prefilled = true;
      // Signed-in users get their own email filled in
      _email.text = AuthScope.of(context).user?.email ?? '';
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!validate({'email': AuthValidators.email(_email.text)})) return;
    final address = _email.text.trim();
    final ok = await submit(
      () => AuthScope.of(context).api.requestPasswordReset(address),
      fields: {'email'},
    );
    if (!ok || !mounted) return;
    setState(() => _sentTo = address);
    _startCooldown();
  }

  Future<void> _resend() async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await submit(
      () => AuthScope.of(context).api.requestPasswordReset(_sentTo!),
      fields: const {},
    );
    if (!ok || !mounted) return;
    _startCooldown();
    showToast(
      messenger,
      title: 'Tautan dikirim ulang',
      message: 'Cek kotak masuk kamu.',
    );
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _remaining = ForgotPasswordScreen.resendCooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _remaining--);
      if (_remaining <= 0) timer.cancel();
    });
  }

  void _changeEmail() {
    _timer?.cancel();
    setState(() {
      _sentTo = null;
      _remaining = 0;
      formError = null;
    });
  }

  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sentTo != null;
    final signedIn = AuthScope.of(context).isSignedIn;
    final backLabel = signedIn ? 'Kembali ke akun' : 'Kembali ke halaman masuk';

    return AuthScaffold(
      icon: sent ? LucideIcons.mailOpen : LucideIcons.mailCheck,
      eyebrow: 'Pemulihan akun',
      tagline: sent
          ? 'Tautan aman sedang dikirim. Cuma butuh semenit.'
          : 'Lupa itu wajar, kok. Yuk, kembali ke perjalananmu.',
      steps: RecoverySteps(current: sent ? 2 : 1),
      child: AnimatedSwitcher(
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 350),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: sent ? _checkEmail(backLabel) : _request(backLabel),
      ),
    );
  }

  Widget _request(String backLabel) {
    return Column(
      key: const ValueKey('request'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthHeading(
          title: 'Lupa kata sandi?',
          subtitle:
              'Isi email yang kamu pakai saat daftar. Kalau terdaftar, kami '
              'kirim tautan untuk mengatur ulang kata sandi.',
        ),
        FormBanner(message: formError),
        Shake(
          trigger: rejections,
          child: AppTextField(
            key: const Key('reset-email'),
            controller: _email,
            label: 'Alamat email',
            icon: LucideIcons.mail,
            enabled: !submitting,
            errorText: fieldErrors['email'],
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onChanged: (_) => clearError('email'),
            onSubmitted: _send,
          ),
        ),
        const SizedBox(height: 20),
        AppButton(
          label: 'Kirim tautan',
          iconRight: LucideIcons.send,
          loading: submitting,
          onPressed: _send,
        ),
        const SizedBox(height: 20),
        const FormBanner(
          tone: BannerTone.info,
          message:
              'Tautan cuma bisa dipakai sekali dan ada batas waktunya. Cek '
              'folder spam kalau belum masuk dalam beberapa menit.',
        ),
        AuthSwitchLink(
          prompt: 'Sudah ingat?',
          action: backLabel,
          onPressed: submitting ? null : _back,
        ),
      ],
    );
  }

  Widget _checkEmail(String backLabel) {
    const tips = <(IconData, String)>[
      (LucideIcons.timer, 'Biasanya masuk dalam beberapa menit.'),
      (LucideIcons.inbox, 'Belum ada? Cek folder spam atau promosi.'),
      (
        LucideIcons.shieldCheck,
        'Tautan cuma bisa dipakai sekali. Kalau kamu nggak memintanya, '
            'abaikan saja emailnya.',
      ),
    ];

    return Column(
      key: const ValueKey('sent'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthHeading(
          title: 'Cek kotak masuk kamu',
          subtitle:
              'Kalau $_sentTo terdaftar, kami sudah mengirim tautan untuk '
              'mengatur ulang kata sandi. Buat kata sandi baru lewat tautan '
              'itu, lalu masuk lagi di sini.',
        ),
        FormBanner(message: formError),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.neutral300,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.neutral400),
          ),
          child: Column(
            children: [
              for (final (index, tip) in tips.indexed)
                Reveal(
                  delay: Duration(milliseconds: 150 + index * 120),
                  offset: 12,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(tip.$1, size: 17, color: AppColors.secondary400),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            tip.$2,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.secondary700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AppButton(
          label: backLabel,
          iconLeft: LucideIcons.logIn,
          onPressed: _back,
        ),
        const SizedBox(height: 12),
        AppButton(
          label: _remaining > 0
              ? 'Kirim ulang dalam $_remaining detik'
              : 'Kirim ulang tautan',
          iconLeft: LucideIcons.refreshCw,
          variant: AppButtonVariant.outline,
          loading: submitting,
          onPressed: _remaining > 0 ? null : _resend,
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: submitting ? null : _changeEmail,
          style: TextButton.styleFrom(foregroundColor: AppColors.neutral900),
          child: const Text('Pakai email lain'),
        ),
      ],
    );
  }
}
