import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_backdrop.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_choice_chips.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/motion.dart';
import '../models/badge_collection.dart';
import '../state/auth_scope.dart';
import '../state/profile_controller.dart';
import '../widgets/badge_actions.dart';
import '../widgets/badge_medal.dart';

enum _Filter { all, earned, locked }

/// The badge collection: how the name looks, what is earned and what is left.
class BadgesScreen extends StatefulWidget {
  const BadgesScreen({super.key});

  @override
  State<BadgesScreen> createState() => _BadgesScreenState();
}

class _BadgesScreenState extends State<BadgesScreen> {
  ProfileController? _profile;
  _Filter _filter = _Filter.all;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile != null) return;
    final profile = _profile = ProfileController(AuthScope.of(context));
    WidgetsBinding.instance.addPostFrameCallback((_) => profile.load());
  }

  @override
  void dispose() {
    _profile?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lencana'),
        backgroundColor: AppColors.secondary700,
      ),
      body: ListenableBuilder(
        listenable: profile,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _content(profile),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(ProfileController profile) {
    final badges = profile.badges;
    if (badges == null) {
      if (profile.error != null) {
        return AppMessageState(
          icon: LucideIcons.wifiOff,
          title: 'Lencananya belum kebuka',
          message: profile.error!,
          actionLabel: 'Coba lagi',
          onAction: profile.load,
        );
      }
      return const Column(
        children: [
          AppSkeleton(height: 110),
          SizedBox(height: 12),
          AppSkeleton(height: 56),
          SizedBox(height: 12),
          AppSkeleton(height: 160),
        ],
      );
    }
    if (badges.total == 0) {
      return const AppMessageState(
        icon: LucideIcons.award,
        title: 'Belum ada lencana',
        message: 'Nanti muncul di sini kalau ada challenge berhadiah lencana.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _showcase(badges),
        const SizedBox(height: 16),
        Text(
          'Udah dapet ${badges.earned.length} dari ${badges.total} lencana. '
          'Selesaiin challenge buat nambah koleksi!',
          style: const TextStyle(height: 1.5, color: AppColors.neutral900),
        ),
        const SizedBox(height: 8),
        AppProgressBar(
          value: badges.earned.length / badges.total,
          label: 'Koleksi lencana',
        ),
        if (badges.earned.isNotEmpty) ...[
          const SizedBox(height: 18),
          AppSelectField<int?>(
            label: 'Lencana di samping namamu',
            value: badges.featuredId,
            options: [
              const SheetOption(value: null, label: 'Nggak usah ditampilin'),
              for (final item in badges.earned)
                SheetOption(value: item.id, label: item.badge.name),
            ],
            onChanged: (id) =>
                featureBadge(profile, ScaffoldMessenger.of(context), id),
          ),
        ],
        const SizedBox(height: 14),
        AppChoiceChips<_Filter>(
          options: const {
            _Filter.all: 'Semua',
            _Filter.earned: 'Udah dapet',
            _Filter.locked: 'Belum dapet',
          },
          selected: _filter,
          onSelected: (value) => setState(() => _filter = value),
        ),
        const SizedBox(height: 14),
        _grid(profile, badges),
        if (_filter == _Filter.earned && badges.earned.isEmpty)
          const AppMessageState(
            icon: LucideIcons.sprout,
            title: 'Belum ada nih',
            message: 'Ikut satu challenge dulu, yuk!',
          ),
        if (_filter == _Filter.locked && badges.locked.isEmpty)
          const AppMessageState(
            icon: LucideIcons.trophy,
            title: 'Lengkap!',
            message: 'Semua lencana udah kamu kumpulin. Keren!',
          ),
      ],
    );
  }

  /// A preview of the name as other people see it.
  Widget _showcase(BadgeCollection badges) {
    final featured = badges.featured;
    final name = _profile!.auth.user?.name ?? '';

    return Container(
      key: const Key('badge-showcase'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Text(
            'Begini namamu tampil',
            style: TextStyle(fontSize: 12, color: AppColors.primary200),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 350),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: featured == null
                ? const CircleAvatar(
                    key: ValueKey('none'),
                    radius: 36,
                    backgroundColor: AppColors.secondary600,
                    child: Icon(
                      LucideIcons.award,
                      color: AppColors.primary200,
                      size: 30,
                    ),
                  )
                : BadgeMedal(
                    key: ValueKey(featured.id),
                    badge: featured.badge,
                    size: 72,
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral50,
            ),
          ),
          Text(
            featured?.badge.name ?? 'Belum pasang lencana',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.primary200),
          ),
        ],
      ),
    );
  }

  /// As many columns as fit, from one on a small phone with large text to four
  /// on a tablet.
  Widget _grid(ProfileController profile, BadgeCollection badges) {
    final tiles = [
      if (_filter != _Filter.locked)
        for (final item in badges.earned)
          _tile(
            badge: item.badge,
            detail: item.challengeTitle ?? 'Lencana spesial',
            featured: item.id == badges.featuredId,
            onTap: () => showEarnedBadge(context, profile, item),
          ),
      if (_filter != _Filter.earned)
        for (final item in badges.locked)
          _tile(
            badge: item.badge,
            detail: item.challengeTitles.isEmpty
                ? item.badge.description
                : 'Dapetin di “${item.challengeTitles.first}”',
            locked: true,
            onTap: () => showLockedBadge(context, item),
          ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final columns = (constraints.maxWidth ~/ (150 * scale)).clamp(1, 4);
        final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (index, tile) in tiles.indexed)
              SizedBox(
                width: width,
                child: Reveal(
                  offset: 16,
                  delay: Duration(milliseconds: 40 * index.clamp(0, 8)),
                  child: tile,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _tile({
    required BadgeInfo badge,
    required String detail,
    required VoidCallback onTap,
    bool locked = false,
    bool featured = false,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        // Room for two lines of detail, so cards in a row look level
        constraints: const BoxConstraints(minHeight: 128),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                BadgeMedal(badge: badge, size: 60, locked: locked),
                if (locked || featured)
                  Positioned(
                    right: -6,
                    bottom: -2,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: featured
                          ? AppColors.secondary700
                          : AppColors.neutral50,
                      child: Icon(
                        featured ? LucideIcons.check : LucideIcons.lock,
                        size: 13,
                        color: featured
                            ? AppColors.neutral50
                            : AppColors.neutral900,
                        semanticLabel: featured ? 'Terpasang' : 'Belum terbuka',
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.secondary900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.neutral900),
            ),
          ],
        ),
      ),
    );
  }
}
