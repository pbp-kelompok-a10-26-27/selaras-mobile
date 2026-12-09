import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/challenges_api.dart';
import '../models/challenge_todo.dart';
import 'progress_bar.dart';

/// "TODO challenge-mu": every joined challenge that has a checklist, with how
/// far along it is and what to do next. Tapping one opens that challenge.
class MyTodosSection extends StatefulWidget {
  final ChallengesApi? api;
  final void Function(String slug) onOpen;

  const MyTodosSection({super.key, this.api, required this.onOpen});

  @override
  State<MyTodosSection> createState() => _MyTodosSectionState();
}

class _MyTodosSectionState extends State<MyTodosSection> {
  late final ChallengesApi _api = widget.api ?? ChallengesApi();
  List<MyTodoChallenge> _items = const [];
  String? _token;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.maybeOf(context);
    final token = auth != null && auth.isSignedIn ? auth.token : null;
    if (_started && token == _token) return;
    _started = true;
    _token = token;
    unawaited(_load());
  }

  Future<void> _load() async {
    final token = _token;
    if (token == null) return;
    try {
      final items = await _api.getMyTodos(token: token);
      if (mounted && token == _token) setState(() => _items = items);
    } on ChallengesException {
      // The tracker is a bonus: the page works without it
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'TODO challenge-mu',
          style: AppFonts.heading.copyWith(
            fontSize: 20,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 10),
        for (final item in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _MyTodoCard(
              item: item,
              onTap: () => widget.onOpen(item.slug),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _MyTodoCard extends StatelessWidget {
  final MyTodoChallenge item;
  final VoidCallback onTap;

  const _MyTodoCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final subtitle = item.completed
        ? 'Selesai, keren banget!'
        : item.nextTodo != null
        ? 'Berikutnya: ${item.nextTodo}'
        : null;
    return Material(
      color: AppColors.neutral50,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('my-todo-${item.slug}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.neutral400),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary900,
                      ),
                    ),
                  ),
                  Text(
                    item.progress.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ChallengeProgressBar(percent: item.progress.percent),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      item.completed
                          ? LucideIcons.partyPopper
                          : LucideIcons.circleArrowRight,
                      size: 15,
                      color: AppColors.secondary600,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
