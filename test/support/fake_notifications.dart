import 'package:http/http.dart' as http;

import 'fake_backend.dart';

/// One notification held by [FakeNotifications].
class FakeNote {
  final String id;
  final String kind;
  final String kindDisplay;
  final String icon;
  final String tone;
  final String title;
  final String message;
  final String url;
  final String? actorName;
  final DateTime createdAt;
  bool read;

  FakeNote({
    required this.id,
    required this.title,
    this.kind = 'post_liked',
    this.kindDisplay = 'Postingan disukai',
    this.icon = 'heart',
    this.tone = 'tertiary',
    this.message = '',
    this.url = '',
    this.actorName,
    this.read = false,
    Duration age = const Duration(minutes: 5),
  }) : createdAt = DateTime.now().subtract(age);

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'kind_display': kindDisplay,
    'title': title,
    'message': message,
    'url': url,
    'icon': icon,
    'tone': tone,
    'actor_name': actorName,
    'is_read': read,
    'read_at': read ? createdAt.toIso8601String() : null,
    'created_at': createdAt.toIso8601String(),
  };
}

List<FakeNote> sampleNotes() => [
  FakeNote(
    id: 'n-like',
    title: 'Budi menyukai postinganmu',
    message: 'Panen pertama dari kebun kecilku!',
    url: '/feed/abc/',
    actorName: 'Budi Santoso',
  ),
  FakeNote(
    id: 'n-badge',
    kind: 'badge_earned',
    kindDisplay: 'Lencana baru',
    icon: 'award',
    tone: 'gold',
    title: 'Lencana baru: Pejuang Sepeda',
    message: 'Pasang lencananya di profil!',
    url: '/accounts/profile/#badges',
    age: const Duration(hours: 1),
  ),
  FakeNote(
    id: 'n-removed',
    kind: 'content_removed',
    kindDisplay: 'Konten dihapus admin',
    icon: 'shield-alert',
    tone: 'danger',
    title: 'Postingan kamu dihapus admin',
    message: 'Alasan: spam',
    read: true,
    age: const Duration(days: 12),
  ),
];

/// A stand-in for the notifications API, plugged into [FakeBackend].
class FakeNotifications {
  final FakeBackend backend;
  final List<FakeNote> notes;
  int pageSize = 20;

  /// Every notification route fails.
  bool broken = false;

  /// Only marking as read fails.
  bool rejectMark = false;

  FakeNotifications(this.backend, {List<FakeNote>? notes})
    : notes = notes ?? sampleNotes() {
    backend.override = _handle;
  }

  int get unread => notes.where((note) => !note.read).length;

  /// The notification requests so far, without the host.
  List<String> get calls => [
    for (final request in backend.requests)
      if (request.url.path.contains('/notifications/'))
        '${request.method} '
            '${request.url.path.replaceFirst('/api/v1/notifications/', '')}'
            '${request.url.query.isEmpty ? '' : '?${request.url.query}'}',
  ];

  http.Response? _handle(http.Request request) {
    const root = '/api/v1/notifications/';
    if (!request.url.path.startsWith(root)) return null;
    if (broken) return jsonResponse({'detail': 'Server lagi sibuk.'}, 500);
    if (request.headers['Authorization'] != 'Token ${backend.token}') {
      return jsonResponse({'detail': 'Token tidak valid.'}, 401);
    }

    final path = request.url.path.substring(root.length);
    if (request.method == 'GET' && path.isEmpty) return _list(request.url);
    if (request.method == 'GET' && path == 'unread-count/') {
      return jsonResponse({'unread': unread});
    }
    if (request.method == 'POST') {
      if (rejectMark) {
        return jsonResponse({'detail': 'Lagi nggak bisa disimpan.'}, 500);
      }
      if (path == 'read-all/') {
        final marked = unread;
        for (final note in notes) {
          note.read = true;
        }
        return jsonResponse({'marked': marked, 'unread': 0});
      }
      final id = path.replaceFirst('/read/', '');
      for (final note in notes.where((note) => note.id == id)) {
        note.read = true;
        return jsonResponse({...note.toJson(), 'unread': unread});
      }
    }
    return jsonResponse({'detail': 'Tidak ditemukan.'}, 404);
  }

  http.Response _list(Uri url) {
    final onlyUnread = url.queryParameters['show'] == 'unread';
    final page = int.parse(url.queryParameters['page'] ?? '1');
    final matching = [
      for (final note in notes)
        if (!onlyUnread || !note.read) note,
    ];
    final start = (page - 1) * pageSize;
    if (start > 0 && start >= matching.length) {
      return jsonResponse({'detail': 'Halaman tidak valid.'}, 404);
    }
    return jsonResponse({
      'count': matching.length,
      'next': start + pageSize < matching.length ? 'more' : null,
      'previous': null,
      'results': [
        for (final note in matching.skip(start).take(pageSize)) note.toJson(),
      ],
      'unread': unread,
    });
  }
}
