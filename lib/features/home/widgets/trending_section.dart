import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/motion.dart';
import '../models/home_data.dart';

/// The kinds shown as tabs. Feeds are not here: they have their own cards
/// (see PopularFeeds).
enum TrendingKind {
  articles('Artikel', LucideIcons.bookOpen),
  challenges('Challenge', LucideIcons.trophy),
  campaigns('Donasi', LucideIcons.heartHandshake);

  final String label;
  final IconData icon;

  const TrendingKind(this.label, this.icon);
}

/// "Lagi ramai": what is popular right now, one kind at a time, each row one
/// tap from its page.
class TrendingSection extends StatefulWidget {
  /// How many rows a kind shows at most.
  static const limit = 5;

  final HomeTrending trending;
  final ValueChanged<String> onArticle;
  final ValueChanged<String> onChallenge;
  final ValueChanged<String> onCampaign;

  const TrendingSection({
    super.key,
    required this.trending,
    required this.onArticle,
    required this.onChallenge,
    required this.onCampaign,
  });

  @override
  State<TrendingSection> createState() => _TrendingSectionState();
}

class _TrendingSectionState extends State<TrendingSection> {
  TrendingKind? _chosen;

  List<TrendingKind> get _kinds => [
    for (final kind in TrendingKind.values)
      if (_has(kind)) kind,
  ];

  bool _has(TrendingKind kind) {
    final trending = widget.trending;
    return switch (kind) {
      TrendingKind.articles => trending.articles.isNotEmpty,
      TrendingKind.challenges => trending.challenges.isNotEmpty,
      TrendingKind.campaigns => trending.campaigns.isNotEmpty,
    };
  }

  @override
  Widget build(BuildContext context) {
    final kinds = _kinds;
    if (kinds.isEmpty) return const SizedBox.shrink();
    // The chosen kind may have emptied after a refresh
    final kind = kinds.contains(_chosen) ? _chosen! : kinds.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionTitle('Lagi ramai'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final item in kinds)
                _Tab(
                  kind: item,
                  selected: item == kind,
                  onTap: () => setState(() => _chosen = item),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SmoothSize(
            child: Column(
              key: ValueKey(kind),
              children: [
                for (final (i, row) in _rows(kind).indexed)
                  _Row(rank: i + 1, row: row),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<_RowData> _rows(TrendingKind kind) {
    final trending = widget.trending;
    return switch (kind) {
      TrendingKind.articles => [
        for (final item in trending.articles.take(TrendingSection.limit))
          _RowData(
            title: item.title,
            subtitle: '${item.category} · ${item.reads} pembaca',
            onTap: () => widget.onArticle(item.slug),
          ),
      ],
      TrendingKind.challenges => [
        for (final item in trending.challenges.take(TrendingSection.limit))
          _RowData(
            title: item.title,
            subtitle:
                '${item.participants} peserta · '
                '${item.daysLeft == 0 ? 'berakhir hari ini' : '${item.daysLeft} hari lagi'}',
            onTap: () => widget.onChallenge(item.slug),
          ),
      ],
      TrendingKind.campaigns => [
        for (final item in trending.campaigns.take(TrendingSection.limit))
          _RowData(
            title: item.title,
            subtitle: 'Terkumpul ${item.percent}%',
            onTap: () => widget.onCampaign(item.slug),
          ),
      ],
    };
  }
}

class _RowData {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RowData({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _Tab extends StatelessWidget {
  final TrendingKind kind;
  final bool selected;
  final VoidCallback onTap;

  const _Tab({required this.kind, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      key: Key('trending-tab-${kind.name}'),
      avatar: Icon(
        kind.icon,
        size: 16,
        color: selected ? AppColors.neutral50 : AppColors.secondary600,
      ),
      label: Text(kind.label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      shape: const StadiumBorder(),
      backgroundColor: AppColors.neutral50,
      selectedColor: AppColors.secondary700,
      side: BorderSide(
        color: selected ? AppColors.secondary700 : AppColors.neutral500,
      ),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.neutral50 : AppColors.secondary800,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final int rank;
  final _RowData row;

  const _Row({required this.rank, required this.row});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: row.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: rank == 1
                    ? AppColors.secondary700
                    : AppColors.primary200,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: rank == 1
                      ? AppColors.neutral50
                      : AppColors.secondary800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary900,
                    ),
                  ),
                  Text(
                    row.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.neutral900,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.neutral800,
            ),
          ],
        ),
      ),
    );
  }
}
