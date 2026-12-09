import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/rupiah.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../models/home_data.dart';

const TextStyle _title = TextStyle(
  fontWeight: FontWeight.w700,
  height: 1.3,
  color: AppColors.secondary900,
);

const TextStyle _meta = TextStyle(fontSize: 12, color: AppColors.neutral900);

String _daysLeft(int days) => days == 0 ? 'Hari terakhir' : '$days hari lagi';

String _amount(num value, String unit, bool money) =>
    money ? rupiah(value) : '$value';

String _progress(num current, num target, String unit, bool money) {
  final text =
      '${_amount(current, unit, money)} dari ${_amount(target, unit, money)}';
  return money ? text : '$text $unit';
}

/// A row of cards that scrolls sideways and is as tall as its tallest card, so
/// large fonts are never cut off.
class CardRail extends StatelessWidget {
  final List<Widget> children;
  final double width;

  const CardRail({super.key, required this.children, this.width = 220});

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            for (final child in children)
              SizedBox(width: width * scale, child: child),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Pill(this.icon, this.label, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.secondary900),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A challenge the user has joined, with how far they are.
class ChallengeCard extends StatelessWidget {
  final JoinedChallenge challenge;
  final VoidCallback onTap;

  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final item = challenge;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _title,
          ),
          const SizedBox(height: 4),
          Text(_daysLeft(item.daysLeft), style: _meta),
          const SizedBox(height: 10),
          AppProgressBar(
            value: item.percent / 100,
            label: 'Progres ${item.title}',
          ),
          const SizedBox(height: 6),
          Text(
            _progress(
              item.current,
              item.target,
              item.unit,
              item.goalType == 'donation_amount',
            ),
            style: _meta,
          ),
          if (item.completed || item.needsCheckIn) ...[
            const SizedBox(height: 8),
            item.completed
                ? const _Pill(
                    LucideIcons.circleCheck,
                    'Target tercapai',
                    AppColors.primary200,
                  )
                : const _Pill(
                    LucideIcons.calendarCheck,
                    'Belum check-in hari ini',
                    AppColors.tertiary300,
                  ),
          ],
        ],
      ),
    );
  }
}

class ArticleCard extends StatelessWidget {
  final HomeArticle article;
  final VoidCallback onTap;

  const ArticleCard({super.key, required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 90, child: AppNetworkImage(article.imageUrl)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _title,
                ),
                const SizedBox(height: 4),
                Text(
                  '${article.category} · ${article.readingMinutes} menit',
                  style: _meta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CampaignCard extends StatelessWidget {
  final HomeCampaign campaign;
  final VoidCallback onTap;

  const CampaignCard({super.key, required this.campaign, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 90,
            child: AppNetworkImage(
              campaign.imageUrl,
              placeholder: LucideIcons.handHeart,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  campaign.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _title,
                ),
                const SizedBox(height: 8),
                AppProgressBar(
                  value: campaign.percent / 100,
                  label: 'Terkumpul untuk ${campaign.title}',
                ),
                const SizedBox(height: 6),
                Text(
                  '${rupiah(campaign.collected)} dari '
                  '${rupiah(campaign.target)}',
                  style: _meta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GoalCard extends StatelessWidget {
  final HomeGoal goal;

  const GoalCard({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final mine = goal.mine;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(goal.title, style: _title),
          const SizedBox(height: 8),
          AppProgressBar(value: goal.percent / 100, label: goal.title),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(
                _progress(goal.current, goal.target, goal.unit, goal.isMoney),
                style: _meta,
              ),
              Text(_daysLeft(goal.daysLeft), style: _meta),
              if (mine != null)
                Text(
                  'Bagianmu: ${_amount(mine, goal.unit, goal.isMoney)}',
                  style: _meta,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
