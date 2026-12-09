import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../models/app_user.dart';
import '../../../core/utils/dates.dart';
import 'account_header.dart';
import 'logout.dart';

/// The "Pengaturan" tab: security, shortcuts, account facts and sign out.
class AccountSettings extends StatelessWidget {
  final AppUser user;

  const AccountSettings({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    void open(String route) => Navigator.pushNamed(context, route);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionTitle('Keamanan'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AppMenuRow(
                icon: LucideIcons.keyRound,
                title: 'Ganti kata sandi',
                subtitle: 'Biar akunmu tetap aman',
                onTap: () => open(AppRoutes.changePassword),
              ),
              if (user.isAdmin)
                AppMenuRow(
                  icon: LucideIcons.layoutDashboard,
                  title: 'Dashboard admin',
                  subtitle: 'Kelola pengguna, konten, dan tiket',
                  onTap: () => open(AppRoutes.dashboard),
                ),
            ],
          ),
        ),
        const AppSectionTitle('Jalan pintas'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (icon, title, route) in const [
                (LucideIcons.trophy, 'Challenge', AppRoutes.challenges),
                (LucideIcons.rss, 'Cerita komunitas', AppRoutes.feed),
                (LucideIcons.handHeart, 'Donasi', AppRoutes.donations),
              ])
                AppMenuRow(icon: icon, title: title, onTap: () => open(route)),
            ],
          ),
        ),
        const AppSectionTitle('Info akun'),
        _Facts(user: user),
        const SizedBox(height: 24),
        AppButton(
          label: 'Keluar',
          iconLeft: LucideIcons.logOut,
          variant: AppButtonVariant.danger,
          onPressed: () => confirmAndLogout(context),
        ),
      ],
    );
  }
}

/// The facts that cannot be edited.
class _Facts extends StatelessWidget {
  final AppUser user;

  const _Facts({required this.user});

  @override
  Widget build(BuildContext context) {
    final joined = user.dateJoined?.toLocal();
    final shortId = user.id.length > 8
        ? '${user.id.substring(0, 8)}…'
        : user.id;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fact('Username', '@${user.username}'),
          _fact('Peran', user.isAdmin ? 'Admin' : 'Pengguna'),
          if (joined != null) _fact('Gabung sejak', formatDate(joined)),
          _fact(
            'ID akun',
            shortId,
            trailing: IconButton(
              tooltip: 'Salin ID akun',
              iconSize: 16,
              color: AppColors.secondary600,
              onPressed: () => copyToClipboard(context, user.id, 'ID akun'),
              icon: const Icon(LucideIcons.copy),
            ),
          ),
        ],
      ),
    );
  }

  /// Label and value wrap onto two lines when they do not fit on one.
  Widget _fact(String label, String value, {Widget? trailing}) =>
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.neutral900,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary900,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      );
}
