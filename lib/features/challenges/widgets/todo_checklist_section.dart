import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/challenges_api.dart';
import '../models/challenge_todo.dart';
import '../state/challenge_todos_controller.dart';
import 'challenge_feedback.dart';
import 'progress_bar.dart';
import 'todo_celebration.dart';

/// The steps of a challenge to tick off, with how far along you are. Shows
/// nothing for a challenge that has no steps.
class TodoChecklistSection extends StatefulWidget {
  final String slug;
  final bool joined;
  final ChallengesApi? api;

  /// Called after a step changed on the server, so the page can refresh what
  /// depends on it (completion, badge).
  final VoidCallback? onChanged;

  const TodoChecklistSection({
    super.key,
    required this.slug,
    required this.joined,
    this.api,
    this.onChanged,
  });

  @override
  State<TodoChecklistSection> createState() => _TodoChecklistSectionState();
}

class _TodoChecklistSectionState extends State<TodoChecklistSection> {
  late final ChallengeTodosController _controller;
  String? _token;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = ChallengeTodosController(
      slug: widget.slug,
      api: widget.api,
      onUnauthorized: _expire,
    );
  }

  void _expire() {
    if (!mounted) return;
    final auth = AuthScope.maybeOf(context);
    if (auth != null && auth.isSignedIn) unawaited(auth.expire());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.maybeOf(context);
    final token = auth != null && auth.isSignedIn ? auth.token : null;
    if (_started && token == _token) return;
    _started = true;
    _token = token;
    unawaited(_controller.load(token: token));
  }

  @override
  void didUpdateWidget(TodoChecklistSection old) {
    super.didUpdateWidget(old);
    // Joining or leaving changes whose ticks these are
    if (old.joined != widget.joined) {
      unawaited(_controller.load(token: _token));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _tap(ChallengeTodo todo) async {
    if (_token == null) {
      await Navigator.of(context).pushNamed(AppRoutes.login);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    if (!_controller.joined) {
      showChallengeToast(
        messenger,
        type: ChallengeToastType.info,
        title: 'Gabung dulu, ya',
        message: 'Ikut challenge ini dulu supaya bisa mencentang langkahnya.',
      );
      return;
    }
    try {
      final result = await _controller.toggle(todo);
      if (result == null || !mounted) return;
      widget.onChanged?.call();
      if (result.newlyDone && result.todo.done) {
        await TodoCelebrationScreen.show(context, result: result);
      }
    } on ChallengesException catch (error) {
      if (!mounted) return;
      showChallengeToast(
        messenger,
        type: ChallengeToastType.warning,
        title: 'Belum tersimpan',
        message: error.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (!_controller.hasTodos) return const SizedBox.shrink();
        final progress = _controller.progress;
        return Container(
          key: const Key('todo-section'),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.neutral50,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.neutral400),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.listChecks,
                    size: 20,
                    color: AppColors.secondary700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'TODO challenge',
                      style: AppFonts.heading.copyWith(
                        fontSize: 18,
                        color: AppColors.foreground,
                      ),
                    ),
                  ),
                  Text(
                    progress.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ChallengeProgressBar(
                percent: progress.percent,
                semanticsLabel: 'Progres TODO',
              ),
              const SizedBox(height: 8),
              for (final todo in _controller.todos)
                _TodoRow(todo: todo, onTap: () => unawaited(_tap(todo))),
            ],
          ),
        );
      },
    );
  }
}

class _TodoRow extends StatelessWidget {
  final ChallengeTodo todo;
  final VoidCallback onTap;

  const _TodoRow({required this.todo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: Key('todo-${todo.id}-state'),
      checked: todo.done,
      button: true,
      label: todo.title,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: Key('todo-${todo.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: todo.done ? AppColors.primary600 : Colors.transparent,
                  border: Border.all(
                    color: todo.done
                        ? AppColors.primary600
                        : AppColors.neutral400,
                    width: 2,
                  ),
                ),
                child: todo.done
                    ? const Icon(
                        LucideIcons.check,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  todo.title,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: todo.done
                        ? AppColors.textMuted
                        : AppColors.secondary900,
                    decoration: todo.done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
