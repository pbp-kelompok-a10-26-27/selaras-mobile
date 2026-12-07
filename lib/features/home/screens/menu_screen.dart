import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/left_drawer.dart';
import '../../accounts/state/auth_scope.dart';
import '../../accounts/widgets/logout.dart';
import '../models/item_homepage.dart';
import '../widgets/item_card.dart';

/// Main Dashboard / Home Screen for SELARAS Mobile.
/// Implements Tutorial 08 patterns (StatelessWidget, InfoCard, and GridView of ItemCards).
class MenuScreen extends StatelessWidget {
  MenuScreen({super.key});

  // Project and course identification attributes
  final String group = "Group A10";
  final String appTitle = "SELARAS Mobile";
  final String term = "PBP Gasal 26/27";

  // Action buttons representing each SELARAS module
  final List<ItemHomepage> items = [
    ItemHomepage(
      "Akun",
      Icons.person,
      color: AppColors.primary700,
      route: AppRoutes.accounts,
    ),
    ItemHomepage(
      "Articles",
      Icons.menu_book,
      color: AppColors.primary500,
      route: AppRoutes.articles,
    ),
    ItemHomepage(
      "Challenges",
      Icons.eco,
      color: AppColors.secondary500,
      route: AppRoutes.challenges,
    ),
    ItemHomepage(
      "Feed",
      Icons.forum,
      color: AppColors.secondary600,
      route: AppRoutes.feed,
    ),
    ItemHomepage(
      "Donations",
      Icons.volunteer_activism,
      color: AppColors.tertiary500,
      route: AppRoutes.donations,
    ),
    ItemHomepage(
      "Help Desk",
      Icons.support_agent,
      color: AppColors.secondary700,
      route: AppRoutes.helpdesk,
    ),
    ItemHomepage(
      "Notifications",
      Icons.notifications,
      color: AppColors.primary800,
      route: AppRoutes.notifications,
    ),
    ItemHomepage(
      "Dashboard",
      Icons.dashboard,
      color: AppColors.secondary800,
      route: AppRoutes.dashboard,
    ),
  ];

  /// The last card: sign out, or sign in while browsing as a guest.
  static ItemHomepage _sessionItem(bool signedIn) => signedIn
      ? ItemHomepage(
          "Keluar",
          Icons.logout,
          color: const Color(0xFFC0392B),
          onTap: confirmAndLogout,
        )
      : ItemHomepage(
          "Masuk",
          Icons.login,
          color: AppColors.primary600,
          route: AppRoutes.login,
        );

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SELARAS',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1),
        ),
      ),
      drawer: const LeftDrawer(),
      bottomNavigationBar: const AppBottomNav(current: AppTab.home),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Row displaying three InfoCards following Tutorial 08
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Flexible(
                    child: InfoCard(title: 'Cohort', content: group),
                  ),
                  Flexible(
                    child: InfoCard(title: 'Application', content: appTitle),
                  ),
                  Flexible(
                    child: InfoCard(title: 'Course', content: term),
                  ),
                ],
              ),
              const SizedBox(height: 24.0),

              // Welcome banner section
              Center(
                child: Column(
                  children: const [
                    Text(
                      'Welcome to SELARAS Mobile',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18.0,
                        color: AppColors.foreground,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Empowering sustainable living habits through seamless everyday actions.',
                      style: TextStyle(
                        fontSize: 13.0,
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10.0),
              Text(
                user == null
                    ? 'Kamu lagi mampir sebagai tamu'
                    : 'Masuk sebagai ${user.name}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary500,
                ),
              ),
              const SizedBox(height: 16.0),

              // GridView containing interactive ItemCards in a 3-column layout
              GridView.count(
                primary: false,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 12),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                crossAxisCount: 3,
                children: [...items, _sessionItem(user != null)].map((
                  ItemHomepage item,
                ) {
                  return ItemCard(item);
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
