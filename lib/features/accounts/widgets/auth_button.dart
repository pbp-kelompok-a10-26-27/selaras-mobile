import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import 'motion.dart';

enum AuthButtonVariant { secondary, neutral }

/// The website's button: it shrinks when pressed, sweeps a highlight across on
/// tap and shows a spinner while work is in progress.
class AuthButton extends StatefulWidget {
  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final IconData? iconLeft;
  final IconData? iconRight;
  final bool loading;
  final AuthButtonVariant variant;

  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.iconLeft,
    this.iconRight,
    this.loading = false,
    this.variant = AuthButtonVariant.secondary,
  });

  @override
  State<AuthButton> createState() => _AuthButtonState();
}

class _AuthButtonState extends State<AuthButton>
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
    final dark = widget.variant == AuthButtonVariant.secondary;
    final foreground = dark ? AppColors.neutral50 : AppColors.secondary800;
    final radius = BorderRadius.circular(12);

    return AnimatedScale(
      scale: _pressed && _enabled ? 0.97 : 1,
      duration: const Duration(milliseconds: 110),
      child: AnimatedOpacity(
        // A busy button stays fully visible; a disabled one fades
        opacity: widget.onPressed == null && !widget.loading ? 0.45 : 1,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: dark ? AppColors.secondary700 : AppColors.neutral50,
          elevation: _enabled && !_pressed ? 1.5 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: dark ? AppColors.secondary700 : AppColors.neutral400,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _enabled ? _tap : null,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            splashColor: foreground.withValues(alpha: 0.12),
            child: Stack(
              children: [
                Positioned.fill(child: _shimmer()),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 50,
                    minWidth: double.infinity,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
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
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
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

/// The "Belum punya akun? Daftar sekarang >" style line under a form.
class AuthSwitchLink extends StatelessWidget {
  final String prompt;
  final String action;
  final VoidCallback? onPressed;

  const AuthSwitchLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prompt,
          style: const TextStyle(fontSize: 14, color: AppColors.neutral800),
        ),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.secondary600,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(action)),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right, size: 18),
            ],
          ),
        ),
      ],
    );
  }
}
