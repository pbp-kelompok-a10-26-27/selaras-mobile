import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/challenges_api.dart';
import '../models/challenge.dart';
import '../models/check_in_record.dart';
import '../state/challenge_detail_controller.dart';
import '../utils/challenge_formatters.dart';
import '../widgets/badge_medal.dart';
import '../widgets/challenge_feedback.dart';
import '../widgets/challenge_status_chip.dart';
import '../widgets/checkin_form_sheet.dart';
import '../widgets/leaderboard_section.dart';
import '../widgets/progress_bar.dart';

/// Full detail screen for a single Green Challenge: description, how it works,
/// participation/progress panel, daily check-in, reward badge, and leaderboard.
class ChallengeDetailScreen extends StatefulWidget {
  final String slug;
  final Challenge? initialChallenge;
  final ChallengesApi? api;
  final VoidCallback? onMutated;
  final void Function(String route)? onNavigateModule;

  const ChallengeDetailScreen({
    super.key,
    required this.slug,
    this.initialChallenge,
    this.api,
    this.onMutated,
    this.onNavigateModule,
  });

  @override
  State<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends State<ChallengeDetailScreen> {
  late final ChallengeDetailController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ChallengeDetailController(
      slug: widget.slug,
      api: widget.api,
      onUnauthorized: _handleUnauthorized,
      onMutated: widget.onMutated,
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

  Future<void> _handleJoin() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final message = await _controller.join();
      if (!mounted) return;
      showChallengeToast(
        messenger,
        title: 'Berhasil bergabung',
        message: message,
      );
    } on ChallengesException catch (error) {
      if (!mounted) return;
      showChallengeToast(
        messenger,
        type: ChallengeToastType.warning,
        title: 'Belum bisa bergabung',
        message: error.message,
      );
    }
  }

