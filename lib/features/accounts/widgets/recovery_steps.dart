import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/motion.dart';

/// Progress through the password reset: enter the email, open the link, choose
/// a new password. [current] is 1 to 3.
class RecoverySteps extends StatelessWidget {
  final int current;

  const RecoverySteps({super.key, required this.current});

  static const List<String> _labels = [
    'Isi email kamu',
    'Buka tautan dari kami',
    'Buat kata sandi baru',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var number = 1; number <= _labels.length; number++)
          _Step(number: number, label: _labels[number - 1], current: current),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String label;
  final int current;

  const _Step({
    required this.number,
    required this.label,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    final done = number < current;
    final active = number == current;

    return Semantics(
      selected: active,
      value: done ? 'selesai' : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 28,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (active) const Positioned.fill(child: _Ping()),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? AppColors.primary500
                          : active
                          ? AppColors.secondary700
                          : AppColors.neutral50,
                      border: Border.all(
                        color: done || active
                            ? Colors.transparent
                            : AppColors.secondary200,
                      ),
                    ),
                    child: done
                        ? const Icon(
                            LucideIcons.check,
                            size: 14,
                            color: AppColors.neutral50,
                          )
                        : Text(
                            '$number',
                            style: TextStyle(
                              fontSize: 12,
                              color: active
                                  ? AppColors.neutral50
                                  : AppColors.secondary600,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active
                      ? AppColors.secondary800
                      : AppColors.secondary600,
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: AppColors.secondary300,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A ring that keeps spreading out from the current step.
class _Ping extends StatefulWidget {
  const _Ping();

  @override
  State<_Ping> createState() => _PingState();
}

class _PingState extends State<_Ping> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return const SizedBox.shrink();
    return ScaleTransition(
      scale: Tween<double>(begin: 1, end: 1.8).animate(_controller),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.35, end: 0).animate(_controller),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.secondary500,
          ),
        ),
      ),
    );
  }
}
