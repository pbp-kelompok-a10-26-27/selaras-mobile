import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';

void main() {
  testWidgets('SelarasApp smoke test and baseline render', (tester) async {
    // A first launch opens on sign in
    await pumpApp(tester);

    // Verify that the title SELARAS is present.
    expect(find.text('SELARAS'), findsWidgets);
    expect(find.text('Selamat datang lagi!'), findsOneWidget);
  });
}