  Future<void> _confirmAndLeave(Challenge challenge) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.neutral50,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Keluar dari challenge?',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.foreground,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yakin mau keluar dari “${challenge.title}”?',
              style: const TextStyle(fontSize: 14, color: AppColors.neutral900),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tertiary200,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.tertiary300),
              ),
              child: const Text(
                'Semua check-in dan catatanmu di challenge ini akan terhapus '
                'permanen.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.tertiary900,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            key: const Key('confirm-leave-challenge'),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(LucideIcons.circleX, size: 15),
            label: const Text('Ya, keluar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC0392B),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _controller.leave();
      if (!mounted) return;
      showChallengeToast(
        messenger,
        type: ChallengeToastType.info,
        title: 'Keluar dari challenge',
        message: 'Kamu keluar dari “${challenge.title}”.',
      );
    } on ChallengesException catch (error) {
      if (!mounted) return;
      showChallengeToast(
        messenger,
        type: ChallengeToastType.warning,
        title: 'Gagal keluar',
        message: error.message,
      );
    }
  }

  Future<void> _openCheckInSheet(ChallengeDetail detail) async {
    final messenger = ScaffoldMessenger.of(context);
    final today = DateTime.now();
    final existing = detail.todayRecord(today);

    final result = await showCheckInFormSheet(
      context,
      today: today,
      isEditing: detail.alreadyCheckedInToday,
      initialNotes: existing?.notes ?? '',
      onSubmit: _controller.submitCheckIn,
    );

    if (result == null || !mounted) return;

    if (result.newlyEarnedBadge != null) {
      showChallengeToast(
        messenger,
        title: 'Lencana baru: ${result.newlyEarnedBadge!.name}',
        message: result.message.isNotEmpty
            ? result.message
            : 'Target tercapai! Lencana ini kini tersimpan di profilmu.',
      );
    } else if (result.completed) {
      showChallengeToast(
        messenger,
        title: 'Challenge selesai!',
        message: result.message.isNotEmpty
            ? result.message
            : 'Target tercapai. Kerja bagus!',
      );
    } else {
      showChallengeToast(
        messenger,
        title: detail.alreadyCheckedInToday
            ? 'Catatan diperbarui'
            : 'Progres tersimpan',
        message: result.message.isNotEmpty
            ? result.message
            : 'Progres ${ChallengeFormatters.shortDate(today)} berhasil dicatat.',
      );
    }
  }

  void _navigateToModule(String route) {
    if (widget.onNavigateModule != null) {
      widget.onNavigateModule!(route);
      return;
    }
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final detail = _controller.detail;
        final appBarTitle =
            detail?.challenge.title ??
            widget.initialChallenge?.title ??
            'Detail Challenge';

        return Scaffold(
          appBar: AppBar(title: Text(appBarTitle)),
          body: _buildBody(detail),
        );
      },
    );
  }

  Widget _buildBody(ChallengeDetail? detail) {
    if (_controller.isLoading && detail == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.secondary600),
      );
    }

    if (detail == null) {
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
              title: 'Gagal memuat detail challenge',
              message:
                  _controller.errorMessage ??
                  'Data challenge tidak tersedia saat ini.',
              actionLabel: 'Coba lagi',
              actionIcon: LucideIcons.refreshCw,
              onAction: () => unawaited(_controller.load()),
              isError: true,
            ),
          ],
        ),
      );
    }

    final challenge = detail.challenge;

    return RefreshIndicator(
      color: AppColors.secondary600,
      onRefresh: _controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeroSection(challenge: challenge),
                  const SizedBox(height: 16),
                  _ParticipationPanel(
                    detail: detail,
                    isSignedIn: _controller.isSignedIn,
                    isJoining: _controller.isJoining,
                    isLeaving: _controller.isLeaving,
                    onSignIn: () =>
                        Navigator.of(context).pushNamed(AppRoutes.login),
                    onJoin: _handleJoin,
                    onLeave: () => _confirmAndLeave(challenge),
                    onCheckIn: () => _openCheckInSheet(detail),
                    onNavigateModule: _navigateToModule,
                  ),
                  if (detail.isJoined &&
                      challenge.goalType == ChallengeGoalType.checkIn) ...[
                    const SizedBox(height: 16),
                    _CheckInHistorySection(records: detail.progressRecords),
                  ],
                  const SizedBox(height: 16),
                  _HowItWorksSection(challenge: challenge),
                  const SizedBox(height: 16),
                  _RewardSection(
                    challenge: challenge,
                    earnedBadge: detail.earnedBadge,
                  ),
                  const SizedBox(height: 16),
                  LeaderboardSection(detail: detail),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _sectionBox() => BoxDecoration(
  color: AppColors.neutral50,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: AppColors.neutral400),
);

class _HeroSection extends StatelessWidget {
  final Challenge challenge;

