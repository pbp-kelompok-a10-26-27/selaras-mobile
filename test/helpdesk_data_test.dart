import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/constants/api_endpoints.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/helpdesk/data/helpdesk_api.dart';
import 'package:selaras_mobile/features/helpdesk/models/ticket.dart';
import 'package:selaras_mobile/features/helpdesk/state/ticket_detail_controller.dart';
import 'package:selaras_mobile/features/helpdesk/state/ticket_list_controller.dart';
import 'package:selaras_mobile/features/helpdesk/utils/attachment_rules.dart';
import 'package:selaras_mobile/features/helpdesk/utils/relative_time.dart';

import 'support/fake_backend.dart';
import 'support/fake_helpdesk.dart';

const String first = 'aaaaaaaa-0000-0000-0000-000000000001';

void main() {
  late FakeBackend backend;
  late FakeHelpdesk desk;
  late AuthController auth;
  late HelpdeskApi api;

  setUp(() async {
    backend = FakeBackend();
    desk = FakeHelpdesk(backend);
    auth = AuthController(
      api: backend.api,
      store: MemorySessionStore(savedSession()),
    );
    await auth.restore();
    api = HelpdeskApi(auth.api);
    backend.requests.clear();
  });

  group('api', () {
    test('lists tickets with only the filters that are set', () async {
      final page = await api.tickets(
        'token-1',
        const TicketQuery(status: TicketStatus.inProgress, search: 'dona'),
      );

      final query = backend.requests.last.url.queryParameters;
      expect(query, {
        'status': 'in_progress',
        'search': 'dona',
        'sort': '-created_at',
        'page': '1',
      });
      expect(page.total, 1);
      expect(page.hasMore, isFalse);
      final ticket = page.tickets.single;
      expect(ticket.subject, 'Donasi belum masuk');
      expect(ticket.status, TicketStatus.inProgress);
      expect(ticket.priority, TicketPriority.high);
      expect(ticket.assignee, 'Rani Admin');
      expect(ticket.messagesCount, 2);
      expect(ticket.shortId, 'AAAAAAAA');
    });

    test('reads the counts, the detail and the conversation', () async {
      final stats = await api.stats('token-1');
      expect(stats.status(TicketStatus.open), 1);
      expect(stats.priority(TicketPriority.high), 1);
      expect(stats.total, 3);

      final detail = await api.ticket('token-1', first);
      expect(detail.canReply, isTrue);
      expect(detail.requester, 'steven');
      expect(detail.attachments.map((a) => a.isLink), [false, true]);

      final messages = await api.messages('token-1', first);
      expect(messages.map((m) => m.isOwn), [false, true]);
      expect(messages.first.isAdmin, isTrue);
    });

    test('sends a reply with the message it answers', () async {
      final message = await api.reply('token-1', first, 'Siap', replyTo: 1);

      expect(backend.bodyOf(backend.requests.length - 1), {
        'message': 'Siap',
        'reply_to': 1,
      });
      expect(message.replyTo!.id, 1);
      expect(message.replyTo!.authorName, 'Rani Admin');
    });

    test('creates a ticket as multipart with images and links', () async {
      final ticket = await api.create(
        'token-1',
        subject: 'Peta kosong',
        description: 'Petanya putih semua.',
        priority: TicketPriority.high,
        images: [PickedImage('layar.png', Uint8List.fromList(tinyPng))],
        links: ['https://img.example/a.png'],
      );

      expect(ticket.subject, 'Peta kosong');
      expect(ticket.priority, TicketPriority.high);
      expect(desk.lastUpload, contains('name="attachments"'));
      expect(desk.lastUpload, contains('filename="layar.png"'));
      expect(desk.lastUpload, contains('name="image_links"'));
      expect(desk.lastUpload, contains('https://img.example/a.png'));
    });

    test('never sends the token to another host', () async {
      final detail = await api.ticket('token-1', first);
      backend.requests.clear();

      // The server address came from the response and points elsewhere
      final bytes = await api.image('token-1', detail.attachments.first.url);

      expect(bytes, tinyPng);
      final sent = backend.requests.last;
      expect(sent.url.host, Uri.parse(ApiEndpoints.baseUrl).host);
      expect(sent.url.path, '/api/v1/helpdesk/attachments/7/');
      expect(sent.headers['Authorization'], 'Token token-1');
    });

    test('reports a missing image and a closed ticket', () async {
      desk.broken = true;
      await expectLater(
        api.image('token-1', '/api/v1/helpdesk/attachments/7/'),
        throwsA(isA<AuthException>()),
      );

      desk.broken = false;
      await expectLater(
        api.reply('token-1', 'cccccccc-0000-0000-0000-000000000003', 'Halo'),
        throwsA(
          isA<AuthException>().having((e) => e.statusCode, 'status', 409),
        ),
      );
    });
  });

  testWidgets('gives an upload longer than an ordinary request', (
    tester,
  ) async {
    final slow = HelpdeskApi(
      AuthApi(
        clientFactory: () => MockClient((_) async {
          await Future<void>.delayed(const Duration(seconds: 40));
          return jsonResponse({
            'id': 'x',
            'subject': 's',
            'description': 'd',
            'status': 'open',
            'priority': 'low',
            'messages_count': 0,
          }, 201);
        }),
      ),
    );

    final upload = slow.create(
      'token-1',
      subject: 's',
      description: 'd',
      priority: TicketPriority.low,
    );
    await tester.pump(const Duration(seconds: 41));

    expect((await upload).subject, 's');
  });

  group('ticket list', () {
    test('loads tickets and counts, then more pages', () async {
      desk.pageSize = 2;
      final list = TicketListController(auth);

      await list.load();
      expect(list.tickets, hasLength(2));
      expect(list.total, 3);
      expect(list.hasMore, isTrue);
      expect(list.stats!.total, 3);

      await list.loadMore();
      expect(list.tickets, hasLength(3));
      expect(list.hasMore, isFalse);
    });

    test('a filter starts again from the first page', () async {
      desk.pageSize = 2;
      final list = TicketListController(auth);
      await list.load();
      await list.loadMore();

      await list.apply(list.query.copyWith(status: () => TicketStatus.closed));

      expect(list.tickets.single.subject, 'Challenge nggak kehitung');
      expect(list.query.isFiltered, isTrue);
    });

    test('a slow answer cannot overwrite a newer one', () async {
      final list = TicketListController(auth);

      final older = list.apply(list.query.copyWith(search: 'donasi'));
      final newer = list.apply(list.query.copyWith(search: 'foto'));
      await Future.wait([older, newer]);

      expect(list.tickets.single.subject, 'Lupa cara ganti foto');
    });

    test('keeps what it has when a refresh fails', () async {
      final list = TicketListController(auth);
      await list.load();

      desk.broken = true;
      await list.load();

      expect(list.tickets, hasLength(3));
      expect(list.error, 'Server lagi error.');
    });
  });

  group('ticket detail', () {
    test('loads, replies and deletes', () async {
      final detail = TicketDetailController(auth, first);
      await detail.load();
      expect(detail.ticket!.subject, 'Donasi belum masuk');
      expect(detail.messages, hasLength(2));

      await detail.send('Makasih');
      expect(detail.messages.last.text, 'Makasih');

      await detail.delete();
      expect(desk.tickets, hasLength(2));
    });

    test('a ticket that was closed meanwhile stops taking replies', () async {
      final detail = TicketDetailController(auth, first);
      await detail.load();
      desk.tickets.first
        ..status = 'closed'
        ..canReply = false;

      await expectLater(detail.send('Halo'), throwsA(isA<AuthException>()));

      expect(detail.ticket!.canReply, isFalse);
    });
  });

  group('attachment rules', () {
    final png = Uint8List.fromList(tinyPng);

    test('accepts real images up to 5 MB', () {
      expect(imageProblem(PickedImage('a.png', png)), isNull);
      expect(
        imageProblem(PickedImage('a.png', Uint8List.fromList([1, 2, 3, 4]))),
        contains('bukan gambar'),
      );
      final huge = Uint8List(maxImageBytes + 1)..setAll(0, tinyPng);
      expect(
        imageProblem(PickedImage('big.png', huge)),
        contains('lebih dari 5 MB'),
      );
    });

    test('accepts only full http links, once', () {
      expect(linkProblem('https://img.example/a.png', const []), isNull);
      expect(linkProblem('img.example/a.png', const []), isNotNull);
      expect(linkProblem('javascript:alert(1)', const []), isNotNull);
      expect(linkProblem('https://a.example/b c', const []), isNotNull);
      expect(
        linkProblem('https://a.example', const ['https://a.example']),
        contains('udah'),
      );
      expect(
        linkProblem('https://a.example/${'x' * 500}', const []),
        isNotNull,
      );
    });
  });

  test('says how long ago in everyday Indonesian', () {
    final now = DateTime(2026, 12, 7, 12);
    String ago(Duration d) => relativeTime(now.subtract(d), now: now);

    expect(ago(const Duration(seconds: 20)), 'baru aja');
    expect(ago(const Duration(minutes: 5)), '5 menit lalu');
    expect(ago(const Duration(hours: 3)), '3 jam lalu');
    expect(ago(const Duration(days: 1)), 'kemarin');
    expect(ago(const Duration(days: 4)), '4 hari lalu');
    expect(ago(const Duration(days: 30)), '7 November 2026');
  });
}
