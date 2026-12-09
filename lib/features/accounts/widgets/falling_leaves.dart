import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/motion.dart';

/// The drifting leaves behind the website's sign-in pages. Hidden when the user
/// asks to reduce motion.
class FallingLeaves extends StatefulWidget {
  const FallingLeaves({super.key});

  @override
  State<FallingLeaves> createState() => _FallingLeavesState();
}

class _FallingLeavesState extends State<FallingLeaves>
    with SingleTickerProviderStateMixin {
  static const int _count = 18;

  final ValueNotifier<double> _seconds = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _seconds.value = elapsed.inMicroseconds / 1e6,
  );
  late final List<_Leaf> _leaves = () {
    final random = math.Random(7);
    return List.generate(_count, (i) => _Leaf.random(random, i, _count));
  }();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _LeavesPainter(_leaves, _seconds),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Leaf {
  final double x; // fraction of the width
  final double size;
  final double duration; // seconds per fall
  final double phase; // fraction of a fall already done at start
  final double drift;
  final double rotation; // radians over one fall
  final Color color;

  const _Leaf({
    required this.x,
    required this.size,
    required this.duration,
    required this.phase,
    required this.drift,
    required this.rotation,
    required this.color,
  });

  static const List<Color> _colors = [
    AppColors.primary600,
    AppColors.primary500,
    AppColors.primary400,
    AppColors.primary300,
    AppColors.secondary300,
    AppColors.tertiary500,
    AppColors.tertiary400,
  ];

  factory _Leaf.random(math.Random random, int index, int count) {
    double between(double a, double b) => a + random.nextDouble() * (b - a);
    return _Leaf(
      // Spread across the width, with jitter
      x: (index + random.nextDouble()) / count,
      size: between(26, 44),
      duration: between(12, 24),
      phase: random.nextDouble(),
      drift: between(-70, 70),
      rotation: between(240, 600) * math.pi / 180,
      color: _colors[random.nextInt(_colors.length)].withValues(
        alpha: between(0.16, 0.34),
      ),
    );
  }
}

class _LeavesPainter extends CustomPainter {
  final List<_Leaf> leaves;
  final ValueNotifier<double> seconds;

  _LeavesPainter(this.leaves, this.seconds) : super(repaint: seconds);

  // The keyframes of the web's falling-leaf animation, every 20%
  static const List<double> _drift = [0, 0.25, -0.4, 0.6, -0.5, 1];
  static const List<double> _height = [-0.1, 0.2, 0.4, 0.6, 0.8, 1.15];
  static const List<double> _turn = [0, 0.2, 0.45, 0.7, 0.85, 1];

  /// Lucide's "leaf" icon on its 24x24 grid.
  static final Path _shape = Path()
    ..moveTo(11, 20)
    ..arcToPoint(const Offset(9.8, 6.2), radius: const Radius.circular(7))
    ..cubicTo(15.5, 3.7, 20, 4, 20, 4)
    ..cubicTo(20, 4, 20.3, 8.5, 17.8, 14.2)
    ..arcToPoint(const Offset(11, 20), radius: const Radius.circular(7))
    ..close()
    ..moveTo(8, 16)
    ..cubicTo(10.5, 13.5, 13, 11.5, 16, 10);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final leaf in leaves) {
      final progress = (seconds.value / leaf.duration + leaf.phase) % 1;
      final step = progress * (_height.length - 1);
      final i = math.min(step.floor(), _height.length - 2);
      double at(List<double> frames) =>
          frames[i] + (frames[i + 1] - frames[i]) * (step - i);

      canvas
        ..save()
        ..translate(
          leaf.x * size.width + leaf.drift * at(_drift),
          size.height * at(_height),
        )
        ..rotate(leaf.rotation * at(_turn))
        ..scale(leaf.size / 24)
        ..translate(-12, -12)
        ..drawPath(_shape, paint..color = leaf.color)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LeavesPainter oldDelegate) => false;
}