  const _HeroSection({required this.challenge});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _sectionBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChallengeStatusChip(status: challenge.status),
              ChallengeMetaPill(
                icon: LucideIcons.calendarDays,
                label: '${challenge.durationDays} hari',
              ),
              ChallengeMetaPill(
                icon: ChallengeFormatters.lucideIcon(
                  challenge.goalType.iconName,
                ),
                label: challenge.isTracked
                    ? '${challenge.goalType.label} · tercatat otomatis'
                    : challenge.goalType.label,
              ),
              ChallengeMetaPill(
                icon: LucideIcons.users,
                label:
                    '${ChallengeFormatters.number(challenge.participantsCount)} peserta',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            challenge.title,
            style: AppFonts.heading.copyWith(
              fontSize: 24,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                LucideIcons.calendar,
                size: 15,
                color: AppColors.secondary500,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${ChallengeFormatters.shortDate(challenge.startDate)} sampai '
                  '${ChallengeFormatters.shortDate(challenge.endDate)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.neutral900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.neutral400),
          const SizedBox(height: 14),
          Text(
            'Tentang challenge ini',
            style: AppFonts.heading.copyWith(
              fontSize: 18,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            challenge.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: AppColors.neutral900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipationPanel extends StatelessWidget {
  final ChallengeDetail detail;
  final bool isSignedIn;
  final bool isJoining;
  final bool isLeaving;
  final VoidCallback onSignIn;
  final VoidCallback onJoin;
  final VoidCallback onLeave;
  final VoidCallback onCheckIn;
  final void Function(String route) onNavigateModule;

  const _ParticipationPanel({
    required this.detail,
    required this.isSignedIn,
    required this.isJoining,
    required this.isLeaving,
    required this.onSignIn,
    required this.onJoin,
    required this.onLeave,
    required this.onCheckIn,
    required this.onNavigateModule,
  });

  @override
  Widget build(BuildContext context) {
    final challenge = detail.challenge;

    if (!isSignedIn) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _sectionBox(),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                LucideIcons.userPlus,
                size: 22,
                color: AppColors.primary700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Ikut challenge ini',
              style: AppFonts.heading.copyWith(
                fontSize: 20,
                color: AppColors.foreground,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Masuk dulu untuk gabung dan pantau progres harianmu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.neutral900),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('detail-login-to-join'),
                onPressed: onSignIn,
                icon: const Icon(LucideIcons.logIn, size: 17),
                label: const Text('Masuk untuk gabung'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary700,
                  foregroundColor: AppColors.neutral50,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!detail.isJoined) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: _sectionBox(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Siap ikutan?',
              style: AppFonts.heading.copyWith(
                fontSize: 20,
                color: AppColors.foreground,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Gratis dan terbuka untuk semua pengguna SELARAS.',
              style: TextStyle(fontSize: 13.5, color: AppColors.neutral900),
            ),
            const SizedBox(height: 16),
            if (challenge.isEnded)
              _statusNotice(
                'Challenge ini sudah berakhir pada '
                '${ChallengeFormatters.shortDate(challenge.endDate)}.',
              )
            else if (challenge.isUpcoming)
              _statusNotice(
                'Challenge ini dimulai '
                '${ChallengeFormatters.shortDate(challenge.startDate)}.',
              )
            else
              ElevatedButton.icon(
                key: const Key('detail-join-button'),
                onPressed: isJoining ? null : onJoin,
                icon: isJoining
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(LucideIcons.circleCheck, size: 17),
                label: const Text('Gabung challenge'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary600,
                  foregroundColor: AppColors.neutral50,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final progress =
        detail.progress ??
        ChallengeProgressSummary(
          current: 0,
          target: challenge.target,
          remaining: challenge.target,
          percent: 0,
          reached: false,
          completed: detail.participation?.isCompleted ?? false,
          unit: challenge.goalType.unit,
          isMoney: challenge.goalType.isMoney,
        );

    final isCompleted =
        (detail.participation?.isCompleted ?? false) || progress.completed;
    final actionRoute = ChallengeFormatters.actionRouteForGoal(
      challenge.goalType,
    );
    final actionLabel = progress.actionLabel.isNotEmpty
        ? progress.actionLabel
        : ChallengeFormatters.actionLabelForGoal(challenge.goalType);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _sectionBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status kamu',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.secondary700
                      : AppColors.primary100,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.secondary700
                        : AppColors.primary300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCompleted ? LucideIcons.award : LucideIcons.activity,
                      size: 13,
                      color: isCompleted
                          ? AppColors.primary300
                          : AppColors.secondary700,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isCompleted ? 'Selesai' : 'Berjalan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isCompleted
                            ? AppColors.neutral50
                            : AppColors.secondary900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Progres',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
              ),
              Text(
                '${progress.percent}%',
                key: const Key('detail-progress-percent'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.secondary700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ChallengeProgressBar(
            percent: progress.percent,
            height: 10,
            semanticsLabel: 'Progres challenge',
          ),
          const SizedBox(height: 8),
          Text(
            _progressCaption(challenge, progress),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.secondary800,
            ),
          ),
          if (!isCompleted && progress.remaining > 0) ...[
            const SizedBox(height: 4),
            Text(
              '${progress.isMoney ? ChallengeFormatters.rupiah(progress.remaining) : ChallengeFormatters.number(progress.remaining)} lagi'
              '${challenge.isTracked ? ', dihitung sejak kamu gabung' : ''}.',
              style: const TextStyle(fontSize: 12, color: AppColors.neutral800),
            ),
          ],
          if (challenge.goalType == ChallengeGoalType.checkIn) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StreakTile(
                    icon: LucideIcons.flame,
                    iconColor: AppColors.orange,
                    label: 'Streak saat ini',
                    value: '${detail.streak.current} hari',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StreakTile(
                    icon: LucideIcons.trophy,
                    iconColor: AppColors.secondary600,
                    label: 'Streak terbaik',
                    value: '${detail.streak.best} hari',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.neutral400),
            const SizedBox(height: 14),
            if (detail.alreadyCheckedInToday) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary300),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.circleCheck,
                      size: 16,
                      color: AppColors.primary700,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Kamu sudah check-in hari ini',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('detail-edit-checkin-button'),
                onPressed: onCheckIn,
                icon: const Icon(LucideIcons.pencil, size: 15),
                label: const Text('Ubah catatan hari ini'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary700,
                ),
              ),
            ] else if (challenge.isActive)
              ElevatedButton.icon(
                key: const Key('detail-checkin-button'),
                onPressed: onCheckIn,
                icon: const Icon(LucideIcons.pencil, size: 16),
                label: const Text('Catat progres hari ini'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary700,
                  foregroundColor: AppColors.neutral50,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ] else if (!isCompleted &&
              challenge.isActive &&
              actionRoute != null) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.neutral400),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              key: const Key('detail-tracked-action-button'),
              onPressed: () => onNavigateModule(actionRoute),
              icon: const Icon(LucideIcons.arrowRight, size: 16),
              label: Text(actionLabel),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary700,
                foregroundColor: AppColors.neutral50,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Progres bertambah otomatis dari aktivitasmu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.neutral800),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.neutral400),
          const SizedBox(height: 6),
          TextButton.icon(
            key: const Key('detail-leave-button'),
            onPressed: isLeaving ? null : onLeave,
            icon: isLeaving
                ? const SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.circleX, size: 15),
            label: const Text('Keluar dari challenge'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFC0392B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusNotice(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.neutral300,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.neutral900,
        ),
      ),
    );
  }

  String _progressCaption(
    Challenge challenge,
    ChallengeProgressSummary progress,
  ) {
    if (progress.isMoney) {
      return '${ChallengeFormatters.rupiah(progress.current)} dari '
          '${ChallengeFormatters.rupiah(progress.target)} terkumpul';
    }
    if (challenge.goalType == ChallengeGoalType.checkIn) {
      return '${ChallengeFormatters.number(progress.current)} dari '
          '${ChallengeFormatters.number(progress.target)} hari selesai';
    }
    return '${ChallengeFormatters.number(progress.current)} dari '
        '${ChallengeFormatters.number(progress.target)} ${progress.unit}';
  }
}

class _StreakTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StreakTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.neutral800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInHistorySection extends StatelessWidget {
  final List<CheckInRecord> records;

  const _CheckInHistorySection({required this.records});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _sectionBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Riwayat check-in',
                  style: AppFonts.heading.copyWith(
                    fontSize: 20,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary100,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${records.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (records.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      LucideIcons.clipboardList,
                      size: 28,
                      color: AppColors.neutral700,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada check-in. Yuk, mulai hari ini!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.neutral800,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < records.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.neutral400),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ChallengeFormatters.fullDateWithWeekday(
                              records[i].progressDate,
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondary900,
                            ),
                          ),
                        ),
                        const Icon(
                          LucideIcons.check,
                          size: 15,
                          color: AppColors.primary700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (records[i].notes.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.neutral50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.neutral400),
                        ),
                        child: Text(
                          '“${records[i].notes}”',
                          style: const TextStyle(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: AppColors.neutral900,
                          ),
                        ),
                      )
                    else
                      const Text(
                        'Check-in tanpa catatan.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: AppColors.neutral800,
                        ),
                      ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _HowItWorksSection extends StatelessWidget {
  final Challenge challenge;

  const _HowItWorksSection({required this.challenge});

  @override
  Widget build(BuildContext context) {
    final step2 = switch (challenge.goalType) {
      ChallengeGoalType.checkIn =>
        'Lakukan satu aksi ramah lingkungan setiap hari, lalu tekan '
            'Catat progres hari ini dan tulis refleksi singkat.',
      ChallengeGoalType.articlesRead =>
        'Baca ${ChallengeFormatters.number(challenge.target)} artikel sampai '
            'selesai. Tiap artikel dihitung satu kali.',
      ChallengeGoalType.donationAmount =>
        'Donasi total ${ChallengeFormatters.rupiah(challenge.target)} ke '
            'kampanye mana pun. Donasi dihitung setelah diverifikasi admin.',
      ChallengeGoalType.postsCreated =>
        'Bagikan ${ChallengeFormatters.number(challenge.target)} cerita '
            'tentang progres hijaumu di feed.',
      ChallengeGoalType.likesReceived =>
        'Kumpulkan ${ChallengeFormatters.number(challenge.target)} suka dari '
            'orang lain di postinganmu.',
      ChallengeGoalType.commentsWritten =>
        'Tulis ${ChallengeFormatters.number(challenge.target)} komentar di '
            'postingan orang lain untuk saling menyemangati.',
    };

    final steps = [
      'Gabung selama challenge masih berjalan.'
          '${challenge.isTracked ? ' Aktivitas dihitung sejak kamu gabung.' : ''}',
      step2,
      'Capai 100% sebelum ${ChallengeFormatters.shortDate(challenge.endDate)}'
          '${challenge.badge != null ? ' untuk dapat lencana ${challenge.badge!.name}' : ''}. '
          'Kamu langsung dapat notifikasi begitu berhasil.',
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _sectionBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.compass,
                size: 19,
                color: AppColors.secondary500,
              ),
              const SizedBox(width: 8),
              Text(
                'Cara ikutan',
                style: AppFonts.heading.copyWith(
                  fontSize: 20,
                  color: AppColors.foreground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary100,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    steps[i],
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: AppColors.neutral900,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RewardSection extends StatelessWidget {
  final Challenge challenge;
  final bool earnedBadge;

  const _RewardSection({required this.challenge, required this.earnedBadge});

  @override
  Widget build(BuildContext context) {
    final badge = challenge.badge;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _sectionBox(),
      child: badge != null
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BadgeMedal(badge: badge, size: 58, locked: !earnedBadge),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HADIAH',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: AppColors.neutral800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        badge.name,
                        style: AppFonts.heading.copyWith(
                          fontSize: 20,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        badge.description.isNotEmpty
                            ? badge.description
                            : 'Capai targetnya dan lencana ini masuk ke '
                                  'profilmu.',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.neutral900,
                        ),
                      ),
                      if (earnedBadge) ...[
                        const SizedBox(height: 8),
                        const Row(
                          children: [
                            Icon(
                              LucideIcons.circleCheck,
                              size: 15,
                              color: AppColors.primary700,
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Sudah kamu miliki',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary100,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    LucideIcons.heartHandshake,
                    size: 22,
                    color: AppColors.primary700,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HADIAH',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: AppColors.neutral800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kebiasaan baru',
                        style: AppFonts.heading.copyWith(
                          fontSize: 20,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Challenge ini nggak ada lencananya, tapi rasa puas '
                        'setelah menyelesaikannya tetap milikmu.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.neutral900,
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
