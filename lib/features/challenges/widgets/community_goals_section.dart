import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../models/community_goal.dart';
import '../utils/challenge_formatters.dart';
import 'progress_bar.dart';

/// Horizontal carousel of shared SELARAS community goals.
class CommunityGoalsSection extends StatelessWidget {
  final List<CommunityGoal> goals;
  final void Function(String route)? onNavigateModule;

  const CommunityGoalsSection({
    super.key,
    required this.goals,
    this.onNavigateModule,
  });

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BERSAMA LEBIH JAUH',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppColors.secondary500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Target komunitas',
          style: AppFonts.heading.copyWith(
            fontSize: 22,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Setiap aksi kecilmu ikut menambah angka di bawah ini.',
          style: TextStyle(fontSize: 13, color: AppColors.neutral900),
        ),
        const SizedBox(height: 12),
        if (goals.length == 1)
          _CommunityGoalCard(
            goal: goals.single,
            onNavigateModule: onNavigateModule,
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < goals.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    SizedBox(
                      width: 292,
                      child: _CommunityGoalCard(
                        goal: goals[i],
                        onNavigateModule: onNavigateModule,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CommunityGoalCard extends StatelessWidget {
  final CommunityGoal goal;
  final void Function(String route)? onNavigateModule;

  const _CommunityGoalCard({required this.goal, this.onNavigateModule});

  @override
  Widget build(BuildContext context) {
    final currentText = goal.isMoney
        ? ChallengeFormatters.rupiah(goal.current)
        : ChallengeFormatters.number(goal.current);
    final targetText = goal.isMoney
        ? ChallengeFormatters.rupiah(goal.target)
        : '${ChallengeFormatters.number(goal.target)} ${goal.unit}';
    final statusSuffix = goal.reached
        ? 'tercapai!'
        : goal.daysLeft > 0
        ? '${goal.daysLeft} hari lagi'
        : 'hari terakhir';

    final actionRoute = ChallengeFormatters.actionRouteForGoal(goal.goalType);
    final actionLabel = goal.actionLabel.isNotEmpty
        ? goal.actionLabel
        : ChallengeFormatters.actionLabelForGoal(goal.goalType);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.neutral50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.neutral400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: goal.reached
                      ? AppColors.secondary700
                      : AppColors.primary100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  goal.reached
                      ? LucideIcons.partyPopper
                      : ChallengeFormatters.lucideIcon(goal.goalType.iconName),
                  size: 20,
                  color: goal.reached
                      ? AppColors.neutral50
                      : AppColors.primary700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary900,
                      ),
                    ),
                    if (goal.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        goal.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.neutral900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  currentText,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
              ),
              Text(
                '${goal.percent}%',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ChallengeProgressBar(
            percent: goal.percent,
            semanticsLabel: 'Progres ${goal.title}',
          ),
          const SizedBox(height: 6),
          Text(
            'dari $targetText · $statusSuffix',
            style: const TextStyle(fontSize: 12, color: AppColors.neutral800),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.neutral400),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: goal.mine != null
                    ? Text.rich(
                        TextSpan(
                          text: 'Kontribusimu: ',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.neutral900,
                          ),
                          children: [
                            TextSpan(
                              text: goal.isMoney
                                  ? ChallengeFormatters.rupiah(goal.mine!)
                                  : ChallengeFormatters.number(goal.mine!),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.secondary900,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const Text(
                        'Masuk untuk ikut menghitung kontribusimu.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.neutral800,
                        ),
                      ),
              ),
              if (!goal.reached && actionRoute != null)
                TextButton(
                  onPressed: () {
                    if (onNavigateModule != null) {
                      onNavigateModule!(actionRoute);
                    } else {
                      Navigator.of(context).pushNamed(actionRoute);
                    }
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.secondary700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(LucideIcons.arrowRight, size: 14),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
