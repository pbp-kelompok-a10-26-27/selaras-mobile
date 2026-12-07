import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';

/// Gives its child the SELARAS press: it dips slightly under the finger and
/// springs back. It only watches the pointer, so an [InkWell] inside keeps its
/// ripple and focus handling.
class Pressable extends StatefulWidget {
  final Widget child;

  /// Leave out when the child already handles taps.
  final VoidCallback? onTap;

  const Pressable({super.key, required this.child, this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  Offset? _start;

  void _set(Offset? start) {
    if (mounted && start != _start) setState(() => _start = start);
  }

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    var child = widget.child;
    if (widget.onTap != null) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap!();
        },
        child: child,
      );
    }

    return Listener(
      onPointerDown: (event) => _set(event.position),
      onPointerUp: (_) => _set(null),
      onPointerCancel: (_) => _set(null),
      // Moving away means the user is scrolling, not pressing
      onPointerMove: (event) {
        final start = _start;
        if (start != null && (event.position - start).distance > kTouchSlop) {
          _set(null);
        }
      },
      child: AnimatedScale(
        scale: _start != null && !still ? 0.97 : 1,
        duration: Duration(milliseconds: _start != null ? 90 : 220),
        curve: _start != null ? Curves.easeOut : Curves.easeOutBack,
        child: child,
      ),
    );
  }
}
