import 'dart:convert';

import 'package:http/http.dart' as http;

import 'fake_backend.dart';

/// A 1x1 PNG, enough for anything that checks or decodes an image.
final List<int> tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hWmMIQAAAABJRU5ErkJggg==',
);

/// One ticket as the fake remembers it.
class FakeTicket {
  final String id;
  String subject;
  String description;
  String status;
  String priority;
  String requester;
  String? assignee;
  bool canReply;
  DateTime createdAt;
  final List<Map<String, dynamic>> attachments;
  final List<Map<String, dynamic>> messages;

  FakeTicket({
    required this.id,
    required this.subject,
    this.description = 'Ada yang nggak jalan.',
    this.status = 'open',
    this.priority = 'normal',
    this.requester = 'steven',
    this.assignee,
    this.canReply = true,
    DateTime? createdAt,
    List<Map<String, dynamic>>? attachments,
    List<Map<String, dynamic>>? messages,
  }) : createdAt = createdAt ?? DateTime.utc(2026, 12, 1, 3),
       attachments = attachments ?? [],
       messages = messages ?? [];
}

Map<String, dynamic> fakeMessage(
  int id,
  String text, {
  bool own = false,
  bool admin = false,
  Map<String, dynamic>? replyTo,
}) => {
  'id': id,
  'author': {
    'name': own ? 'steven' : 'Rani Admin',
    'username': own ? 'steven' : 'rani',
    'avatar_url': '',
    'role': admin ? 'Admin' : 'Pengguna',
  },
  'is_admin_response': admin,
  'is_own': own,
  'message': text,
  'reply_to': replyTo,
  'created_at': '2026-12-01T10:0$id:00+07:00',
};

const _statusLabels = {
  'open': 'Terbuka',
  'in_progress': 'Diproses',
  'resolved': 'Selesai',
  'closed': 'Ditutup',
};
const _priorityLabels = {'low': 'Rendah', 'normal': 'Sedang', 'high': 'Tinggi'};

/// The help desk half of the API, in the shapes DRF sends. It plugs into
/// [FakeBackend.override] and remembers what was changed.
class FakeHelpdesk {
  final FakeBackend backend;
  final List<FakeTicket> tickets;
  int pageSize = 10;

  /// Set to answer every help desk request with a server error.
  bool broken = false;

  /// Field errors for the next new ticket.
  Map<String, dynamic>? rejectCreate;

  /// The multipart body of the last new ticket.
  String lastUpload = '';
  int _nextMessage = 5;

  FakeHelpdesk(this.backend, {List<FakeTicket>? tickets})
    : tickets = tickets ?? sampleTickets() {
    backend.override = _handle;
  }

  static List<FakeTicket> sampleTickets() => [
    FakeTicket(
      id: 'aaaaaaaa-0000-0000-0000-000000000001',
      subject: 'Donasi belum masuk',
      description: 'Aku udah transfer tapi statusnya masih menunggu.',
      status: 'in_progress',
      priority: 'high',
      assignee: 'Rani Admin',
      createdAt: DateTime.utc(2026, 12, 3, 3),
      attachments: [
        {
          'id': 7,
          'kind': 'file',
          'url': 'http://evil.example/api/v1/helpdesk/attachments/7/',
        },
        {'id': 8, 'kind': 'link', 'url': 'https://img.example/bukti.png'},
      ],
      messages: [
        fakeMessage(1, 'Halo, boleh kirim bukti transfernya?', admin: true),
        fakeMessage(2, 'Udah aku lampirin ya.', own: true),
      ],
    ),
    FakeTicket(
      id: 'bbbbbbbb-0000-0000-0000-000000000002',
      subject: 'Lupa cara ganti foto',
      priority: 'low',
      createdAt: DateTime.utc(2026, 12, 2, 3),
    ),
    FakeTicket(
      id: 'cccccccc-0000-0000-0000-000000000003',
      subject: 'Challenge nggak kehitung',
      status: 'closed',
      canReply: false,
      createdAt: DateTime.utc(2026, 11, 20, 3),
    ),
  ];

  Map<String, dynamic> _summary(FakeTicket t) => {
    'id': t.id,
    'subject': t.subject,
    'description': t.description,
    'status': t.status,
    'status_display': _statusLabels[t.status],
    'priority': t.priority,
    'priority_display': _priorityLabels[t.priority],
    'requester_name': t.requester,
    'assignee': t.assignee == null
        ? null
        : {'name': t.assignee, 'role': 'Admin'},
    'messages_count': t.messages.length,
    'created_at': t.createdAt.toIso8601String(),
    'updated_at': t.createdAt.toIso8601String(),
  };

