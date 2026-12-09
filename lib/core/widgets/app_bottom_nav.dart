import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/notifications/state/unread_scope.dart';
import '../constants/app_colors.dart';
import '../navigation/route_names.dart';
import '../navigation/top_level.dart';

/// The destinations always one tap away.
enum AppTab {
  home('Beranda', LucideIcons.house, AppRoutes.home),
  help('Bantuan', LucideIcons.lifeBuoy, AppRoutes.helpdesk),
  notifications('Notifikasi', LucideIcons.bell, AppRoutes.notifications),
  account('Akun', LucideIcons.circleUserRound, AppRoutes.accounts);

  final String label;
  final IconData icon;
  final String route;

  const AppTab(this.label, this.icon, this.route);
}

/// The bottom navigation bar shown on the top-level pages.
class AppBottomNav extends StatelessWidget {
  final AppTab current;

  /// Defaults to opening the tab's page.
  final ValueChanged<AppTab>? onSelected;

  const AppBottomNav({super.key, required this.current, this.onSelected});

  /// The tab's icon, with the unread count on the bell.
  Widget _icon(AppTab tab, Color color, int unread) {
    final icon = Icon(tab.icon, color: color);
    if (tab != AppTab.notifications || unread == 0) return icon;
    return Badge(
      backgroundColor: AppColors.tertiary900,
      textColor: AppColors.neutral50,
      label: Text(
        unread > 99 ? '99+' : '$unread',
        key: const Key('unread-badge'),
        semanticsLabel: '$unread belum dibaca',
      ),
      child: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = UnreadScope.maybeOf(context)?.count ?? 0;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.neutral400)),
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w400,
              color: states.contains(WidgetState.selected)
                  ? AppColors.secondary800
                  : AppColors.neutral800,
            ),
          ),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: AppColors.neutral50,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.primary200,
          selectedIndex: current.index,
          onDestinationSelected: (index) {
            final tab = AppTab.values[index];
            if (tab == current) return;
            if (onSelected != null) {
              onSelected!(tab);
            } else {
              openTopLevel(context, tab.route);
            }
          },
          destinations: [
            for (final tab in AppTab.values)
              NavigationDestination(
                icon: _icon(tab, AppColors.neutral800, unread),
                selectedIcon: _icon(tab, AppColors.secondary800, unread),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}
