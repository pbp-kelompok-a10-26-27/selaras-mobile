import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/challenges_api.dart';
import '../models/challenge.dart';
import '../models/challenge_badge.dart';
import '../models/challenge_history.dart';
import '../state/challenge_history_controller.dart';
import '../utils/challenge_formatters.dart';
import '../widgets/badge_medal.dart';
import '../widgets/challenge_feedback.dart';
import '../widgets/challenge_status_chip.dart';
import '../widgets/my_todos_section.dart';
import '../widgets/progress_bar.dart';
import 'challenge_detail_screen.dart';
import '../../../core/widgets/app_states.dart';

/// User's personal challenge history, summary statistics, and badge collection.
class ChallengeHistoryScreen extends StatefulWidget {
  final ChallengesApi? api;
  final VoidCallback? onMutated;

  const ChallengeHistoryScreen({super.key, this.api, this.onMutated});

  @override
  State<ChallengeHistoryScreen> createState() => _ChallengeHistoryScreenState();
}

class _ChallengeHistoryScreenState extends State<ChallengeHistoryScreen> {
  late final ChallengeHistoryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChallengeHistoryController(
      api: widget.api,
      onUnauthorized: _handleUnauthorized,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.maybeOf(context);
    unawaited(
      _controller.syncAuth(
        token: auth?.token,
        isSignedIn: auth?.isSignedIn ?? false,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    final auth = AuthScope.maybeOf(context);
    if (auth != null && auth.isSignedIn) {
      unawaited(auth.expire());
    }
  }

  Future<void> _toggleFeaturedBadge(UserBadge badge) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final message = await _controller.toggleFeaturedBadge(badge);
      if (!mounted) return;
      showChallengeToast(
        messenger,
        title: 'Lencana diperbarui',
        message: message,
      );
    } on ChallengesException catch (error) {
      if (!mounted) return;
      showChallengeToast(
        messenger,
        type: ChallengeToastType.warning,
        title: 'Gagal memperbarui lencana',
        message: error.message,
      );
    }
  }

  void _openDetail(Challenge challenge) => _openSlug(challenge.slug, challenge);