  Map<String, dynamic> _detail(FakeTicket t) => {
    ..._summary(t),
    'requester': {'name': t.requester, 'role': 'Pengguna'},
    'attachments': t.attachments,
    'can_reply': t.canReply,
    'closed_at': null,
  };

  http.Response? _handle(http.Request request) {
    const root = '/api/v1/helpdesk/';
    if (!request.url.path.startsWith(root)) return null;
    if (broken) return jsonResponse({'detail': 'Server lagi error.'}, 500);
    if (request.headers['Authorization'] != 'Token ${backend.token}') {
      return jsonResponse({'detail': 'Token tidak valid.'}, 401);
    }
    final path = request.url.path.substring(root.length);

    if (path.startsWith('attachments/')) {
      return http.Response.bytes(
        tinyPng,
        200,
        headers: {'content-type': 'image/png'},
      );
    }
    if (path == 'tickets/stats/') {
      int count(bool Function(FakeTicket) test) => tickets.where(test).length;
      return jsonResponse({
        'stats': [
          for (final e in _statusLabels.entries)
            {
              'key': e.key,
              'label': e.value,
              'value': count((t) => t.status == e.key),
              'icon': 'x',
            },
          for (final e in _priorityLabels.entries)
            {
              'key': e.key,
              'label': e.value,
              'value': count((t) => t.priority == e.key),
              'icon': 'x',
            },
        ],
      });
    }
    if (path == 'tickets/') {
      return request.method == 'POST' ? _create(request) : _list(request);
    }

    final parts = path.split('/');
    final ticket = tickets.where((t) => t.id == parts[1]).firstOrNull;
    if (ticket == null) {
      return jsonResponse({'detail': 'Tidak ditemukan.'}, 404);
    }
    if (parts[2] == 'messages') {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode(ticket.messages),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (ticket.status == 'closed') {
        return jsonResponse({
          'detail': 'Tiket ini sudah ditutup dan tidak menerima balasan.',
        }, 409);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final quoted = ticket.messages
          .where((m) => m['id'] == body['reply_to'])
          .firstOrNull;
      final message = fakeMessage(
        _nextMessage++,
        body['message'] as String,
        own: true,
        replyTo: quoted == null
            ? null
            : {
                'id': quoted['id'],
                'author_name': (quoted['author'] as Map)['name'],
                'is_admin_response': quoted['is_admin_response'],
                'excerpt': quoted['message'],
              },
      );
      ticket.messages.add(message);
      return jsonResponse(message, 201);
    }
    if (request.method == 'DELETE') {
      tickets.remove(ticket);
      return http.Response('', 204);
    }
    return jsonResponse(_detail(ticket));
  }

  http.Response _list(http.Request request) {
    final q = request.url.queryParameters;
    final search = (q['search'] ?? '').toLowerCase();
    const rank = {'low': 1, 'normal': 2, 'high': 3};
    final found = tickets
        .where(
          (t) =>
              (q['status'] == null || t.status == q['status']) &&
              (q['priority'] == null || t.priority == q['priority']) &&
              t.subject.toLowerCase().contains(search),
        )
        .toList();
    found.sort(
      (a, b) => switch (q['sort']) {
        'created_at' => a.createdAt.compareTo(b.createdAt),
        '-priority' => rank[b.priority]!.compareTo(rank[a.priority]!),
        'priority' => rank[a.priority]!.compareTo(rank[b.priority]!),
        _ => b.createdAt.compareTo(a.createdAt),
      },
    );
    final page = int.parse(q['page'] ?? '1');
    final start = (page - 1) * pageSize;
    final end = (start + pageSize).clamp(0, found.length);
    return jsonResponse({
      'count': found.length,
      'next': end < found.length ? 'next' : null,
      'previous': null,
      'results': [
        for (final t in found.sublist(start.clamp(0, end), end)) _summary(t),
      ],
    });
  }

  http.Response _create(http.Request request) {
    final rejected = rejectCreate;
    if (rejected != null) {
      rejectCreate = null;
      return jsonResponse(rejected, 400);
    }
    lastUpload = latin1.decode(request.bodyBytes);
    String field(String name) {
      final match = RegExp(
        'name="$name"\r\n(?:[^\r\n]+\r\n)*\r\n(.*?)\r\n--',
        dotAll: true,
      ).firstMatch(lastUpload);
      return match == null ? '' : utf8.decode(latin1.encode(match[1]!));
    }

    final ticket = FakeTicket(
      id: 'dddddddd-0000-0000-0000-00000000000${tickets.length}',
      subject: field('subject'),
      description: field('description'),
      priority: field('priority'),
      createdAt: DateTime.utc(2026, 12, 7),
    );
    tickets.insert(0, ticket);
    return jsonResponse(_summary(ticket), 201);
  }
}
