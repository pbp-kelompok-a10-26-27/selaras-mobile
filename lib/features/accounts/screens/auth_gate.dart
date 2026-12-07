import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../state/auth_controller.dart';
import '../state/auth_scope.dart';
import '../../../core/widgets/motion.dart';
import 'login_screen.dart';

/// The first page of the app: a splash while the session loads, sign in when
/// there is none, otherwise [home].
class AuthGate extends StatelessWidget {
  final WidgetBuilder home;

  const AuthGate({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    final status = AuthScope.of(context).status;

    return AnimatedSwitcher(
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 400),
      child: switch (status) {
        AuthStatus.restoring => const _Splash(),
        AuthStatus.signedOut => const LoginScreen(),
        AuthStatus.guest || AuthStatus.signedIn => home(context),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary50,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo.png',
              height: 110,
              semanticLabel: 'SELARAS',
            ),
            const SizedBox(height: 24),
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.secondary500,
                semanticsLabel: 'Memuat',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
