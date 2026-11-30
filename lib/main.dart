import 'dart:async';

import 'package:flutter/material.dart';

import 'core/navigation/route_names.dart';
import 'core/theme/app_fonts.dart';
import 'core/theme/app_theme.dart';
import 'features/accounts/screens/accounts_screen.dart';
import 'features/accounts/screens/auth_gate.dart';
import 'features/accounts/screens/change_password_screen.dart';
import 'features/accounts/screens/forgot_password_screen.dart';
import 'features/accounts/screens/login_screen.dart';
import 'features/accounts/screens/register_screen.dart';
import 'features/accounts/state/auth_controller.dart';
import 'features/accounts/state/auth_scope.dart';
import 'features/articles/screens/articles_screen.dart';
import 'features/challenges/screens/challenges_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/donations/screens/donations_screen.dart';
import 'features/feed/screens/feed_screen.dart';
import 'features/helpdesk/screens/helpdesk_screen.dart';
import 'features/home/screens/menu_screen.dart';
import 'features/notifications/screens/notifications_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(AppFonts.loadDisplayFont());
  runApp(const SelarasApp());
}

/// Root widget for the SELARAS Mobile application.
class SelarasApp extends StatefulWidget {
  /// Tests pass their own; the app creates one backed by secure storage.
  final AuthController? auth;

  const SelarasApp({super.key, this.auth});

  @override
  State<SelarasApp> createState() => _SelarasAppState();
}

class _SelarasAppState extends State<SelarasApp> {
  late final AuthController _auth = widget.auth ?? AuthController();

  @override
  void initState() {
    super.initState();
    if (_auth.status == AuthStatus.restoring) unawaited(_auth.restore());
  }

  @override
  void dispose() {
    if (widget.auth == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _auth,
      child: MaterialApp(
        title: 'SELARAS Mobile',
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.home,
        routes: {
          AppRoutes.home: (_) => AuthGate(home: (_) => MenuScreen()),
          AppRoutes.login: (_) => const LoginScreen(),
          AppRoutes.register: (_) => const RegisterScreen(),
          AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
          AppRoutes.changePassword: (_) => const ChangePasswordScreen(),
          AppRoutes.accounts: (_) => const AccountsScreen(),
          AppRoutes.articles: (_) => const ArticlesScreen(),
          AppRoutes.challenges: (_) => const ChallengesScreen(),
          AppRoutes.feed: (_) => const FeedScreen(),
          AppRoutes.donations: (_) => const DonationsScreen(),
          AppRoutes.helpdesk: (_) => const HelpdeskScreen(),
          AppRoutes.notifications: (_) => const NotificationsScreen(),
          AppRoutes.dashboard: (_) => const DashboardScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
