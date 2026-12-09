import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/widgets/motion.dart';
import '../models/challenge_todo.dart';
import 'progress_bar.dart';

/// A full-screen thank-you after a step is done: a check that pops in, leaves
/// falling around it, and a few kind words. Finishing the whole challenge
/// gets the bigger version.
class TodoCelebrationScreen extends StatefulWidget {
  final String todoTitle;
  final TodoProgress progress;
  final bool challengeCompleted;
  final String? badgeName;
  final String? nextTitle;

  const TodoCelebrationScreen({
    super.key,
    required this.todoTitle,
    required this.progress,
    this.challengeCompleted = false,
    this.badgeName,
    this.nextTitle,
  });

  /// Opens it over the current page with a soft fade.
  static Future<void> show(
    BuildContext context, {
    required TodoTickResult result,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, _, _) => TodoCelebrationScreen(
          todoTitle: result.todo.title,
          progress: result.progress,
          challengeCompleted: result.challengeCompleted,
          badgeName: result.newlyEarnedBadge?.name,
          nextTitle: result.next?.title,
        ),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  State<TodoCelebrationScreen> createState() => _TodoCelebrationScreenState();
}

class _TodoCelebrationScreenState extends State<TodoCelebrationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.challengeCompleted ? 3600 : 2600),
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Reduced motion: show the finished picture, no falling confetti
    if (reduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final big = widget.challengeCompleted;
    final calm = reduceMotion(context);
    final pop = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.3, curve: Curves.elasticOut),
    );
    return Scaffold(
      backgroundColor: AppColors.primary100,
      body: Stack(
        children: [
          if (!calm)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => CustomPaint(
                      painter: _ConfettiPainter(
                        _controller.value,
                        count: big ? 46 : 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: calm ? const AlwaysStoppedAnimation(1) : pop,
                        child: Container(
                          width: big ? 132 : 108,
                          height: big ? 132 : 108,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary500,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary500.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 28,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Icon(
                            big ? LucideIcons.trophy : LucideIcons.check,
                            size: big ? 68 : 58,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        big ? 'Challenge selesai!' : 'Satu langkah selesai!',
                        textAlign: TextAlign.center,
                        style: AppFonts.heading.copyWith(
                          fontSize: 28,
                          color: AppColors.secondary900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.neutralBackground,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.circleCheck,
                              size: 18,
                              color: AppColors.primary600,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.todoTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondary900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        todoCheer(
                          widget.progress,
                          completed: widget.challengeCompleted,
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: AppColors.neutral900,
                        ),
                      ),
                      const SizedBox(height: 22),
                      ChallengeProgressBar(
                        percent: widget.progress.percent,
                        height: 10,
                        semanticsLabel: 'Progres TODO',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.progress.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary800,
                        ),
                      ),
                      if (widget.badgeName != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.neutralBackground,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.primary500),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.award,
                                size: 18,
                                color: AppColors.primary600,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Lencana baru: ${widget.badgeName}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (widget.nextTitle != null &&
                          !widget.challengeCompleted) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Berikutnya: ${widget.nextTitle}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const Key('celebration-continue'),
                          autofocus: true,
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(big ? 'Mantap, makasih!' : 'Lanjut'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Leaves and dots drifting down from the top, each on its own path. The
/// paths come from the index, so the picture is the same every time.
class _ConfettiPainter extends CustomPainter {
  final double t;
  final int count;

  _ConfettiPainter(this.t, {required this.count});

  static const _colors = [
    AppColors.primary500,
    AppColors.secondary400,
    AppColors.tertiary400,
    AppColors.primary600,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count; i++) {
      final seed = (i * 7919 % 1000) / 1000;
      final delay = (i * 104729 % 1000) / 1000 * 0.35;
      final local = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final x =
          size.width * (0.05 + 0.9 * seed) +
          math.sin(local * math.pi * 3 + i) * 18;
      final y = -20 + (size.height + 40) * Curves.easeIn.transform(local);
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(
          alpha: (1 - local * 0.6).clamp(0.0, 1.0),
        );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * math.pi * 4 * (i.isEven ? 1 : -1));
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 4 + seed * 3, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5, -3, 12, 6),
            const Radius.circular(3),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t || old.count != count;
}
