import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/rupiah.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../accounts/utils/dates.dart';
import '../../accounts/widgets/badge_medal.dart';
import '../models/admin_models.dart';
import '../widgets/admin_list.dart';
import '../widgets/admin_widgets.dart';
import 'program_forms.dart';

/// Challenges, the badges they award and the community goals.
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  static const List<String> _tabs = ['Challenge', 'Lencana', 'Target bareng'];
  static const List<String> _create = [
    'Challenge baru',
    'Lencana baru',
    'Target baru',
  ];

  int _tab = 0;
  int _version = 0;

  /// Opens a form, and reloads the list when something was saved.
  Future<void> _open(Widget form) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => form),
    );
    if (changed == true && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Challenge & Lencana'),
        backgroundColor: AppColors.secondary700,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.secondary700,
        foregroundColor: AppColors.neutral50,
        icon: const Icon(LucideIcons.plus),
        label: Text(_create[_tab]),
        onPressed: () => _open(switch (_tab) {
          0 => const ChallengeForm(),
          1 => const BadgeForm(),
          _ => const GoalForm(),
        }),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AppSegmented(
              labels: _tabs,
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey((_tab, _version)),
              child: switch (_tab) {
                0 => _challenges(),
                1 => _badges(),
                _ => _goals(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _challenges() => AdminList<AdminChallenge>(
    path: 'challenges/',
    read: AdminChallenge.fromJson,
    searchHint: 'Cari judul challenge',
    filters: [AdminFilter.any('status', 'Status', programStatuses)],
    item: (context, item, _) => AppCard(
      onTap: () => _open(ChallengeForm(challenge: item)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _status(item.status),
          const SizedBox(height: 8),
          Text(item.title, style: adminTitle),
          Text(
            '${formatDate(item.startDate)} – ${formatDate(item.endDate)}',
            style: adminMeta,
          ),
          Text(
            '${goalTypes[item.goalType] ?? item.goalType} · '
            '${item.participants} peserta',
            style: adminMeta,
          ),
        ],
      ),
    ),
  );

  Widget _badges() => AdminList<AdminBadge>(
    path: 'badges/',
    read: AdminBadge.fromJson,
    item: (context, item, _) => AppCard(
      onTap: () => _open(BadgeForm(badge: item)),
      child: Row(
        children: [
          BadgeMedal.of(icon: item.icon, tone: item.tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: adminTitle),
                Text(
                  '${item.holders} pemilik · ${item.challenges} challenge',
                  style: adminMeta,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _goals() => AdminList<AdminGoal>(
    path: 'goals/',
    read: AdminGoal.fromJson,
    item: (context, item, _) {
      String amount(num value) => item.isMoney ? rupiah(value) : '$value';
      return AppCard(
        onTap: () => _open(GoalForm(goal: item)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(alignment: Alignment.centerLeft, child: _status(item.status)),
            const SizedBox(height: 8),
            Text(item.title, style: adminTitle),
            const SizedBox(height: 8),
            AppProgressBar(value: item.percent / 100, label: item.title),
            const SizedBox(height: 6),
            Text(
              '${amount(item.current)} dari ${amount(item.target)}'
              '${item.isMoney ? '' : ' ${item.unit}'}',
              style: adminMeta,
            ),
          ],
        ),
      );
    },
  );

  Widget _status(String status) => AdminPill(
    switch (status) {
      'active' => LucideIcons.play,
      'upcoming' => LucideIcons.clock,
      'ended' => LucideIcons.flag,
      _ => LucideIcons.pencil,
    },
    programStatuses[status] ?? status,
    tint: switch (status) {
      'active' => AppColors.primary200,
      'upcoming' => AppColors.tertiary200,
      _ => AppColors.neutral400,
    },
  );
}