  void _openSlug(String slug, [Challenge? challenge]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChallengeDetailScreen(
          slug: slug,
          initialChallenge: challenge,
          api: widget.api,
          onMutated: () {
            unawaited(_controller.refresh());
            widget.onMutated?.call();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challenge Saya')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (!_controller.isSignedIn) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ChallengeStateCard(
                    icon: LucideIcons.userRound,
                    title: 'Kamu belum masuk',
                    message:
                        'Masuk untuk memantau progres challenge yang kamu ikuti '
                        'dan mengelola koleksi lencanamu.',
                    actionLabel: 'Masuk sekarang',
                    actionIcon: LucideIcons.logIn,
                    onAction: () =>
                        Navigator.of(context).pushNamed(AppRoutes.login),
                  ),
                ),
              ),
            );
          }

          final history = _controller.history;

          if (_controller.isLoading && history == null) {
            return const SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: AppListSkeleton(
                height: 140,
                semanticsLabel: 'Memuat riwayat',
              ),
            );
          }

          if (history == null) {
            return RefreshIndicator(
              color: AppColors.secondary600,
              onRefresh: _controller.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 36),
                  ChallengeStateCard(
                    icon: LucideIcons.wifiOff,
                    title: 'Gagal memuat riwayat',
                    message:
                        _controller.errorMessage ??
                        'Riwayat challenge belum dapat dimuat saat ini.',
                    actionLabel: 'Coba lagi',
                    actionIcon: LucideIcons.refreshCw,
                    onAction: () => unawaited(_controller.load()),
                    isError: true,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.secondary600,
            onRefresh: _controller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Challenge saya',
                          style: AppFonts.heading.copyWith(
                            fontSize: 26,
                            color: AppColors.foreground,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pantau progresmu, lihat lagi check-in kamu, dan '
                          'kumpulkan lencana.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.neutral900,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _StatsGrid(stats: history.stats),
                        const SizedBox(height: 22),
                        MyTodosSection(api: widget.api, onOpen: _openSlug),
                        _BadgesSection(
                          badges: history.userBadges,
                          updatingBadgeId: _controller.updatingBadgeId,
                          onToggleFeatured: _toggleFeaturedBadge,
                        ),
                        const SizedBox(height: 22),
                        _HistoryTabs(
                          activeTab: _controller.activeTab,
                          isSwitching: _controller.isSwitchingTab,
                          onSelectTab: (tab) =>
                              unawaited(_controller.setTab(tab)),
                        ),
                        const SizedBox(height: 14),
                        _ParticipationsList(
                          participations: history.participations,
                          activeTab: _controller.activeTab,
                          isSwitching: _controller.isSwitchingTab,
                          onOpenDetail: _openDetail,
                          onBrowseChallenges: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final ChallengeHistoryStats stats;

  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: LucideIcons.compass,
                iconBg: AppColors.primary100,
                iconColor: AppColors.primary700,
                label: 'Diikuti',
                value: ChallengeFormatters.number(stats.totalJoined),
                caption: 'challenge',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: LucideIcons.flame,
                iconBg: AppColors.warningSurface,
                iconColor: AppColors.orange,
                label: 'Berjalan',
                value: ChallengeFormatters.number(stats.totalOngoing),
                caption: 'terus semangat',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: LucideIcons.award,
                iconBg: AppColors.secondary100,
                iconColor: AppColors.secondary700,
                label: 'Selesai',
                value: ChallengeFormatters.number(stats.totalCompleted),
                caption: 'tuntas 100%',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: LucideIcons.calendarCheck,
                iconBg: AppColors.primary100,
                iconColor: AppColors.primary700,
                label: 'Check-ins',
                value: ChallengeFormatters.number(stats.totalCheckIns),
                caption: 'hari tercatat',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String caption;

  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral900,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.foreground,
                  ),
                ),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.neutral800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgesSection extends StatelessWidget {
  final List<UserBadge> badges;
  final int? updatingBadgeId;
  final void Function(UserBadge badge) onToggleFeatured;

  const _BadgesSection({
    required this.badges,
    required this.updatingBadgeId,
    required this.onToggleFeatured,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              LucideIcons.award,
              size: 19,
              color: AppColors.secondary500,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Lencana saya',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.heading.copyWith(
                  fontSize: 20,
                  color: AppColors.foreground,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary100,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${badges.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Didapat dari menyelesaikan target challenge. Pilih satu untuk '
          'dipasang sebagai lencana utama di samping namamu.',
          style: TextStyle(fontSize: 12.5, color: AppColors.neutral800),
        ),
        const SizedBox(height: 12),
        if (badges.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.neutral50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.neutral500),
            ),
            child: const Column(
              children: [
                Icon(LucideIcons.award, size: 26, color: AppColors.neutral800),
                SizedBox(height: 8),
                Text(
                  'Belum ada lencana',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Selesaikan challenge yang punya hadiah lencana untuk '
                  'mendapatkan yang pertama.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.neutral800),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < badges.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _UserBadgeTile(
              userBadge: badges[i],
              updating: updatingBadgeId == badges[i].id,
              disabled: updatingBadgeId != null,
              onToggleFeatured: () => onToggleFeatured(badges[i]),
            ),
          ],
      ],
    );
  }
}

class _UserBadgeTile extends StatelessWidget {
  final UserBadge userBadge;
  final bool updating;
  final bool disabled;
  final VoidCallback onToggleFeatured;

  const _UserBadgeTile({
    required this.userBadge,
    required this.updating,
    required this.disabled,
    required this.onToggleFeatured,
  });

  @override
  Widget build(BuildContext context) {
    final awardedText = userBadge.awardedAt != null
        ? 'Didapat ${ChallengeFormatters.shortDate(userBadge.awardedAt!)}'
        : '';
    final subtitleParts = [
      if (awardedText.isNotEmpty) awardedText,
      if (userBadge.challengeTitle != null) userBadge.challengeTitle!,
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: userBadge.isFeatured
              ? AppColors.secondary600
              : AppColors.neutral400,
          width: userBadge.isFeatured ? 1.4 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BadgeMedal(badge: userBadge.badge, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      userBadge.badge.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.foreground,
                      ),
                    ),
                    if (userBadge.isFeatured)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondary700,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'UTAMA',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.neutral50,
                          ),
                        ),
                      ),
                  ],
                ),
                if (userBadge.badge.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    userBadge.badge.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.neutral900,
                    ),
                  ),
                ],
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitleParts.join(' · '),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.neutral800,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: Key('badge-feature-${userBadge.id}'),
                  onPressed: disabled ? null : onToggleFeatured,
                  icon: updating
                      ? const SizedBox.square(
                          dimension: 13,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          userBadge.isFeatured
                              ? LucideIcons.x
                              : LucideIcons.sparkles,
                          size: 13,
                        ),
                  label: Text(
                    userBadge.isFeatured ? 'Lepas utama' : 'Jadikan utama',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.secondary800,
                    side: const BorderSide(color: AppColors.neutral400),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    minimumSize: const Size(0, 30),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTabs extends StatelessWidget {
  final ChallengeHistoryTab activeTab;
  final bool isSwitching;
  final ValueChanged<ChallengeHistoryTab> onSelectTab;

  const _HistoryTabs({
    required this.activeTab,
    required this.isSwitching,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < ChallengeHistoryTab.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  ChoiceChip(
                    key: Key(
                      'history-tab-${ChallengeHistoryTab.values[i].apiValue}',
                    ),
                    label: Text(ChallengeHistoryTab.values[i].label),
                    selected: activeTab == ChallengeHistoryTab.values[i],
                    onSelected: (_) =>
                        onSelectTab(ChallengeHistoryTab.values[i]),
                    selectedColor: AppColors.secondary700,
                    backgroundColor: AppColors.neutral50,
                    side: BorderSide(
                      color: activeTab == ChallengeHistoryTab.values[i]
                          ? AppColors.secondary700
                          : AppColors.neutral400,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: activeTab == ChallengeHistoryTab.values[i]
                          ? AppColors.neutral50
                          : AppColors.secondary900,
                    ),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (isSwitching) ...[
          const SizedBox(width: 8),
          const SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.secondary600,
            ),
          ),
        ],
      ],
    );
  }
}

