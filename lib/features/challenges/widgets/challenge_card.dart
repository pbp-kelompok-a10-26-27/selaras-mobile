import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../models/challenge.dart';
import '../utils/challenge_formatters.dart';
import 'badge_medal.dart';
import 'challenge_status_chip.dart';

/// Interactive catalog card representing one [Challenge].
class ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final VoidCallback onTap;

  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badge = challenge.badge;

    return Material(
      color: AppColors.neutral50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: challenge.isJoined
              ? AppColors.primary400
              : AppColors.neutral400,
          width: challenge.isJoined ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primary200.withValues(alpha: 0.45),
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                  if (challenge.isJoined)
                    const ChallengeMetaPill(
                      icon: LucideIcons.circleCheck,
                      label: 'Diikuti',
                      highlighted: true,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                challenge.title,
                style: AppFonts.heading.copyWith(
                  fontSize: 19,
                  color: AppColors.foreground,
                ),
              ),
              if (challenge.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  challenge.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: AppColors.neutral900,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChallengeMetaPill(
                    icon: ChallengeFormatters.lucideIcon(
                      challenge.goalType.iconName,
                    ),
                    label: challenge.isTracked
                        ? '${challenge.goalType.label} · otomatis'
                        : challenge.goalType.label,
                  ),
                  if (challenge.participantsCount > 0)
                    ChallengeMetaPill(
                      icon: LucideIcons.users,
                      label:
                          '${ChallengeFormatters.number(challenge.participantsCount)} peserta',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    LucideIcons.calendar,
                    size: 14,
                    color: AppColors.secondary500,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ChallengeFormatters.dateRange(
                        challenge.startDate,
                        challenge.endDate,
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.neutral800,
                      ),
                    ),
                  ),
                ],
              ),
              if (badge != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.neutral400),
                  ),
                  child: Row(
                    children: [
                      BadgeMedal(badge: badge, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Hadiah lencana',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral800,
                              ),
                            ),
                            Text(
                              badge.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondary900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.neutral400),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      challenge.isTracked
                          ? 'Target: ${ChallengeFormatters.progressValue(challenge.target, isMoney: challenge.goalType.isMoney, unit: challenge.goalType.unit)}'
                          : 'Target: ${challenge.durationDays} hari check-in',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        challenge.isJoined ? 'Lanjutkan' : 'Lihat detail',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        LucideIcons.arrowRight,
                        size: 15,
                        color: AppColors.secondary700,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
