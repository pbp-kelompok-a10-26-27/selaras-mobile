import 'package:flutter/material.dart';

import 'motion.dart';

/// A number that runs up to its value when it appears. Screen readers hear the
/// final value only.
class CountUp extends StatelessWidget {
  final int value;
  final String suffix;
  final TextStyle? style;

  const CountUp(this.value, {super.key, this.suffix = '', this.style});

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return Text('$value$suffix', style: style);

    return Semantics(
      label: '$value$suffix',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, current, _) =>
            Text('${current.round()}$suffix', style: style),
      ),
    );
  }
}
