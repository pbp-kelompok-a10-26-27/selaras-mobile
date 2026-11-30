import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';

/// The website's input: rounded outline, leading icon, floating label and, for
/// passwords, an animated show/hide toggle.
class AuthTextField extends StatefulWidget {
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

  const AuthTextField({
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
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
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
