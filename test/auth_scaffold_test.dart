import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/features/accounts/widgets/auth_scaffold.dart';

/// Measures 1000 tall when asked ahead of layout, then lays out 1010 tall: what
/// a browser's text measuring can do, a few pixels apart.
class _Lying extends LeafRenderObjectWidget {
  const _Lying();

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLying();
}

class _RenderLying extends RenderBox {
  @override
  double computeMinIntrinsicHeight(double width) => 1000;

  @override
  double computeMaxIntrinsicHeight(double width) => 1000;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  void performLayout() => size = constraints.constrain(const Size(100, 1010));
}

void main() {
  testWidgets('a wide form whose measured height is a little short does not '
      'overflow', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AuthScaffold(
          icon: Icons.eco,
          eyebrow: 'Uji',
          tagline: 'Uji',
          child: Column(children: [_Lying(), Text('Masuk')]),
        ),
      ),
    );
    // The falling leaves never settle, so step through the entrance by time
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
