import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/widgets/app_button.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/helpdesk/data/attachment_picker.dart';
import 'package:selaras_mobile/features/helpdesk/models/ticket.dart';
import 'package:selaras_mobile/features/helpdesk/state/reply_drafts.dart';

import 'package:selaras_mobile/features/helpdesk/screens/create_ticket_screen.dart';

import 'support/fake_backend.dart';
import 'support/fake_helpdesk.dart';

Finder title(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Finder inside(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

Finder button(String label) => find.widgetWithText(AppButton, label);

/// The text field with this key, or inside the widget with it.
Finder field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(TextField),
  matchRoot: true,
);

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

class _FakePicker extends AttachmentPicker {
  List<PickedImage> result = [];

  @override
  Future<List<PickedImage>> pick(AttachmentSource source, int limit) async =>
      result.take(limit).toList();
}

void main() {
  late FakeBackend backend;
  late FakeHelpdesk desk;
  late _FakePicker picker;
  final original = AttachmentPicker.instance;
  final png = Uint8List.fromList(tinyPng);

  setUp(() {
    backend = FakeBackend();
    desk = FakeHelpdesk(backend);
    AttachmentPicker.instance = picker = _FakePicker();
    ReplyDrafts.clear();
  });
  tearDown(() => AttachmentPicker.instance = original);

  Future<AuthController> openHelp(
    WidgetTester tester, {
    Size size = const Size(420, 2400),
    bool guest = false,
  }) async {
    final auth = await pumpApp(
      tester,
      backend: backend,
      session: guest ? null : savedSession(),
      guest: guest,
      size: size,
    );
    await tapAndSettle(tester, find.text('Bantuan').last);
    return auth;
  }

  Future<void> openTicket(WidgetTester tester, [String subject = '']) async {
    await openHelp(tester);
    await tapAndSettle(
      tester,
      find.text(subject.isEmpty ? 'Donasi belum masuk' : subject),
    );
  }

  group('ticket list', () {
    testWidgets('shows my tickets with their state', (tester) async {
      await openHelp(tester);

      expect(title('Bantuan'), findsOneWidget);
      expect(find.text('Ada yang bisa kami bantu?'), findsOneWidget);
      expect(find.text('3 tiket'), findsOneWidget);
      expect(find.text('Donasi belum masuk'), findsOneWidget);
      expect(find.text('#AAAAAAAA'), findsOneWidget);
      expect(inside('status-open', '1'), findsOneWidget);
      expect(inside('status-resolved', '0'), findsOneWidget);
    });

    testWidgets('a status tile filters, and tapping again clears', (
      tester,
    ) async {
      await openHelp(tester);

      await tapAndSettle(tester, find.byKey(const Key('status-closed')));
      expect(find.text('1 tiket cocok'), findsOneWidget);
      expect(find.text('Donasi belum masuk'), findsNothing);

      await tapAndSettle(tester, find.byKey(const Key('status-closed')));
      expect(find.text('3 tiket'), findsOneWidget);
    });

    testWidgets('searches, filters by priority and sorts', (tester) async {
      await openHelp(tester);

      await tester.enterText(field('ticket-search'), 'foto');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('Lupa cara ganti foto'), findsOneWidget);
      expect(find.text('Donasi belum masuk'), findsNothing);

      await tapAndSettle(tester, find.text('Hapus filter'));
      expect(find.text('3 tiket'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const Key('priority-filter')));
      await tapAndSettle(tester, find.text('Prioritas tinggi'));
      expect(find.text('1 tiket cocok'), findsOneWidget);
      await tapAndSettle(tester, find.text('Hapus filter'));

      await tapAndSettle(tester, find.byKey(const Key('sort-filter')));
      await tapAndSettle(tester, find.text('Terlama'));
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(
        top('Challenge nggak kehitung'),
        lessThan(top('Donasi belum masuk')),
      );
    });

    testWidgets('loads the next page on request', (tester) async {
      desk.pageSize = 2;
      await openHelp(tester);
      expect(find.text('Challenge nggak kehitung'), findsNothing);

      await tapAndSettle(tester, button('Muat lagi'));

      expect(find.text('Challenge nggak kehitung'), findsOneWidget);
      expect(button('Muat lagi'), findsNothing);
    });

    testWidgets('invites the first ticket', (tester) async {
      desk.tickets.clear();
      await openHelp(tester);

      expect(find.text('Belum ada tiket'), findsOneWidget);
      await tapAndSettle(tester, button('Buat tiket pertama'));
      expect(title('Tiket baru'), findsOneWidget);
    });

    testWidgets('says when nothing matches', (tester) async {
      await openHelp(tester);

      await tapAndSettle(tester, find.byKey(const Key('status-resolved')));

      expect(find.text('Nggak ada yang cocok'), findsOneWidget);
    });

    testWidgets('offers a retry when loading fails', (tester) async {
      desk.broken = true;
      await openHelp(tester);
      expect(find.text('Tiketnya belum kebuka'), findsOneWidget);

      desk.broken = false;
      await tapAndSettle(tester, button('Coba lagi'));

      expect(find.text('Donasi belum masuk'), findsOneWidget);
    });

    testWidgets('asks a guest to sign in', (tester) async {
      await openHelp(tester, guest: true);

      expect(find.text('Masuk dulu, yuk'), findsOneWidget);
      expect(button('Masuk'), findsOneWidget);
      expect(
        backend.requests.where((r) => r.url.path.contains('helpdesk')),
        isEmpty,
      );
    });

    testWidgets('a rejected session returns to sign in', (tester) async {
      final auth = await pumpApp(
        tester,
        backend: backend,
        session: savedSession(),
      );
      backend.token = 'revoked-elsewhere';

      await tapAndSettle(tester, find.text('Bantuan').last);

      expect(auth.isSignedIn, isFalse);
      expect(find.text('Selamat datang lagi!'), findsOneWidget);
      expect(find.textContaining('Sesi kamu udah habis'), findsOneWidget);
    });
  });

  group('ticket page', () {
    testWidgets('shows the ticket, its pictures and the conversation', (
      tester,
    ) async {
      await openTicket(tester);

      expect(title('#AAAAAAAA'), findsOneWidget);
      expect(find.text('Koordinator: Rani Admin'), findsOneWidget);
      expect(find.byKey(const Key('attachment-7')), findsOneWidget);
      expect(find.byKey(const Key('attachment-8')), findsOneWidget);
      expect(find.text('Halo, boleh kirim bukti transfernya?'), findsOneWidget);
      expect(find.text('Udah aku lampirin ya.'), findsOneWidget);
    });

    testWidgets('opens pictures full screen', (tester) async {
      await openTicket(tester);

      await tapAndSettle(tester, find.byKey(const Key('attachment-7')));
      expect(find.text('1 / 2'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Gambar berikutnya'));
      expect(find.text('2 / 2'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Tutup'));
      expect(title('#AAAAAAAA'), findsOneWidget);
    });

    testWidgets('sends a reply', (tester) async {
      await openTicket(tester);
      IconButton send() => tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.send_rounded),
      );
      expect(send().onPressed, isNull);

      await tester.enterText(field('reply-input'), 'Makasih ya');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Kirim balasan'));

      expect(find.text('Makasih ya'), findsOneWidget);
      expect(
        tester.widget<TextField>(field('reply-input')).controller!.text,
        isEmpty,
      );
    });

    testWidgets('quotes a message from its menu or by swiping', (tester) async {
      await openTicket(tester);
      final message = find.text('Halo, boleh kirim bukti transfernya?');

      await tester.longPress(message);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Balas'));
      expect(find.text('Balas Rani Admin'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Batal balas'));
      expect(find.text('Balas Rani Admin'), findsNothing);

      await tester.drag(message, const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(find.text('Balas Rani Admin'), findsOneWidget);

      await tester.enterText(field('reply-input'), 'Sudah ya');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Kirim balasan'));
      expect(desk.tickets.first.messages.last['reply_to']['id'], 1);
    });

    testWidgets('keeps an unsent reply when I leave', (tester) async {
      await openTicket(tester);
      await tester.enterText(field('reply-input'), 'Nanti aku lanjutin');
      await back(tester);

      await tapAndSettle(tester, find.text('Donasi belum masuk'));

      expect(
        tester.widget<TextField>(field('reply-input')).controller!.text,
        'Nanti aku lanjutin',
      );
    });

    testWidgets('a closed ticket takes no replies', (tester) async {
      await openTicket(tester, 'Challenge nggak kehitung');

      expect(find.text('Tiket ini udah ditutup'), findsOneWidget);
      expect(find.byKey(const Key('reply-input')), findsNothing);
    });

    testWidgets('keeps the text when sending fails', (tester) async {
      await openTicket(tester);
      await tester.enterText(field('reply-input'), 'Halo?');
      await tester.pumpAndSettle();
      backend.offline = true;

      await tapAndSettle(tester, find.byTooltip('Kirim balasan'));

      expect(find.textContaining('Nggak bisa nyambung'), findsOneWidget);
      expect(
        tester.widget<TextField>(field('reply-input')).controller!.text,
        'Halo?',
      );
    });

    testWidgets('copies the id and deletes only after confirming', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await openTicket(tester);

      await tapAndSettle(tester, find.byTooltip('Menu tiket'));
      await tapAndSettle(tester, find.text('Salin ID tiket'));
      expect(copied, 'aaaaaaaa-0000-0000-0000-000000000001');

      await tapAndSettle(tester, find.byTooltip('Menu tiket'));
      await tapAndSettle(tester, find.text('Hapus tiket'));
      await tapAndSettle(tester, button('Nggak jadi'));
      expect(desk.tickets, hasLength(3));

      await tapAndSettle(tester, find.byTooltip('Menu tiket'));
      await tapAndSettle(tester, find.text('Hapus tiket'));
      await tapAndSettle(tester, button('Ya, hapus'));

      expect(desk.tickets, hasLength(2));
      expect(title('Bantuan'), findsOneWidget);
      expect(find.text('Donasi belum masuk'), findsNothing);
      expect(find.text('Tiket dihapus'), findsOneWidget);
    });
  });

  group('new ticket', () {
    Future<void> openForm(WidgetTester tester) async {
      await openHelp(tester);
      await tapAndSettle(tester, find.text('Buat tiket'));
    }

    testWidgets('checks the form before sending', (tester) async {
      await openForm(tester);
      backend.requests.clear();

      await tapAndSettle(tester, button('Kirim tiket'));

      expect(find.text('Kasih judul singkat dulu, ya.'), findsOneWidget);
      expect(
        find.text('Ceritain masalahnya biar bisa kami bantu.'),
        findsOneWidget,
      );
      expect(backend.requests, isEmpty);
    });

    testWidgets('a topic fills in the title', (tester) async {
      await openForm(tester);
      String subject() =>
          tester.widget<TextField>(field('ticket-subject')).controller!.text;

      await tapAndSettle(tester, find.text('Donasi'));
      expect(subject(), 'Masalah donasi');
      await tapAndSettle(tester, find.text('Akun'));
      expect(subject(), 'Masalah akun');

      // Never over something typed
      await tester.enterText(field('ticket-subject'), 'Judulku sendiri');
      await tapAndSettle(tester, find.text('Donasi'));
      expect(subject(), 'Judulku sendiri');
    });

    testWidgets('sends the ticket with a photo and a link, then opens it', (
      tester,
    ) async {
      picker.result = [PickedImage('layar.png', png)];
      await openForm(tester);

      await tester.enterText(field('ticket-subject'), 'Peta kosong');
      await tester.enterText(field('ticket-description'), 'Putih semua.');
      await tapAndSettle(tester, find.text('Tinggi'));
      await tapAndSettle(tester, find.text('Tambah foto'));
      await tapAndSettle(tester, find.text('Pilih dari galeri'));
      await tester.enterText(field('ticket-link'), 'https://img.example/a.png');
      await tapAndSettle(tester, find.byTooltip('Tambah tautan'));
      expect(find.text('2 / 5'), findsOneWidget);

      await tapAndSettle(tester, button('Kirim tiket'));

      expect(desk.tickets.first.subject, 'Peta kosong');
      expect(desk.tickets.first.priority, 'high');
      expect(desk.lastUpload, contains('filename="layar.png"'));
      expect(desk.lastUpload, contains('https://img.example/a.png'));
      expect(find.text('Tiket terkirim'), findsOneWidget);
      expect(find.text('Peta kosong'), findsOneWidget);
      await back(tester);
      expect(title('Bantuan'), findsOneWidget);
      expect(find.text('4 tiket'), findsOneWidget);
    });

    testWidgets('does not lose a link that was typed but not added', (
      tester,
    ) async {
      await openForm(tester);
      await tester.enterText(field('ticket-subject'), 'Peta');
      await tester.enterText(field('ticket-description'), 'Kosong.');

      await tester.enterText(field('ticket-link'), 'salah');
      await tapAndSettle(tester, button('Kirim tiket'));
      expect(find.textContaining('Tempel tautan lengkap'), findsOneWidget);
      expect(desk.tickets, hasLength(3));

      await tester.enterText(field('ticket-link'), 'https://img.example/z.png');
      await tapAndSettle(tester, button('Kirim tiket'));
      expect(desk.lastUpload, contains('https://img.example/z.png'));
    });

    testWidgets('lets the back gesture through while the form is empty', (
      tester,
    ) async {
      await openForm(tester);
      bool canPop() => tester
          .widget<PopScope>(
            find.descendant(
              of: find.byType(CreateTicketScreen),
              matching: find.byWidgetPredicate((widget) => widget is PopScope),
            ),
          )
          .canPop;
      expect(canPop(), isTrue);

      await tester.enterText(field('ticket-subject'), 'Isi');
      await tester.pumpAndSettle();
      expect(canPop(), isFalse);

      await tester.enterText(field('ticket-subject'), '');
      await tester.pumpAndSettle();
      expect(canPop(), isTrue);
    });

    testWidgets('a session that ended while writing returns to sign in', (
      tester,
    ) async {
      await openForm(tester);
      await tester.enterText(field('ticket-subject'), 'Peta');
      await tester.enterText(field('ticket-description'), 'Kosong.');
      backend.token = 'dicabut';

      await tapAndSettle(tester, button('Kirim tiket'));

      expect(find.textContaining('Sesi kamu udah habis'), findsOneWidget);
    });

    testWidgets('rejects bad pictures and links, and removes one', (
      tester,
    ) async {
      picker.result = [
        PickedImage('catatan.txt', Uint8List.fromList([1, 2, 3])),
        PickedImage('layar.png', png),
      ];
      await openForm(tester);
      await tapAndSettle(tester, find.text('Tambah foto'));
      await tapAndSettle(tester, find.text('Pilih dari galeri'));

      expect(find.textContaining('catatan.txt bukan gambar'), findsOneWidget);
      expect(find.text('1 / 5'), findsOneWidget);

      await tester.enterText(field('ticket-link'), 'bukan tautan');
      await tapAndSettle(tester, find.byTooltip('Tambah tautan'));
      expect(find.textContaining('Tempel tautan lengkap'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Hapus layar.png'));
      expect(find.text('0 / 5'), findsOneWidget);
    });

    testWidgets('shows what the server refused under its field', (
      tester,
    ) async {
      desk.rejectCreate = {
        'subject': ['Judul ini kepanjangan.'],
      };
      await openForm(tester);
      await tester.enterText(field('ticket-subject'), 'x');
      await tester.enterText(field('ticket-description'), 'y');

      await tapAndSettle(tester, button('Kirim tiket'));

      expect(find.text('Judul ini kepanjangan.'), findsOneWidget);
      expect(title('Tiket baru'), findsOneWidget);
    });

    testWidgets('asks before throwing away what was typed', (tester) async {
      await openForm(tester);
      await tester.enterText(field('ticket-subject'), 'Setengah jadi');
      await tester.pumpAndSettle();

      await back(tester);
      expect(find.text('Buang tiket ini?'), findsOneWidget);
      await tapAndSettle(tester, button('Nggak jadi'));
      expect(title('Tiket baru'), findsOneWidget);

      await back(tester);
      await tapAndSettle(tester, button('Ya, buang'));
      expect(title('Bantuan'), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('shows list and ticket side by side when wide', (tester) async {
      await openHelp(tester, size: const Size(1100, 1600));
      expect(find.text('Pilih tiket di sebelah kiri'), findsOneWidget);

      await tapAndSettle(tester, find.text('Donasi belum masuk'));

      final list = tester.getRect(find.byKey(const Key('ticket-list-pane')));
      final detail = tester.getRect(
        find.byKey(const Key('ticket-detail-pane')),
      );
      expect(list.right, lessThanOrEqualTo(detail.left));
      expect(find.text('Udah aku lampirin ya.'), findsOneWidget);
    });

    testWidgets('keeps the pane header slim on a sideways phone', (
      tester,
    ) async {
      await openHelp(tester, size: const Size(844, 1200));
      await tapAndSettle(tester, find.text('Donasi belum masuk'));
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();

      final header = tester.getSize(
        find.descendant(
          of: find.byKey(const Key('ticket-detail-pane')),
          matching: find.byType(AppBar),
        ),
      );
      expect(header.height, lessThanOrEqualTo(48));
      expect(find.byKey(const Key('reply-input')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps the open ticket when the screen turns narrow', (
      tester,
    ) async {
      await openHelp(tester, size: const Size(1100, 1600));
      await tapAndSettle(tester, find.text('Donasi belum masuk'));

      tester.view.physicalSize = const Size(420, 1600);
      await tester.pumpAndSettle();

      expect(title('#AAAAAAAA'), findsOneWidget);
      await back(tester);
      expect(title('Bantuan'), findsOneWidget);
    });

    testWidgets('survives a small phone with large text', (tester) async {
      await pumpApp(tester, backend: backend, session: savedSession());
      await tapAndSettle(tester, find.text('Bantuan').last);
      // Changed after Home has left: its own grid overflows when this tight
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Buat tiket'));
      await back(tester);
      await tapAndSettle(tester, find.text('Donasi belum masuk'));

      expect(tester.takeException(), isNull);
    });
  });
}
