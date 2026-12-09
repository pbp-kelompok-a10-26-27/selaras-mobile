import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/motion.dart';
import 'choice_icons.dart';

/// One answer to tap: a big card with a picture, or a small pill when there
/// are many. Tapping again takes the answer back.
class ChoiceTile extends StatelessWidget {
  final String value;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool pill;

  const ChoiceTile({
    super.key,
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
    this.pill = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.neutral50 : AppColors.secondary900;
    final icon = Icon(
      selected && !pill ? LucideIcons.check : choiceIcon(value),
      size: pill ? 18 : 24,
      color: selected ? AppColors.neutral50 : AppColors.secondary600,
    );
    final text = Text(
      label,
      textAlign: pill ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: pill ? 13 : 14,
        color: foreground,
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        key: Key('choice-$value'),
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected ? AppColors.secondary700 : AppColors.neutral50,
          borderRadius: BorderRadius.circular(pill ? 24 : 18),
          border: Border.all(
            color: selected ? AppColors.secondary700 : AppColors.neutral500,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.secondary700.withValues(alpha: .25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(pill ? 24 : 18),
            onTap: onTap,
            child: Padding(
              padding: pill
                  ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
                  : const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              child: pill
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [icon, const SizedBox(width: 8), text],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [icon, const SizedBox(height: 8), text],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
