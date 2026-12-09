import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import 'motion.dart';

enum AppButtonVariant {
  /// The main action of a page: filled forest green.
  primary,

  /// A second choice: outlined.
  outline,

  /// A quiet action with no box.
  ghost,

  /// Something that removes or signs out.
  danger,
}

enum AppButtonSize { large, small }

/// The SELARAS pill button: it shrinks when pressed, sweeps a highlight across
/// on tap and shows a spinner while work is in progress.
class AppButton extends StatefulWidget {
  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final IconData? iconLeft;
  final IconData? iconRight;
  final bool loading;
  final AppButtonVariant variant;
  final AppButtonSize size;

  /// Whether it fills the width available.
  final bool expand;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.iconLeft,
    this.iconRight,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.expand = true,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  void _tap() {
    HapticFeedback.lightImpact();
    if (!reduceMotion(context)) _sweep.forward(from: 0);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final (
      Color background,
      Color foreground,
      Color border,
    ) = switch (widget.variant) {
      AppButtonVariant.primary => (
        AppColors.secondary700,
        AppColors.neutral50,
        AppColors.secondary700,
      ),
      AppButtonVariant.outline => (
        AppColors.neutral50,
        AppColors.secondary800,
        AppColors.neutral500,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        AppColors.secondary600,
        Colors.transparent,
      ),
      AppButtonVariant.danger => (
        AppColors.tertiary200,
        AppColors.tertiary900,
        AppColors.tertiary400,
      ),
    };
    final small = widget.size == AppButtonSize.small;
    final flat = widget.variant == AppButtonVariant.ghost;

    return AnimatedScale(
      scale: _pressed && _enabled ? 0.97 : 1,
      duration: const Duration(milliseconds: 110),
      child: AnimatedOpacity(
        // A busy button stays fully visible; a disabled one fades
        opacity: widget.onPressed == null && !widget.loading ? 0.45 : 1,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: background,
          elevation: _enabled && !_pressed && !flat ? 1 : 0,
          shape: StadiumBorder(side: BorderSide(color: border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _enabled ? _tap : null,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            splashColor: foreground.withValues(alpha: 0.12),
            child: Stack(
              children: [
                Positioned.fill(child: _shimmer()),
                ConstrainedBox(
                  // 48px keeps even the small button easy to hit
                  constraints: BoxConstraints(
                    minHeight: small ? 48 : 52,
                    minWidth: widget.expand ? double.infinity : 48,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: small ? 18 : 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: widget.expand
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.iconLeft != null) ...[
                          Icon(widget.iconLeft, size: 20, color: foreground),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: small ? 14 : 15,
                              fontWeight: FontWeight.w700,
                              color: foreground,
                            ),
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: widget.loading
                              ? Padding(
                                  key: const ValueKey('spinner'),
                                  padding: const EdgeInsets.only(left: 12),
                                  child: SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: foreground,
                                      semanticsLabel: 'Memproses',
                                    ),
                                  ),
                                )
                              : widget.iconRight != null
                              ? Padding(
                                  key: const ValueKey('icon'),
                                  padding: const EdgeInsets.only(left: 10),
                                  child: Icon(
                                    widget.iconRight,
                                    size: 20,
                                    color: foreground,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _shimmer() {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _sweep,
        builder: (context, _) {
          if (!_sweep.isAnimating) return const SizedBox.shrink();
          return FractionalTranslation(
            translation: Offset(_sweep.value * 2 - 1, 0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
