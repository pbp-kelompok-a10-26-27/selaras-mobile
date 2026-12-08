import 'package:flutter/material.dart';

import '../../features/accounts/state/auth_scope.dart';
import '../../features/accounts/widgets/logout.dart';
import '../constants/app_colors.dart';
import '../navigation/route_names.dart';
import '../navigation/top_level.dart';

class _DrawerEntry {
  final IconData icon;
  final String title;
  final String? lead;
  final String route;

  const _DrawerEntry(this.icon, this.title, this.route, {this.lead});
}

/// Centralized navigation drawer for routing across SELARAS Mobile modules.
class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  static const List<_DrawerEntry> _entries = [
    _DrawerEntry(
      Icons.person_outline,
      'Akun Saya',
      AppRoutes.accounts,
      lead: 'Lead: Steven',
    ),
    _DrawerEntry(
      Icons.menu_book_outlined,
      'Articles & Education',
      AppRoutes.articles,
      lead: 'Lead: Callista (Caca)',
    ),
    _DrawerEntry(
      Icons.eco_outlined,
      'Green Challenges',
      AppRoutes.challenges,
      lead: 'Lead: Fayyad',
    ),
    _DrawerEntry(
      Icons.forum_outlined,
      'Community Feed',
      AppRoutes.feed,
      lead: 'Lead: Joel',
    ),
    _DrawerEntry(
      Icons.volunteer_activism_outlined,
      'Green Donations',
      AppRoutes.donations,
      lead: 'Lead: Neisha',
    ),
    _DrawerEntry(
      Icons.support_agent_outlined,
      'Pusat Bantuan',
      AppRoutes.helpdesk,
      lead: 'Lead: Steven',
    ),
    _DrawerEntry(
      Icons.notifications_outlined,
      'Notifikasi',
      AppRoutes.notifications,
    ),
    _DrawerEntry(
      Icons.dashboard_outlined,
      'Dashboard Admin',
      AppRoutes.dashboard,
    ),
  ];

  /// Closes the drawer, then opens [route].
  void _go(BuildContext context, String route) {
    // The page's context outlives the drawer's
    final page = Scaffold.of(context).context;
    Navigator.of(context).pop();
    openTopLevel(page, route);
  }

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.of(context)?.settings.name;
    final user = AuthScope.of(context).user;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.primary500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'SELARAS',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user == null
                      ? 'Sustainable Habit Platform'
                      : 'Hai, ${user.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.home_outlined,
              color: AppColors.secondary500,
            ),
            title: const Text('Home'),
            selected: current == AppRoutes.home,
            onTap: () => _go(context, AppRoutes.home),
          ),
          const Divider(),
          for (final entry in _entries.where(
            // Only admins have a dashboard to manage
            (e) => e.route != AppRoutes.dashboard || (user?.isAdmin ?? false),
          ))
            ListTile(
              leading: Icon(entry.icon, color: AppColors.secondary500),
              title: Text(entry.title),
              subtitle: entry.lead == null
                  ? null
                  : Text(entry.lead!, style: const TextStyle(fontSize: 11)),
              selected: current == entry.route,
              onTap: () => _go(context, entry.route),
            ),
          const Divider(),
          ListTile(
            leading: Icon(
              user == null ? Icons.login : Icons.logout,
              color: AppColors.secondary500,
            ),
            title: Text(user == null ? 'Masuk' : 'Keluar'),
            onTap: () {
              // The page's context outlives the drawer's
              final navigator = Navigator.of(context);
              final page = Scaffold.of(context).context;
              navigator.pop();
              if (user == null) {
                navigator.pushNamed(AppRoutes.login);
              } else {
                confirmAndLogout(page);
              }
            },
          ),
        ],
      ),
    );
  }
}
