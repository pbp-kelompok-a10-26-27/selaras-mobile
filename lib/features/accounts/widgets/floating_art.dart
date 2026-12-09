import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/motion.dart';

/// The website's illustration: two slowly floating blobs, two dots and an icon
/// tile in the middle. Tapping it gives the tile a little spin.
class FloatingArt extends StatefulWidget {
  final IconData icon;
  final double size;

  const FloatingArt({super.key, required this.icon, this.size = 150});

  @override
  State<FloatingArt> createState() => _FloatingArtState();
}

class _FloatingArtState extends State<FloatingArt>
    with TickerProviderStateMixin {
  late final AnimationController _first = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2250),
  );
  late final AnimationController _second = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2750),
  );
  double _turns = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final controller in [_first, _second]) {
      if (reduceMotion(context)) {
        controller
          ..stop()
          ..value = 0;
      } else if (!controller.isAnimating) {
        controller.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Widget _blob(
    AnimationController controller,
    Path path,
    Color color, {
    required double lift,
    required double tilt,
    double inset = 0,
  }) {
    return Positioned.fill(
      child: Padding(
        padding: EdgeInsets.all(inset),
        child: AnimatedBuilder(
          animation: controller,
          child: CustomPaint(painter: _BlobPainter(path, color)),
          builder: (context, child) {
            final t = Curves.easeInOut.transform(controller.value);
            return Transform.translate(
              offset: Offset(0, lift * t),
              child: Transform.rotate(
                angle: tilt * t * math.pi / 180,
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _dot(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final tile = size * 0.4;

    return ExcludeSemantics(
      child: GestureDetector(
        onTap: reduceMotion(context) ? null : () => setState(() => _turns++),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _blob(
                _first,
                _BlobPainter.first,
                AppColors.primary300.withValues(alpha: 0.4),
                lift: -8,
                tilt: 1.5,
              ),
              _blob(
                _second,
                _BlobPainter.second,
                AppColors.tertiary300.withValues(alpha: 0.5),
                lift: 6,
                tilt: -1.5,
                inset: 8,
              ),
              AnimatedRotation(
                turns: _turns,
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                child: Container(
                  width: tile,
                  height: tile,
                  decoration: BoxDecoration(
                    color: AppColors.neutral50,
                    borderRadius: BorderRadius.circular(tile * 0.3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary900.withValues(alpha: 0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      widget.icon,
                      key: ValueKey(widget.icon),
                      size: tile * 0.46,
                      color: AppColors.secondary600,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 14,
                child: _dot(8, AppColors.primary600),
              ),
              Positioned(
                bottom: 10,
                left: 18,
                child: _dot(12, AppColors.tertiary400),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints one of the website's blob shapes, defined on a 200x200 view box
/// centred on the origin.
class _BlobPainter extends CustomPainter {
  final Path path;
  final Color color;

  _BlobPainter(this.path, this.color);

  static final Path first = _parse(
    '41.5,-52.1 52.6,-41.8,59.8,-27.5,62.4,-12.3 65,2.9,63,19,55.3,31.7 '
    '47.6,44.4,34.2,53.7,19.3,58.8 4.4,63.9,-12,64.8,-27.4,59.2 '
    '-42.8,53.6,-57.2,41.5,-64.1,25.8 -71,10,-70.4,-9.4,-62.7,-24.8 '
    '-55,-40.2,-40.2,-51.6,-25.4,-57.4 -10.6,-63.2,4.2,-63.4,18.8,-59.5 '
    '33.4,-55.6,30.4,-62.4,41.5,-52.1',
  );

  static final Path second = _parse(
    '38.1,-48.5 48.8,-37.8,56.5,-23.7,58.8,-8.5 61.1,6.7,58,23,49.2,35.8 '
    '40.4,48.6,25.9,57.9,9.8,59.8 -6.3,61.7,-24,56.2,-37.7,45.8 '
    '-51.4,35.4,-61.1,20.1,-62.9,3.7 -64.7,-12.7,-58.6,-30.2,-46.8,-41.3 '
    '-35,-52.4,-17.5,-57.1,-0.7,-56.1 16.1,-55.1,27.4,-59.2,38.1,-48.5',
  );

  /// A start point followed by groups of six numbers, one cubic curve each.
  static Path _parse(String numbers) {
    final n = numbers.split(RegExp('[ ,]+')).map(double.parse).toList();
    final path = Path()..moveTo(n[0], n[1]);
    for (var i = 2; i + 5 < n.length; i += 6) {
      path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5]);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      // Slightly tighter than the 200 view box, so they frame the tile
      ..scale(size.width / 160, size.height / 160)
      ..drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.path != path;
}
