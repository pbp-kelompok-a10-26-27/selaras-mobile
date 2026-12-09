import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/constants/app_colors.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';

/// Plain Material widgets must come out looking like the design system, so a
/// screen does not need to restyle them itself.
void main() {
  final theme = AppTheme.lightTheme;
  const states = <WidgetState>{};

  test('headers are a plain bar with readable text', () {
    // A plain bar on the page, not a coloured band
    expect(theme.appBarTheme.backgroundColor, AppColors.neutralSurface);
    expect(theme.appBarTheme.foregroundColor, AppColors.secondary900);
  });

  test('the main action colour is forest green, errors are rose', () {
    expect(theme.colorScheme.primary, AppColors.secondary700);
    expect(theme.colorScheme.onPrimary, AppColors.neutral50);
    expect(theme.colorScheme.error, AppColors.tertiary900);
  });

  test('every button is a pill at least 48px tall', () {
    for (final style in [
      theme.filledButtonTheme.style,
      theme.elevatedButtonTheme.style,
      theme.outlinedButtonTheme.style,
      theme.textButtonTheme.style,
    ]) {
      expect(style?.shape?.resolve(states), isA<StadiumBorder>());
      expect(
        style?.minimumSize?.resolve(states)?.height,
        greaterThanOrEqualTo(48),
      );
    }
  });

  test('cards are flat white panels with a warm border', () {
    final card = theme.cardTheme;
    expect(card.color, AppColors.neutral50);
    expect(card.elevation, 0);
    final shape = card.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(18));
    expect(shape.side.color, AppColors.neutral400);
  });

  test('inputs match the SELARAS text field', () {
    final input = theme.inputDecorationTheme;
    expect(input.filled, isTrue);
    expect(input.fillColor, AppColors.neutral50);
    final border = input.enabledBorder! as OutlineInputBorder;
    expect(border.borderRadius, BorderRadius.circular(12));
    expect(border.borderSide.color, AppColors.neutral400);
  });

  testWidgets('a full-width button still fits beside others in a row', (
    tester,
  ) async {
    // A minimum width of infinity in the theme would overflow here
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Row(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Satu')),
              OutlinedButton(onPressed: () {}, child: const Text('Dua')),
              TextButton(onPressed: () {}, child: const Text('Tiga')),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
