import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/app_quick_action.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/feedback.dart';
import '../models/app_user.dart';
import '../models/profile_summary.dart';
import 'profile_avatar.dart';

/// The forest-green wash behind the account header. White text on every stop
/// is well above 4.5:1.
const LinearGradient accountGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.secondary700, AppColors.secondary500],
);

/// Puts [value] on the clipboard and says so.
Future<void> copyToClipboard(
  BuildContext context,
  String value,
  String what,
) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: value));
  showToast(
    messenger,
    title: '$what kesalin',
    message: 'Tinggal tempel di mana aja.',
  );
}

/// Who is signed in, drawn in white on [accountGradient].
class AccountIdentity extends StatelessWidget {
  final AppUser user;
  final int percent;
  final VoidCallback onPhoto;

  const AccountIdentity({
    super.key,
    required this.user,
    required this.percent,
    required this.onPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProfileAvatar(
          user: user,
          percent: percent,
          onEdit: onPhoto,
          onDark: true,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Body face: names need every character to render
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral50,
                ),
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '@${user.username}',
                      style: const TextStyle(color: AppColors.primary200),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin username',
                    iconSize: 16,
                    color: AppColors.primary200,
                    onPressed: () =>
                        copyToClipboard(context, user.username, 'Username'),
                    icon: const Icon(LucideIcons.copy),
                  ),
                ],
              ),
              Text(
                user.email,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.neutral50,
                ),
              ),
              const SizedBox(height: 8),
              _RoleChip(admin: user.isAdmin),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  final bool admin;

  const _RoleChip({required this.admin});

  @override
  Widget build(BuildContext context) {
    final foreground = admin ? AppColors.tertiary900 : AppColors.secondary900;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: ShapeDecoration(
        color: admin ? AppColors.tertiary300 : AppColors.primary300,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            admin ? LucideIcons.shieldCheck : LucideIcons.leaf,
            size: 13,
            color: foreground,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              admin ? 'Admin' : 'Member',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The card that overlaps the header: profile progress on top, the four most
/// used actions underneath.
class WalletCard extends StatelessWidget {
  /// `null` while loading or when loading failed.
  final ProfileSummary? summary;
  final bool loading;
  final ValueChanged<String> onFill;
  final VoidCallback onEdit;
  final VoidCallback onPhoto;
  final VoidCallback onBadges;
  final VoidCallback onPassword;

  const WalletCard({
    super.key,
    required this.summary,
    required this.loading,
    required this.onFill,
    required this.onEdit,
    required this.onPhoto,
    required this.onBadges,
    required this.onPassword,
  });

  @override
  Widget build(BuildContext context) {
    final summary = this.summary;
    final actions = [
      AppQuickAction(
        icon: LucideIcons.pencil,
        label: 'Edit profil',
        onTap: onEdit,
      ),
      AppQuickAction(
        icon: LucideIcons.camera,
        label: 'Ganti foto',
        onTap: onPhoto,
      ),
      AppQuickAction(
        icon: LucideIcons.award,
        label: 'Lencana',
        onTap: onBadges,
      ),
      AppQuickAction(
        icon: LucideIcons.keyRound,
        label: 'Kata sandi',
        onTap: onPassword,
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (summary != null) ...[
            _completion(summary),
            const Divider(height: 24, color: AppColors.neutral400),
          ] else if (loading) ...[
            const AppSkeleton(height: 48),
            const SizedBox(height: 14),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              // Two rows when four names would not fit side by side
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final columns = constraints.maxWidth / scale < 260 ? 2 : 4;
              return Wrap(
                children: [
                  for (final action in actions)
                    SizedBox(
                      width: constraints.maxWidth / columns,
                      child: action,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _completion(ProfileSummary summary) {
    final next = summary.nextStep;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          next == null
              ? 'Profilmu udah lengkap. Mantap!'
              : 'Profilmu ${summary.percent}% lengkap',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.secondary900,
          ),
        ),
        const SizedBox(height: 8),
        AppProgressBar(
          value: summary.percent / 100,
          label: 'Kelengkapan profil',
        ),
        if (next != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => onFill(next.field),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.secondary600,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(48, 44),
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(LucideIcons.arrowRight, size: 16),
              label: Text(
                next.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}
