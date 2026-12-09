import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/widgets/app_quick_action.dart';
import 'package:selaras_mobile/core/widgets/home_icons.dart';

void main() {
  test('every illustration file exists', () {
    for (final icon in HomeIcon.values) {
      expect(File(icon.asset).existsSync(), isTrue, reason: icon.asset);
    }
  });

  testWidgets('every illustration draws without errors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final icon in HomeIcon.values)
                SvgPicture.asset(
                  icon.asset,
                  width: 56,
                  height: 56,
                  placeholderBuilder: (_) => const Text('memuat'),
                  errorBuilder: (_, error, _) => Text('rusak ${icon.name}'),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('rusak'), findsNothing);
    expect(find.byType(SvgPicture), findsNWidgets(HomeIcon.values.length));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a quick action shows its picture and keeps its label', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppQuickAction(
            illustration: HomeIcon.challenges,
            label: 'Challenge',
            onTap: () => taps++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('Challenge'), findsOneWidget);
    await tester.tap(find.text('Challenge'));
    expect(taps, 1);
    // Big enough to hit comfortably
    expect(tester.getSize(find.byType(SvgPicture)).shortestSide, 52);
  });
}
