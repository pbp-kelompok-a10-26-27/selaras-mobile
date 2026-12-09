import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/count_up.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../models/badge_collection.dart';
import '../models/profile_summary.dart';
import '../state/profile_controller.dart';
import 'badge_actions.dart';
import 'badge_medal.dart';
import 'profile_icons.dart';

const TextStyle _small = TextStyle(fontSize: 12, color: AppColors.neutral900);
const TextStyle _number = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.w700,
  color: AppColors.secondary900,
);

/// The "Aktivitas" tab: help desk numbers, impact and badges.
class AccountActivity extends StatelessWidget {
  final ProfileSummary summary;
  final BadgeCollection badges;
  final ProfileController profile;

  /// Opens a page that may change these numbers.
  final ValueChanged<String> onOpen;

  const AccountActivity({
    super.key,
    required this.summary,
    required this.badges,
    required this.profile,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final sections = <Widget>[
      const AppSectionTitle('Bantuan kamu'),
      _StatsStrip(
        stats: summary.stats,
        onTap: () => onOpen(AppRoutes.helpdesk),
      ),
      const AppSectionTitle('Dampakmu'),
      _ImpactGrid(impact: summary.impact, onOpen: onOpen),
      AppSectionTitle(
        'Koleksi lencana',
        actionLabel: 'Lihat semua',
        onAction: () => onOpen(AppRoutes.badges),
      ),
      _BadgeCarousel(badges: badges, profile: profile),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, section) in sections.indexed)
          Reveal(
            offset: 16,
            delay: Duration(milliseconds: 50 * index),
            child: section,
          ),
      ],
    );
  }
}

/// Columns that fit [width] at the current font size.
int _columns(
  BuildContext context,
  double width,
  int most, {
  double needs = 280,
}) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  return width / scale < needs ? 1 : most;
}

class _StatsStrip extends StatelessWidget {
  final List<ProfileStat> stats;
  final VoidCallback onTap;

  const _StatsStrip({required this.stats, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Short numbers fit three across even on a 320px phone
          final stacked =
              _columns(
                context,
                constraints.maxWidth,
                stats.length,
                needs: 240,
              ) ==
              1;
          final items = [for (final stat in stats) _stat(stat)];
          return stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: items,
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [for (final item in items) Expanded(child: item)],
                );
        },
      ),
    );
  }

  Widget _stat(ProfileStat stat) => Column(
    children: [
      Icon(profileIcon(stat.icon), size: 20, color: AppColors.secondary600),
      const SizedBox(height: 4),
      CountUp(stat.value, style: _number),
      Text(stat.label, textAlign: TextAlign.center, style: _small),
    ],
  );
}

class _ImpactGrid extends StatelessWidget {
  final Impact impact;
  final ValueChanged<String> onOpen;

  const _ImpactGrid({required this.impact, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _tile(
        icon: LucideIcons.bookOpenCheck,
        tint: AppColors.primary200,
        label: 'Artikel dibaca',
        value: impact.articlesRead,
        note: impact.articlesPublished == 0
            ? 'Terus nambah ilmu'
            : '${impact.articlesPublished} tulisanmu terbit',
        route: AppRoutes.articles,
      ),
      _tile(
        icon: LucideIcons.trophy,
        tint: AppColors.tertiary200,
        label: 'Challenge kelar',
        value: impact.challengesCompleted,
        note: 'dari ${impact.challengesJoined} yang diikutin',
        route: AppRoutes.challenges,
      ),
      _tile(
        icon: LucideIcons.flame,
        tint: Color.alphaBlend(
          AppColors.orange.withValues(alpha: 0.18),
          AppColors.neutral50,
        ),
        label: 'Streak terpanjang',
        value: impact.longestStreak,
        suffix: ' hari',
        note: '${impact.badges} lencana didapat',
        route: AppRoutes.challenges,
      ),
      _tile(
        icon: LucideIcons.handHeart,
        tint: AppColors.secondary100,
        label: 'Kampanye didukung',
        value: impact.campaignsSupported,
        note: 'donasi terverifikasi',
        route: AppRoutes.donations,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = _columns(context, constraints.maxWidth, 2);
            final width = (constraints.maxWidth - 10 * (columns - 1)) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final tile in tiles) SizedBox(width: width, child: tile),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: EdgeInsets.zero,
          child: AppMenuRow(
            icon: LucideIcons.messagesSquare,
            title: 'Di komunitas',
            subtitle:
                '${impact.posts} cerita, ${impact.likesReceived} suka, '
                '${impact.encouragements} komentar penyemangat',
            onTap: () => onOpen(AppRoutes.feed),
          ),
        ),
      ],
    );
  }

  Widget _tile({
    required IconData icon,
    required Color tint,
    required String label,
    required int value,
    required String note,
    required String route,
    String suffix = '',
  }) {
    final radius = BorderRadius.circular(18);
    return Pressable(
      child: Material(
        color: tint,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onOpen(route),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.neutral50,
                      child: Icon(
                        icon,
                        size: 18,
                        color: AppColors.secondary700,
                      ),
                    ),
                    const Icon(
                      LucideIcons.arrowUpRight,
                      size: 16,
                      color: AppColors.secondary600,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                CountUp(value, suffix: suffix, style: _number),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
                Text(note, style: _small),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A swipeable row of medals; each opens its details where you are.
class _BadgeCarousel extends StatelessWidget {
  final BadgeCollection badges;
  final ProfileController profile;

  const _BadgeCarousel({required this.badges, required this.profile});

  @override
  Widget build(BuildContext context) {
    final featured = badges.featured;
    // The featured one first, then the newest, then what is left to unlock
    final earned = [
      ?featured,
      ...badges.earned.where((item) => item.id != featured?.id),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    earned.isEmpty
                        ? 'Belum ada nih. Ikut challenge, yuk!'
                        : 'Ketuk buat lihat detailnya',
                    style: _small,
                  ),
                ),
                Text(
                  '${badges.earned.length}/${badges.total}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in earned)
                  _medal(
                    item.badge,
                    onTap: () => showEarnedBadge(context, profile, item),
                  ),
                for (final item in badges.locked)
                  _medal(
                    item.badge,
                    locked: true,
                    onTap: () => showLockedBadge(context, item),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _medal(
    BadgeInfo badge, {
    required VoidCallback onTap,
    bool locked = false,
  }) {
    return Pressable(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 88,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            children: [
              BadgeMedal(badge: badge, size: 58, locked: locked),
              const SizedBox(height: 6),
              Text(
                badge.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _small,
              ),
              if (locked)
                const Icon(
                  LucideIcons.lock,
                  size: 12,
                  color: AppColors.neutral800,
                  semanticLabel: 'Belum terbuka',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
