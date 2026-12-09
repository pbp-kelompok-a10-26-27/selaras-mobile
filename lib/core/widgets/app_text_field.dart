import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

/// The SELARAS input: rounded outline, leading icon, floating label and, for
/// passwords, an animated show/hide toggle.
class AppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isPassword;
  final String? errorText;
  final bool enabled;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  /// Stops typing at this length.
  final int? maxLength;

  /// Whether [maxLength] is shown as a counter.
  final bool showCounter;
  final int maxLines;
  final String? helperText;
  final TextCapitalization textCapitalization;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.isPassword = false,
    this.errorText,
    this.enabled = true,
    this.focusNode,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.maxLength,
    this.showCounter = true,
    this.maxLines = 1,
    this.helperText,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _visible = false;

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;

    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      obscureText: widget.isPassword && !_visible,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.textCapitalization,
      maxLength: widget.maxLength,
      // A password field cannot be more than one line
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      minLines: 1,
      textInputAction: widget.textInputAction,
      autofillHints: widget.enabled ? widget.autofillHints : null,
      autocorrect: false,
      enableSuggestions: false,
      cursorColor: AppColors.secondary600,
      style: const TextStyle(fontSize: 14, color: AppColors.secondary900),
      onChanged: widget.onChanged,
      // "Next" moves focus by itself; only "done" submits
      onSubmitted: widget.textInputAction == TextInputAction.done
          ? (_) => widget.onSubmitted?.call()
          : null,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        errorMaxLines: 4,
        helperText: widget.helperText,
        helperMaxLines: 3,
        counterText: widget.showCounter ? null : '',
        alignLabelWithHint: true,
        filled: true,
        fillColor: AppColors.neutral50,
        // The side padding also keeps the floating label clear of the corner
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        labelStyle: const TextStyle(fontSize: 14, color: AppColors.neutral800),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.error)
                ? AppColors.tertiary800
                : AppColors.secondary600,
          ),
        ),
        errorStyle: const TextStyle(fontSize: 12, color: AppColors.tertiary800),
        prefixIcon: Icon(widget.icon, size: 20),
        prefixIconColor: hasError
            ? AppColors.tertiary700
            : AppColors.secondary300,
        suffixIcon: widget.isPassword ? _toggle() : null,
        border: _border(AppColors.neutral400),
        enabledBorder: _border(AppColors.neutral400),
        disabledBorder: _border(AppColors.neutral400),
        focusedBorder: _border(AppColors.secondary600, 1.8),
        errorBorder: _border(AppColors.tertiary600),
        focusedErrorBorder: _border(AppColors.tertiary700, 1.8),
      ),
    );
  }

  Widget _toggle() {
    return IconButton(
      tooltip: _visible ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi',
      onPressed: widget.enabled
          ? () => setState(() => _visible = !_visible)
          : null,
      color: _visible ? AppColors.secondary600 : AppColors.neutral800,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: animation, child: child),
        ),
        child: Icon(
          _visible ? LucideIcons.eyeOff : LucideIcons.eye,
          key: ValueKey(_visible),
          size: 20,
        ),
      ),
    );
  }
}
