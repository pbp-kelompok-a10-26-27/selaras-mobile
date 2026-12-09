/// Named routes for every top-level page. Kept free of imports so the
/// screens can all use them without depending on each other.
class AppRoutes {
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String changePassword = '/change-password';
  static const String accounts = '/accounts';
  static const String personalization = '/personalization';
  static const String editProfile = '/accounts/edit';
  static const String badges = '/accounts/badges';
  static const String articles = '/articles';
  static const String challenges = '/challenges';
  static const String feed = '/feed';
  static const String donations = '/donations';
  static const String helpdesk = '/helpdesk';
  static const String createTicket = '/helpdesk/new';
  static const String ticket = '/helpdesk/ticket';
  static const String notifications = '/notifications';
  static const String dashboard = '/dashboard';
}
