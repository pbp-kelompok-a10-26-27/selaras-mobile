import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/rupiah.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_quick_action.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/left_drawer.dart';
import '../../accounts/state/auth_scope.dart';
import '../../accounts/widgets/profile_icons.dart';
import '../data/admin_api.dart';
import '../models/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'content_screens.dart';
import 'feeds_screen.dart';
import 'programs_screen.dart';
import 'tickets_screen.dart';
import 'users_screen.dart';

Color _tint(String tone) => switch (tone) {
  'danger' => AppColors.tertiary300,
  'warning' => AppColors.tertiary200,
  'secondary' => AppColors.secondary100,
  _ => AppColors.primary200,
};

IconData _todoIcon(String name) => switch (name) {
  'newspaper' => LucideIcons.newspaper,
  'user-plus' => LucideIcons.userPlus,
  'message-square-text' => LucideIcons.messageSquareText,
  'user-check' => LucideIcons.userCheck,
  _ => profileIcon(name),
};

/// The admin dashboard: what is waiting, how the week went and every section.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        backgroundColor: AppColors.secondary700,
      ),
      drawer: const LeftDrawer(),
      body: auth.user?.isAdmin ?? false
          ? AdminLoader<Overview>(
              load: () => AdminApi(auth).get('overview/', Overview.fromJson),
              builder: (context, data, reload) =>
                  _OverviewView(data: data, reload: reload),
            )
          : const Center(
              child: SingleChildScrollView(
                child: AppMessageState(
                  icon: LucideIcons.shieldAlert,
                  title: 'Khusus admin',
                  message: 'Halaman ini cuma buat pengelola SELARAS.',
                ),
              ),
            ),
    );
  }
}

class _OverviewView extends StatelessWidget {
  final Overview data;
  final Future<void> Function() reload;

  const _OverviewView({required this.data, required this.reload});

  /// Numbers may have changed by the time the admin comes back.
  Future<void> _open(BuildContext context, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (context.mounted) await reload();
  }

  Widget _target(String key) => switch (key) {
    'unassigned' => const TicketsScreen(assignment: 'unassigned'),
    'mine' => const TicketsScreen(assignment: 'me'),
    'articles' => const ArticlesScreen(status: 'PENDING'),
    _ => const DonationsScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final sections = <(String, IconData, String, Widget, int)>[
      ('users', LucideIcons.users, 'Pengguna', const UsersScreen(), 0),
      (
        'tickets',
        LucideIcons.lifeBuoy,
        'Tiket',
        const TicketsScreen(),
        data.unassigned,
      ),
      ('programs', LucideIcons.trophy, 'Challenge', const ProgramsScreen(), 0),
      (
        'articles',
        LucideIcons.newspaper,
        'Artikel',
        const ArticlesScreen(),
        data.count('articles'),
      ),
      (
        'donations',
        LucideIcons.handHeart,
        'Donasi',
        const DonationsScreen(),
        data.count('donations'),
      ),
      ('feeds', LucideIcons.messagesSquare, 'Feed', const FeedsScreen(), 0),
    ];

    return RefreshIndicator(
      color: AppColors.secondary600,
      onRefresh: reload,
      child: AdminPage(
        children: [
          Text(
            '${data.active} tiket aktif · ${data.mine} kamu pegang · '
            '${data.unassigned} belum diambil',
            style: adminMeta,
          ),
          const AppSectionTitle('Kelola'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 6 : 3;
                return Wrap(
                  runSpacing: 6,
                  children: [
                    for (final (key, icon, label, page, badge) in sections)
                      SizedBox(
                        key: Key('section-$key'),
                        width: constraints.maxWidth / columns,
                        child: AppQuickAction(
                          icon: icon,
                          label: label,
                          badge: badge,
                          onTap: () => _open(context, page),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const AppSectionTitle('Perlu tindakan'),
          if (data.todo.every((item) => item.value == 0))
            const AppCard(
              child: Text(
                'Semua beres. Mantap! 🎉',
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final item in data.todo.where((item) => item.value > 0))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => _open(context, _target(item.key)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: _tint(item.tone),
                        child: Icon(
                          _todoIcon(item.icon),
                          size: 20,
                          color: AppColors.secondary900,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.label, style: adminTitle),
                            if (item.hint != null)
                              Text(
                                '${rupiah(item.hint)} menunggu',
                                style: adminMeta,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${item.value}',
                        style: adminTitle.copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                ),
              ),
          const AppSectionTitle('7 hari terakhir'),
          AdminGrid(
            minWidth: 130,
            children: [
              for (final stat in data.week)
                AdminMetric(
                  icon: _todoIcon(stat.icon),
                  label: stat.label,
                  value: stat.isMoney ? rupiah(stat.value) : '${stat.value}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}
