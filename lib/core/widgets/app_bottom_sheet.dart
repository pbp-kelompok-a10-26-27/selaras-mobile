import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import 'app_button.dart';

/// One choice inside an option sheet.
class SheetOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool danger;

  const SheetOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.danger = false,
  });
}

/// The rounded panel that slides up from the bottom, with a drag handle and a
/// title. It scrolls when the content is taller than the screen.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.neutral50,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
          const SizedBox(height: 12),
          builder(context),
        ],
      ),
    ),
  );
}

/// Asks before doing something that matters. Dismissing the sheet means no.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Nggak jadi',
  bool danger = false,
  Key? confirmKey,
}) async {
  final confirmed = await showAppSheet<bool>(
    context,
    title: title,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: const TextStyle(height: 1.5, color: AppColors.neutral900),
        ),
        const SizedBox(height: 20),
        AppButton(
          key: confirmKey,
          label: confirmLabel,
          variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
          onPressed: () => Navigator.pop(context, true),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.outline,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A list of choices; returns the picked value, or `null` when dismissed.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
  T? selected,
}) {
  return showAppSheet<T>(
    context,
    title: title,
    builder: (context) => Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          for (final option in options)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              minTileHeight: 56,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: option.icon == null
                  ? null
                  : Icon(
                      option.icon,
                      color: option.danger
                          ? AppColors.tertiary800
                          : AppColors.secondary600,
                    ),
              title: Text(
                option.label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: option.danger
                      ? AppColors.tertiary900
                      : AppColors.secondary900,
                ),
              ),
              subtitle: option.subtitle == null ? null : Text(option.subtitle!),
              trailing: option.value == selected
                  ? const Icon(
                      LucideIcons.circleCheck,
                      color: AppColors.secondary600,
                      semanticLabel: 'Dipilih',
                    )
                  : null,
              onTap: () => Navigator.pop(context, option.value),
            ),
        ],
      ),
    ),
  );
}
