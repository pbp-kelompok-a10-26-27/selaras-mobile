import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/core/theme/breakpoints.dart';
import 'package:selaras_mobile/core/widgets/app_bottom_nav.dart';
import 'package:selaras_mobile/core/widgets/app_bottom_sheet.dart';
import 'package:selaras_mobile/core/widgets/app_button.dart';
import 'package:selaras_mobile/core/widgets/app_card.dart';
import 'package:selaras_mobile/core/widgets/app_choice_chips.dart';
import 'package:selaras_mobile/core/widgets/app_progress_bar.dart';
import 'package:selaras_mobile/core/widgets/app_quick_action.dart';
import 'package:selaras_mobile/core/widgets/app_segmented.dart';
import 'package:selaras_mobile/core/widgets/app_select_field.dart';
import 'package:selaras_mobile/core/widgets/app_states.dart';
import 'package:selaras_mobile/core/widgets/app_text_field.dart';
import 'package:selaras_mobile/core/widgets/count_up.dart';
import 'package:selaras_mobile/core/widgets/feedback.dart';
import 'package:selaras_mobile/core/widgets/pressable.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Center(child: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

/// Opens something that needs a context, from a button press.
Future<void> _open(
  WidgetTester tester,
  void Function(BuildContext context) open,
) async {
  await _pump(
    tester,
    Builder(
      builder: (context) =>
          TextButton(onPressed: () => open(context), child: const Text('buka')),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  group('AppButton', () {
    testWidgets('runs its action and is at least 48px tall', (tester) async {
      var taps = 0;
      await _pump(tester, AppButton(label: 'Simpan', onPressed: () => taps++));

      await tester.tap(find.text('Simpan'));
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(AppButton)).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('ignores taps while loading or disabled', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        Column(
          children: [
            AppButton(label: 'Proses', loading: true, onPressed: () => taps++),
            const AppButton(label: 'Mati', onPressed: null),
          ],
        ),
      );

      await tester.tap(find.text('Proses'));
      await tester.tap(find.text('Mati'));
      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('loading and error states', () {
    testWidgets('a list skeleton holds the place of the content', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppListSkeleton(count: 2, semanticsLabel: 'Memuat artikel'),
      );

      expect(find.byType(AppSkeleton), findsNWidgets(2));
      expect(find.bySemanticsLabel('Memuat artikel'), findsOneWidget);
    });

    testWidgets('an error says what happened and offers a retry', (
      tester,
    ) async {
      var retries = 0;
      await _pump(
        tester,
        AppMessageState.error(
          message: 'Server lagi sibuk.',
          onRetry: () => retries++,
        ),
      );

      expect(find.text('Gagal memuat'), findsOneWidget);
      expect(find.text('Server lagi sibuk.'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      expect(retries, 1);
    });
  });

  group('AppTextField', () {
    testWidgets('counts characters up to its limit', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        AppTextField(
          controller: controller,
          label: 'Bio',
          icon: Icons.edit,
          maxLength: 10,
          maxLines: 3,
          helperText: 'Ceritain kamu, singkat aja.',
        ),
      );
      expect(find.text('Ceritain kamu, singkat aja.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'abcdefghijklmnop');
      await tester.pump();
      expect(controller.text, 'abcdefghij');
      expect(find.text('10/10'), findsOneWidget);
    });
  });

  group('confirm sheet', () {
    testWidgets('answers true only when confirmed', (tester) async {
      bool? answer;
      Future<void> ask(BuildContext context) async {
        answer = await showConfirmSheet(
          context,
          title: 'Hapus foto?',
          message: 'Fotomu bakal diganti inisial.',
          confirmLabel: 'Hapus',
          danger: true,
        );
      }

      await _open(tester, ask);
      expect(find.text('Hapus foto?'), findsOneWidget);
      await tester.tap(find.text('Nggak jadi'));
      await tester.pumpAndSettle();
      expect(answer, isFalse);

      await _open(tester, ask);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(answer, isTrue);
    });

    testWidgets('treats a dismissed sheet as no', (tester) async {
      bool? answer;
      await _open(tester, (context) async {
        answer = await showConfirmSheet(
          context,
          title: 'Keluar?',
          message: 'Yakin?',
          confirmLabel: 'Keluar',
        );
      });

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(answer, isFalse);
    });
  });

  group('AppSelectField (dropdown)', () {
    testWidgets('picks an option from a bottom sheet', (tester) async {
      String selected = 'a';
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => AppSelectField<String>(
            label: 'Lencana utama',
            value: selected,
            options: const [
              SheetOption(value: 'a', label: 'Daun'),
              SheetOption(value: 'b', label: 'Pohon'),
            ],
            onChanged: (value) => setState(() => selected = value),
          ),
        ),
      );
      expect(find.text('Daun'), findsOneWidget);

      await tester.tap(find.text('Daun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pohon'));
      await tester.pumpAndSettle();

      expect(selected, 'b');
      expect(find.text('Pohon'), findsOneWidget);
    });
  });

  group('AppChoiceChips', () {
    testWidgets('reports the chosen filter', (tester) async {
      String? chosen;
      await _pump(
        tester,
        AppChoiceChips<String>(
          options: const {'all': 'Semua', 'locked': 'Terkunci'},
          selected: 'all',
          onSelected: (value) => chosen = value,
        ),
      );

      await tester.tap(find.text('Terkunci'));
      expect(chosen, 'locked');
    });
  });

  group('AppBottomNav', () {
    testWidgets('labels every destination and reports taps', (tester) async {
      AppTab? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNav(
              current: AppTab.home,
              onSelected: (tab) => chosen = tab,
            ),
          ),
        ),
      );
      for (final label in ['Beranda', 'Bantuan', 'Notifikasi', 'Akun']) {
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Akun'));
      expect(chosen, AppTab.account);
    });

    testWidgets('does nothing when the current tab is tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNav(
              current: AppTab.home,
              onSelected: (_) => taps++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Beranda'));
      expect(taps, 0);
    });
  });

  group('cards and states', () {
    testWidgets('a menu row is tappable as a whole', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        AppCard(
          padding: EdgeInsets.zero,
          child: AppMenuRow(
            icon: Icons.key,
            title: 'Ganti kata sandi',
            subtitle: 'Biar akunmu aman',
            onTap: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Biar akunmu aman'));
      expect(taps, 1);
    });

    testWidgets('a message state offers a way forward', (tester) async {
      var retries = 0;
      await _pump(
        tester,
        AppMessageState(
          icon: Icons.wifi_off,
          title: 'Gagal memuat',
          message: 'Cek koneksimu.',
          actionLabel: 'Coba lagi',
          onAction: () => retries++,
        ),
      );

      await tester.tap(find.text('Coba lagi'));
      expect(retries, 1);
    });

    testWidgets('the progress bar announces its percentage', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        const SizedBox(
          width: 200,
          child: AppProgressBar(value: 0.75, label: 'Kelengkapan profil'),
        ),
      );

      expect(
        tester.getSemantics(find.byType(AppProgressBar)),
        matchesSemantics(label: 'Kelengkapan profil', value: '75%'),
      );
      semantics.dispose();
    });
  });

  group('Pressable', () {
    testWidgets('shrinks while held and springs back', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        Pressable(
          onTap: () => taps++,
          child: const SizedBox(width: 120, height: 60, child: Text('Tekan')),
        ),
      );
      double scale() =>
          tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

      final press = await tester.startGesture(
        tester.getCenter(find.text('Tekan')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(scale(), lessThan(1));

      await press.up();
      await tester.pumpAndSettle();
      expect(scale(), 1);
      expect(taps, 1);
    });
  });

  group('AppSegmented', () {
    testWidgets('switches section and says which is selected', (tester) async {
      final semantics = tester.ensureSemantics();
      var selected = 0;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => AppSegmented(
            labels: const ['Aktivitas', 'Pengaturan'],
            selected: selected,
            onSelected: (index) => setState(() => selected = index),
          ),
        ),
      );

      await tester.tap(find.text('Pengaturan'));
      await tester.pumpAndSettle();

      expect(selected, 1);
      expect(
        tester.getSemantics(find.text('Pengaturan')),
        matchesSemantics(
          label: 'Pengaturan',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('AppQuickAction', () {
    testWidgets('is a labelled target of at least 48px', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        AppQuickAction(
          icon: Icons.edit,
          label: 'Edit profil',
          onTap: () => taps++,
        ),
      );

      final size = tester.getSize(find.byType(AppQuickAction));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Edit profil'));
      expect(taps, 1);
    });
  });

  group('CountUp', () {
    testWidgets('counts from zero to the value', (tester) async {
      await _pump(tester, const CountUp(120, suffix: ' hari'));
      expect(find.text('0 hari'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('120 hari'), findsOneWidget);
    });

    testWidgets('shows the value at once when motion is reduced', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: CountUp(7),
          ),
        ),
      );

      expect(find.text('7'), findsOneWidget);
    });
  });

  test('two panes start at tablet and landscape widths', () {
    expect(Breakpoints.isWide(390), isFalse);
    expect(Breakpoints.isWide(719), isFalse);
    expect(Breakpoints.isWide(720), isTrue);
  });

  group('toast', () {
    testWidgets('can offer to undo', (tester) async {
      var undone = false;
      await _open(
        tester,
        (context) => showToast(
          ScaffoldMessenger.of(context),
          title: 'Lencana terpasang',
          message: 'Sekarang tampil di samping namamu.',
          actionLabel: 'Batalkan',
          onAction: () => undone = true,
        ),
      );

      await tester.tap(find.text('Batalkan'));
      await tester.pumpAndSettle();
      expect(undone, isTrue);
    });
  });
}
