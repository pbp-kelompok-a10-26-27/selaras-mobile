import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../models/admin_models.dart';
import '../widgets/admin_list.dart';
import '../widgets/admin_widgets.dart';
import 'user_screen.dart';

/// Every account.
class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengguna'),
        backgroundColor: AppColors.secondary700,
      ),
      body: AdminList<AdminUser>(
        path: 'users/',
        read: AdminUser.fromJson,
        searchHint: 'Cari nama, username, atau email',
        metrics: const [
          AdminMetricSpec('total', 'Total akun'),
          AdminMetricSpec('admins', 'Pengelola'),
          AdminMetricSpec('new_week', 'Baru minggu ini'),
          AdminMetricSpec('inactive', 'Nonaktif'),
        ],
        filters: [
          AdminFilter.any('role', 'Peran', const {
            'admin': 'Admin',
            'user': 'Pengguna biasa',
          }),
          AdminFilter.any('state', 'Akun', const {
            'active': 'Aktif',
            'inactive': 'Nonaktif',
          }),
          const AdminFilter('sort', 'Urutkan', {
            'newest': 'Terbaru',
            'last_login': 'Terakhir masuk',
            'name': 'Nama',
          }),
        ],
        item: (context, user, reload) => AppCard(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => AdminUserScreen(userId: user.id),
              ),
            );
            reload();
          },
          child: Row(
            children: [
              UserInitial(user.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: adminTitle),
                    Text('@${user.username} · ${user.email}', style: adminMeta),
                    if (user.isAdmin || !user.isActive)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: UserPills(user),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UserInitial extends StatelessWidget {
  final String name;

  const UserInitial(this.name, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.secondary700,
      foregroundColor: AppColors.neutral50,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
  );
}

/// Marks admins and switched-off accounts.
class UserPills extends StatelessWidget {
  final AdminUser user;

  const UserPills(this.user, {super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      if (user.isAdmin) const AdminPill(LucideIcons.shieldCheck, 'Pengelola'),
      if (!user.isActive)
        const AdminPill(
          LucideIcons.userX,
          'Nonaktif',
          tint: AppColors.tertiary300,
        ),
    ],
  );
}
