import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../models/challenge.dart';
import '../models/check_in_record.dart';
import '../utils/challenge_formatters.dart';
import 'badge_medal.dart';

/// Participant leaderboard panel mirroring `partials/leaderboard.html`.
class LeaderboardSection extends StatelessWidget {
  final ChallengeDetail detail;

  const LeaderboardSection({super.key, required this.detail});

  @override
  Widget build(BuildContext context) {
    final participantsCount = detail.challenge.participantsCount;

    if (detail.leaderboard.isEmpty) {
      if (!detail.isJoined && participantsCount > 0) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.neutral50,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.neutral500),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  LucideIcons.trophy,
                  size: 20,
                  color: AppColors.primary700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '${ChallengeFormatters.number(participantsCount)} peserta',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary900,
                        ),
                      ),
                      const TextSpan(
                        text: ' sudah ada di papan peringkat. Gabung untuk lihat posisimu.',
                        style: TextStyle(color: AppColors.neutral900),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13.5, height: 1.45),
                ),
              ),
            ],
          ),
        );
      }

      if (!detail.isJoined) return const SizedBox.shrink();

      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.neutral50,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.neutral400),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(0),
            const SizedBox(height: 12),
            const Text(
              'Belum ada yang gabung.',
              style: TextStyle(fontSize: 13.5, color: AppColors.neutral800),
            ),
          ],
        ),
      );
    }

    final goalType = detail.challenge.goalType;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(detail.rankedTotal),
          const SizedBox(height: 4),
          const Text(
            'Peringkat ini cuma bisa dilihat peserta challenge. Semua mulai '
            'dari nol saat gabung.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.neutral800,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < detail.leaderboard.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _LeaderboardRow(entry: detail.leaderboard[i], goalType: goalType),
          ],
          if (detail.myRank != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(child: Divider(color: AppColors.neutral400)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '···',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.neutral700,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.neutral400)),
                ],
              ),
            ),
            _LeaderboardRow(entry: detail.myRank!, goalType: goalType),
          ],
        ],
      ),
    );
  }

  Widget _header(int total) {
    return Row(
      children: [
        const Icon(LucideIcons.trophy, size: 19, color: AppColors.secondary500),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Papan peringkat',
            style: AppFonts.heading.copyWith(
              fontSize: 20,
              color: AppColors.foreground,
            ),
          ),
        ),
        Text(
          '${ChallengeFormatters.number(total)} peserta',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.neutral800,
          ),
        ),
      ],
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final LeaderboardEntry entry;
  final ChallengeGoalType goalType;

  const _LeaderboardRow({required this.entry, required this.goalType});

  @override
  Widget build(BuildContext context) {
    final valueText = goalType.isMoney
        ? ChallengeFormatters.rupiah(entry.value)
        : ChallengeFormatters.number(entry.value);
    final initial = entry.name.isEmpty
        ? '?'
        : entry.name.characters.first.toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: entry.isMe ? AppColors.primary100 : AppColors.primary50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isMe ? AppColors.primary400 : AppColors.neutral400,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: entry.rank <= 3
                    ? AppColors.secondary800
                    : AppColors.neutral800,
              ),
            ),
          ),
          CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.secondary600,
            foregroundColor: AppColors.neutral50,
            child: Text(
              initial,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
                if (entry.featuredBadge != null) ...[
                  const SizedBox(width: 6),
                  BadgeMedal(badge: entry.featuredBadge!, size: 22),
                ],
                if (entry.isMe) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary700,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Kamu',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.neutral50,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    valueText,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary900,
                    ),
                  ),
                  if (entry.completed) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      LucideIcons.circleCheck,
                      size: 14,
                      color: AppColors.primary700,
                    ),
                  ],
                ],
              ),
              Text(
                '${entry.percent}%',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.neutral800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
