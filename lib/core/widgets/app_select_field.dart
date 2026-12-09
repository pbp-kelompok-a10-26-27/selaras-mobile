import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import 'app_bottom_sheet.dart';

/// The mobile dropdown: looks like a text field and opens its choices in a
/// bottom sheet, within reach of the thumb.
class AppSelectField<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<SheetOption<T>> options;

  /// `null` disables the field.
  final ValueChanged<T>? onChanged;

  const AppSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  Future<void> _choose(BuildContext context) async {
    final choice = await showOptionSheet<_Choice<T>>(
      context,
      title: label,
      selected: null,
      // Wrapped, so that choosing a `null` value differs from dismissing
      options: [
        for (final option in options)
          SheetOption(
            value: _Choice(option.value),
            label: option.label,
            subtitle: option.subtitle,
            icon: option.value == value ? LucideIcons.circleCheck : option.icon,
          ),
      ],
    );
    if (choice != null && choice.value != value) onChanged?.call(choice.value);
  }

  @override
  Widget build(BuildContext context) {
    final current = options.where((option) => option.value == value);
    final radius = BorderRadius.circular(12);

    return Semantics(
      button: true,
      enabled: onChanged != null,
      child: InkWell(
        borderRadius: radius,
        onTap: onChanged == null ? null : () => _choose(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: AppColors.neutral50,
            suffixIcon: const Icon(LucideIcons.chevronDown, size: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.neutral400),
            ),
            border: OutlineInputBorder(borderRadius: radius),
          ),
          child: Text(
            current.isEmpty ? '' : current.first.label,
            style: const TextStyle(fontSize: 14, color: AppColors.secondary900),
          ),
        ),
      ),
    );
  }
}

class _Choice<T> {
  final T value;

  const _Choice(this.value);
}
