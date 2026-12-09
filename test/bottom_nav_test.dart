import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/widgets/app_bottom_nav.dart';

import 'support/fake_backend.dart';
import 'support/fake_profile.dart';

const home = 'Akses cepat';

Finder tab(String label) =>
    find.descendant(of: find.byType(AppBottomNav), matching: find.text(label));

Finder title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late FakeBackend backend;

  setUp(() {
    backend = FakeBackend();
    FakeProfile(backend);
  });

  testWidgets('switches between the top-level pages without stacking them', (
    tester,
  ) async {
    await pumpApp(tester, backend: backend, session: savedSession());

    await tapAndSettle(tester, tab('Akun'));
    expect(title('Akun'), findsOneWidget);
    await tapAndSettle(tester, tab('Bantuan'));
    expect(title('Bantuan'), findsOneWidget);
    await tapAndSettle(tester, tab('Notifikasi'));
    expect(title('Notifikasi'), findsOneWidget);

    // One back press returns home
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(home), findsOneWidget);
  });

  testWidgets('the home tab returns home', (tester) async {
    await pumpApp(tester, backend: backend, session: savedSession());

    await tapAndSettle(tester, tab('Akun'));
    await tapAndSettle(tester, tab('Beranda'));

    expect(find.text(home), findsOneWidget);
  });

  testWidgets('a guest sees an invitation on the account tab', (tester) async {
    await pumpApp(tester, backend: backend, guest: true);

    await tapAndSettle(tester, tab('Akun'));

    expect(find.text('Kamu belum masuk'), findsOneWidget);
    // Only public content was asked for
    expect(
      backend.requests.where((r) => r.headers.containsKey('Authorization')),
      isEmpty,
    );
  });
}
