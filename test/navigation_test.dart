import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/constants/app_colors.dart';
import 'package:selaras_mobile/features/challenges/data/challenges_api.dart';
import 'package:selaras_mobile/features/feed/services/feed_api.dart';

import 'support/fake_backend.dart';

/// Home shortcut -> the page title it opens.
const pages = {
  'Akun': 'Akun',
  'Artikel': 'Artikel',
  'Challenge': 'Challenge',
  'Feed': 'Feed',
  'Donasi': 'Donasi',
  'Bantuan': 'Bantuan',
};

Finder _shortcut(String label) => find.descendant(
  of: find.byKey(const Key('shortcuts')),
  matching: find.text(label),
);

Finder _title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

/// Navigation is the same for guests, so no account is needed.
Future<void> _pumpApp(WidgetTester tester) =>
    pumpApp(tester, guest: true, size: const Size(800, 2000));

void main() {
  setUp(() {
    ChallengesApi.defaultClientFactory = () => MockClient((request) async {
      if (request.url.path.endsWith('/weather/')) {
        return http.Response(
          '{"temperature":28,"condition":"Cerah","icon":"sun",'
          '"is_outdoor_friendly":true,"suggestion":"Cocok aktivitas hijau.",'
          '"location_label":"Jakarta (bawaan)","is_custom_location":false,'
          '"latitude":-6.2088,"longitude":106.8456,"is_fallback":false}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        '[]',
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    FeedApi.defaultClientFactory = () => MockClient(
      (_) async => http.Response(
        '{"data":[],"meta":{"page":1,"total_pages":1}}',
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
  });

  tearDown(() {
    FeedApi.defaultClientFactory = http.Client.new;
    ChallengesApi.defaultClientFactory = http.Client.new;
  });

  testWidgets('has no sidebar and no menu button anywhere', (tester) async {
    await _pumpApp(tester);
    expect(find.byType(Drawer), findsNothing);
    expect(find.byTooltip('Open navigation menu'), findsNothing);

    for (final label in pages.keys) {
      await tester.tap(_shortcut(label));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsNothing, reason: label);
      expect(
        find.byTooltip('Open navigation menu'),
        findsNothing,
        reason: label,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Beranda is clean: no top bar at all', (tester) async {
    await _pumpApp(tester);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('every page opens from Beranda and has a back button', (
    tester,
  ) async {
    await _pumpApp(tester);

    for (final entry in pages.entries) {
      await tester.tap(_shortcut(entry.key));
      await tester.pumpAndSettle();

      expect(_title(entry.value), findsOneWidget, reason: entry.key);
      final back = find.byType(BackButton);
      expect(back, findsOneWidget, reason: '${entry.key} needs a back button');
      expect(tester.getSize(back).shortestSide, greaterThanOrEqualTo(48));

      // A plain bar on the page: no coloured band across the top
      final bar = find.byType(AppBar);
      expect(
        tester.widget<AppBar>(bar).backgroundColor ??
            Theme.of(tester.element(bar)).appBarTheme.backgroundColor,
        AppColors.neutralSurface,
        reason: '${entry.key} should not have a coloured header',
      );

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('Akses cepat'), findsOneWidget, reason: entry.key);
    }
  });

  testWidgets('a page opened from the bottom bar goes back to Beranda', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(_shortcut('Bantuan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Akun').last);
    await tester.pumpAndSettle();
    expect(_title('Akun'), findsOneWidget);

    // Swapped, not stacked: one step back is Beranda
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Akses cepat'), findsOneWidget);
  });

  testWidgets('the system back gesture also returns to Beranda', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(_shortcut('Feed'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Akses cepat'), findsOneWidget);
  });
}
