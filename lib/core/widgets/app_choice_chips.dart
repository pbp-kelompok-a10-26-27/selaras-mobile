import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// A row of pill filters; exactly one is selected.
class AppChoiceChips<T> extends StatelessWidget {
  /// Value to label, in display order.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const AppChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final option in options.entries)
          ChoiceChip(
            label: Text(option.value),
            selected: option.key == selected,
            onSelected: (_) => onSelected(option.key),
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            shape: const StadiumBorder(),
            backgroundColor: AppColors.neutral50,
            selectedColor: AppColors.secondary700,
            side: BorderSide(
              color: option.key == selected
                  ? AppColors.secondary700
                  : AppColors.neutral500,
            ),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: option.key == selected
                  ? AppColors.neutral50
                  : AppColors.secondary800,
            ),
          ),
      ],
    );
  }
}
