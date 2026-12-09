import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../data/auth_api.dart';
import '../models/badge_collection.dart';
import '../state/profile_controller.dart';
import '../../../core/utils/dates.dart';
import 'badge_medal.dart';

/// Shows [earnedBadgeId] beside the name (`null` hides it), offering to undo.
/// It needs no [BuildContext], so "Batalkan" works after the page is gone.
Future<void> featureBadge(
  ProfileController profile,
  ScaffoldMessengerState messenger,
  int? earnedBadgeId, {
  bool offerUndo = true,
}) async {
  try {
    final previous = await profile.setFeatured(earnedBadgeId);
    showToast(
      messenger,
      title: earnedBadgeId == null
          ? 'Lencana disembunyiin'
          : 'Lencana kepasang',
      message: earnedBadgeId == null
          ? 'Namamu tampil tanpa lencana.'
          : 'Sekarang tampil di samping namamu.',
      actionLabel: offerUndo ? 'Batalkan' : null,
      onAction: () =>
          featureBadge(profile, messenger, previous, offerUndo: false),
    );
  } on AuthException catch (error) {
    // An ended session has its own message on the sign-in page
    if (error.isUnauthorized) return;
    showToast(
      messenger,
      type: ToastType.warning,
      title: 'Belum kesimpan',
      message: error.message,
    );
  }
}

/// The details of a badge the user has, with the choice to show or hide it.
Future<void> showEarnedBadge(
  BuildContext context,
  ProfileController profile,
  EarnedBadge item,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final featured = profile.badges?.featuredId == item.id;

  final choose = await showAppSheet<bool>(
    context,
    title: item.badge.name,
    builder: (context) => _Details(
      badge: item.badge,
      note: [
        ?item.challengeTitle,
        if (item.awardedAt != null)
          'Didapat ${formatDate(item.awardedAt!.toLocal())}',
      ].join(' · '),
      action: AppButton(
        label: featured ? 'Sembunyiin dari nama' : 'Pasang di samping nama',
        variant: featured ? AppButtonVariant.outline : AppButtonVariant.primary,
        onPressed: () => Navigator.pop(context, true),
      ),
    ),
  );
  if (choose == true) {
    await featureBadge(profile, messenger, featured ? null : item.id);
  }
}

/// How to get a badge that is still locked.
Future<void> showLockedBadge(BuildContext context, LockedBadge item) async {
  final navigator = Navigator.of(context);

  final search = await showAppSheet<bool>(
    context,
    title: item.badge.name,
    builder: (context) => _Details(
      badge: item.badge,
      locked: true,
      note: item.challengeTitles.isEmpty
          ? 'Belum terbuka'
          : 'Selesaiin “${item.challengeTitles.join('”, “')}” buat dapetin ini.',
      action: AppButton(
        label: 'Cari challenge',
        onPressed: () => Navigator.pop(context, true),
      ),
    ),
  );
  if (search == true) await navigator.pushNamed(AppRoutes.challenges);
}

class _Details extends StatelessWidget {
  final BadgeInfo badge;
  final bool locked;
  final String note;
  final Widget action;

  const _Details({
    required this.badge,
    required this.note,
    required this.action,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          // The medal pops in
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion(context) ? 1 : 0.5, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: BadgeMedal(badge: badge, size: 96, locked: locked),
          ),
        ),
        const SizedBox(height: 14),
        Text(badge.description, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          note,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.neutral900),
        ),
        const SizedBox(height: 20),
        action,
      ],
    );
  }
}
