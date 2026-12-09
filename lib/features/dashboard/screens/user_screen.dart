import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/rupiah.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/feedback.dart';
import '../../accounts/data/auth_api.dart';
import '../../accounts/state/auth_scope.dart';
import '../../accounts/utils/dates.dart';
import '../data/admin_api.dart';
import '../models/admin_models.dart';
import '../widgets/admin_widgets.dart';
import 'users_screen.dart';

/// One account: its activity, role and whether it can sign in.
class AdminUserScreen extends StatefulWidget {
  final String userId;

  const AdminUserScreen({super.key, required this.userId});

  @override
  State<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends State<AdminUserScreen> {
  bool _busy = false;

  String get _path => 'users/${widget.userId}/';

  Future<void> _change(
    Future<void> Function() reload, {
    required String title,
    required String message,
    required String confirm,
    required Json body,
    bool danger = false,
  }) async {
    final api = AdminApi(AuthScope.of(context));
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: confirm,
      danger: danger,
    );
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    try {
      await api.call('PATCH', _path, body: body);
      showToast(messenger, title: 'Tersimpan', message: 'Akunnya udah diubah.');
    } on AuthException catch (error) {
      if (!error.isUnauthorized) {
        showToast(
          messenger,
          type: ToastType.warning,
          title: 'Belum berhasil',
          message: error.message,
        );
      }
    }
    if (!mounted) return;
    await reload();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail pengguna'),
        backgroundColor: AppColors.secondary700,
      ),
      body: AdminLoader<AdminUserDetail>(
        load: () =>
            AdminApi(AuthScope.of(context))
                .get(_path, AdminUserDetail.fromJson),
        builder: (context, detail, reload) => RefreshIndicator(
          color: AppColors.secondary600,
          onRefresh: reload,
          child: AdminPage(
            children: [
              _identity(detail.user),
              const SizedBox(height: 12),
              ..._actions(detail.user, reload),
              const AppSectionTitle('Aktivitas'),
              AdminGrid(
                minWidth: 130,
                children: [
                  AdminMetric(
                    value: '${detail.articlesRead}',
                    label: 'Artikel dibaca',
                  ),
                  AdminMetric(
                    value: '${detail.challengesJoined}',
                    label: 'Challenge diikuti',
                  ),
                  AdminMetric(value: '${detail.posts}', label: 'Postingan'),
                  AdminMetric(value: '${detail.tickets}', label: 'Tiket'),
                  AdminMetric(
                    value: rupiah(detail.donated),
                    label: 'Donasi disetujui',
                  ),
                  AdminMetric(
                    value: '${detail.pendingDonations}',
                    label: 'Donasi menunggu',
                  ),
                ],
              ),
              if (detail.donations.isNotEmpty) ...[
                const AppSectionTitle('Donasi terakhir'),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final donation in detail.donations)
                        AppMenuRow(
                          icon: LucideIcons.handHeart,
                          title: donation.campaign,
                          subtitle:
                              '${rupiah(donation.amount)} · '
                              '${switch (donation.status) {
                                'APPROVED' => 'Disetujui',
                                'REJECTED' => 'Ditolak',
                                _ => 'Menunggu',
                              }}',
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _identity(AdminUser user) {
    final joined = user.joined;
    final seen = user.lastLogin;

    return AppCard(
      child: Column(
        children: [
          UserInitial(user.name),
          const SizedBox(height: 10),
          Text(
            user.name,
            textAlign: TextAlign.center,
            style: adminTitle.copyWith(fontSize: 18),
          ),
          SelectableText(
            '@${user.username}\n${user.email}',
            textAlign: TextAlign.center,
            style: adminMeta,
          ),
          Text(
            [
              if (joined != null) 'Gabung ${formatDate(joined)}',
              seen == null ? 'Belum pernah masuk' : 'Masuk ${formatDate(seen)}',
            ].join(' · '),
            textAlign: TextAlign.center,
            style: adminMeta,
          ),
          if (user.isAdmin || !user.isActive) ...[
            const SizedBox(height: 8),
            UserPills(user),
          ],
        ],
      ),
    );
  }

  List<Widget> _actions(AdminUser user, Future<void> Function() reload) {
    if (user.guard != null) {
      return [FormBanner(message: user.guard, tone: BannerTone.info)];
    }
    return [
      AppButton(
        label: user.isAdmin ? 'Jadikan pengguna biasa' : 'Jadikan admin',
        iconLeft: LucideIcons.shieldCheck,
        variant: AppButtonVariant.outline,
        loading: _busy,
        onPressed: () => _change(
          reload,
          title: 'Ubah peran ${user.name}?',
          message: user.isAdmin
              ? 'Aksesnya ke halaman admin bakal dicabut.'
              : 'Dia bakal bisa mengelola semua isi SELARAS.',
          confirm: user.isAdmin ? 'Ya, cabut akses' : 'Ya, jadikan admin',
          body: {'role': user.isAdmin ? 'user' : 'admin'},
        ),
      ),
      const SizedBox(height: 10),
      AppButton(
        label: user.isActive ? 'Nonaktifkan akun' : 'Aktifkan akun',
        iconLeft: user.isActive ? LucideIcons.userX : LucideIcons.userCheck,
        variant: user.isActive
            ? AppButtonVariant.danger
            : AppButtonVariant.primary,
        loading: _busy,
        onPressed: () => _change(
          reload,
          title: user.isActive
              ? 'Nonaktifkan ${user.name}?'
              : 'Aktifkan ${user.name}?',
          message: user.isActive
              ? 'Dia nggak bisa masuk sampai diaktifkan lagi.'
              : 'Dia bisa masuk lagi seperti biasa.',
          confirm: user.isActive ? 'Ya, nonaktifkan' : 'Ya, aktifkan',
          body: {'is_active': !user.isActive},
          danger: user.isActive,
        ),
      ),
    ];
  }
}