class _ParticipationsList extends StatelessWidget {
  final List<ChallengeParticipationItem> participations;
  final ChallengeHistoryTab activeTab;
  final bool isSwitching;
  final void Function(Challenge challenge) onOpenDetail;
  final VoidCallback onBrowseChallenges;

  const _ParticipationsList({
    required this.participations,
    required this.activeTab,
    required this.isSwitching,
    required this.onOpenDetail,
    required this.onBrowseChallenges,
  });

  @override
  Widget build(BuildContext context) {
    if (participations.isEmpty) {
      final message = switch (activeTab) {
        ChallengeHistoryTab.ongoing =>
          'Belum ada challenge yang berjalan. Pilih satu hari ini, yuk!',
        ChallengeHistoryTab.completed =>
          'Belum ada challenge yang selesai. Terus lanjut, sekecil apa pun '
              'progresnya tetap berarti.',
        ChallengeHistoryTab.all =>
          'Kamu belum ikut challenge apa pun. Mulai yang pertama sekarang!',
      };
      return ChallengeStateCard(
        icon: LucideIcons.clipboardList,
        title: 'Belum ada challenge di sini',
        message: message,
        actionLabel: 'Cari challenge',
        actionIcon: LucideIcons.arrowRight,
        onAction: onBrowseChallenges,
      );
    }

    return AnimatedOpacity(
      opacity: isSwitching ? 0.65 : 1,
      duration: const Duration(milliseconds: 160),
      child: Column(
        children: [
          for (var i = 0; i < participations.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _ParticipationCard(
              item: participations[i],
              onTap: () => onOpenDetail(participations[i].challenge),
            ),
          ],
        ],
      ),
    );
  }
}

class _ParticipationCard extends StatelessWidget {
  final ChallengeParticipationItem item;
  final VoidCallback onTap;

  const _ParticipationCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final challenge = item.challenge;
    final progress = item.progress;
    final progressText = progress.isMoney
        ? '${ChallengeFormatters.rupiah(progress.current)} dari '
              '${ChallengeFormatters.rupiah(progress.target)}'
        : challenge.goalType == ChallengeGoalType.checkIn
        ? '${ChallengeFormatters.number(progress.current)} dari '
              '${ChallengeFormatters.number(challenge.durationDays)} hari'
        : '${ChallengeFormatters.number(progress.current)} dari '
              '${ChallengeFormatters.number(progress.target)} ${progress.unit}';

    return Material(
      color: AppColors.neutral50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.neutral400),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChallengeMetaPill(
                    icon: item.isCompleted
                        ? LucideIcons.award
                        : LucideIcons.activity,
                    label: item.isCompleted ? 'Selesai' : 'Berjalan',
                    highlighted: item.isCompleted,
                  ),
                  ChallengeMetaPill(
                    icon: ChallengeFormatters.lucideIcon(
                      challenge.goalType.iconName,
                    ),
                    label: challenge.goalType.label,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                challenge.title,
                style: AppFonts.heading.copyWith(
                  fontSize: 19,
                  color: AppColors.foreground,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Progres',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary800,
                      ),
                    ),
                  ),
                  Text(
                    '${progress.percent}%',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ChallengeProgressBar(
                percent: progress.percent,
                height: 7,
                semanticsLabel: 'Progres ${challenge.title}',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    progressText,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral900,
                    ),
                  ),
                  if (item.joinedAt != null)
                    Text(
                      '· Gabung ${ChallengeFormatters.shortDate(item.joinedAt!)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.neutral800,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.neutral400),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.isCompleted ? 'Lihat catatan' : 'Lanjutkan',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      item.isCompleted
                          ? LucideIcons.circleCheck
                          : LucideIcons.arrowRight,
                      size: 15,
                      color: AppColors.secondary700,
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
