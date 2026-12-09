import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/motion.dart';

/// "All done" mark: the ring draws in, then the tick, then leaves pop out.
class SuccessCheck extends StatefulWidget {
  const SuccessCheck({super.key});

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _part(double from, double to, [Curve? curve]) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(from, to, curve: curve ?? Curves.easeInOutCubic),
      );

  Widget _confetti(int index, Alignment alignment, Widget child) => Align(
    alignment: alignment,
    child: ScaleTransition(
      scale: _part(0.6 + index * 0.07, 0.82 + index * 0.06, Curves.easeOutBack),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 132,
        height: 112,
        child: Stack(
          children: [
            Center(
              child: SizedBox.square(
                dimension: 96,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => CustomPaint(
                    painter: _CheckPainter(
                      ring: _part(0.1, 0.5).value,
                      tick: _part(0.45, 0.7).value,
                    ),
                  ),
                ),
              ),
            ),
            _confetti(
              0,
              const Alignment(-0.9, -0.85),
              const Icon(LucideIcons.leaf, color: AppColors.primary500),
            ),
            _confetti(
              1,
              const Alignment(0.8, -1),
              const Icon(
                LucideIcons.sprout,
                size: 18,
                color: AppColors.tertiary500,
              ),
            ),
            _confetti(
              2,
              const Alignment(0.95, 0.65),
              const Icon(LucideIcons.leaf, color: AppColors.secondary400),
            ),
            _confetti(
              3,
              const Alignment(-0.85, 0.8),
              const CircleAvatar(
                radius: 5,
                backgroundColor: AppColors.tertiary400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double ring;
  final double tick;

  _CheckPainter({required this.ring, required this.tick});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 96);
    const center = Offset(48, 48);
    canvas.drawCircle(center, 40, Paint()..color = AppColors.primary100);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (ring > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 40),
        -1.5708, // from the top
        6.2832 * ring,
        false,
        stroke
          ..strokeWidth = 4
          ..color = AppColors.primary500,
      );
    }
    if (tick > 0) {
      final path = Path()
        ..moveTo(32, 49.5)
        ..lineTo(43, 60)
        ..lineTo(64, 37);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * tick),
        stroke
          ..strokeWidth = 6
          ..color = AppColors.secondary700,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) =>
      oldDelegate.ring != ring || oldDelegate.tick != tick;
}
