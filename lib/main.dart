import 'dart:async';

import 'package:flutter/material.dart';

import 'core/navigation/route_names.dart';
import 'core/navigation/route_observer.dart';
import 'core/theme/app_fonts.dart';
import 'core/theme/app_theme.dart';
import 'features/accounts/screens/accounts_screen.dart';
import 'features/accounts/screens/auth_gate.dart';
import 'features/accounts/screens/badges_screen.dart';
import 'features/accounts/screens/change_password_screen.dart';
import 'features/accounts/screens/edit_profile_screen.dart';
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
import 'features/helpdesk/screens/create_ticket_screen.dart';
import 'features/helpdesk/screens/helpdesk_screen.dart';
import 'features/helpdesk/screens/ticket_detail_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/notifications/screens/notifications_screen.dart';
import 'features/notifications/state/unread_controller.dart';
import 'features/notifications/state/unread_scope.dart';
import 'features/personalization/screens/personalization_screen.dart';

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
  final _navigator = GlobalKey<NavigatorState>();
  late final UnreadController _unread = UnreadController(_auth);
  late final AppLifecycleListener _lifecycle;
  bool _wasSignedIn = false;

  /// A session the server rejected sends the user back to sign in from
  /// whichever page they were on.
  void _onAuthChanged() {
    if (_wasSignedIn && !_auth.isSignedIn && _auth.notice != null) {
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
    _wasSignedIn = _auth.isSignedIn;
  }

  @override
  void initState() {
    super.initState();
    _wasSignedIn = _auth.isSignedIn;
    _auth.addListener(_onAuthChanged);
    // No checking for new notifications while the app is out of sight
    _lifecycle = AppLifecycleListener(
      onHide: _unread.pause,
      onShow: _unread.resume,
    );
    if (_auth.status == AuthStatus.restoring) unawaited(_auth.restore());
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _lifecycle.dispose();
    _unread.dispose();
    if (widget.auth == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _auth,
      child: UnreadScope(
        controller: _unread,
        child: MaterialApp(
          navigatorKey: _navigator,
          navigatorObservers: [routeObserver],
          title: 'SELARAS Mobile',
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.home,
          routes: {
            AppRoutes.home: (_) => AuthGate(home: (_) => const HomeScreen()),
            AppRoutes.login: (_) => const LoginScreen(),
            AppRoutes.register: (_) => const RegisterScreen(),
            AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
            AppRoutes.changePassword: (_) => const ChangePasswordScreen(),
            AppRoutes.accounts: (_) => const AccountsScreen(),
            AppRoutes.personalization: (_) => const PersonalizationScreen(),
            AppRoutes.editProfile: (_) => const EditProfileScreen(),
            AppRoutes.badges: (_) => const BadgesScreen(),
            AppRoutes.articles: (_) => const ArticlesScreen(),
            AppRoutes.challenges: (_) => const ChallengesScreen(),
            AppRoutes.feed: (_) => const FeedScreen(),
            AppRoutes.donations: (_) => const DonationsScreen(),
            AppRoutes.helpdesk: (_) => const HelpdeskScreen(),
            AppRoutes.createTicket: (_) => const CreateTicketScreen(),
            AppRoutes.ticket: (_) => const TicketDetailScreen(),
            AppRoutes.notifications: (_) => const NotificationsScreen(),
            AppRoutes.dashboard: (_) => const DashboardScreen(),
          },
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
