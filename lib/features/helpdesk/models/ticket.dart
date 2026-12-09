/// The help desk's data, as the DRF API sends it. Readers throw a [TypeError]
/// for payloads of the wrong shape.
library;

import 'dart:typed_data';

enum TicketStatus {
  open('open', 'Terbuka'),
  inProgress('in_progress', 'Diproses'),
  resolved('resolved', 'Selesai'),
  closed('closed', 'Ditutup');

  final String api;
  final String label;
  const TicketStatus(this.api, this.label);

  static TicketStatus parse(Object? value) =>
      values.firstWhere((s) => s.api == value, orElse: () => open);
}

enum TicketPriority {
  low('low', 'Rendah', 'Masalah kecil, nggak buru-buru'),
  normal('normal', 'Sedang', 'Ada yang nggak berfungsi'),
  high('high', 'Tinggi', 'Menghambat atau mendesak');

  final String api;
  final String label;
  final String hint;
  const TicketPriority(this.api, this.label, this.hint);

  static TicketPriority parse(Object? value) =>
      values.firstWhere((p) => p.api == value, orElse: () => normal);
}

enum TicketSort {
  newest('-created_at', 'Terbaru'),
  oldest('created_at', 'Terlama'),
  highest('-priority', 'Prioritas tertinggi'),
  lowest('priority', 'Prioritas terendah');

  final String api;
  final String label;
  const TicketSort(this.api, this.label);
}

/// Which tickets to list. Filters combine.
class TicketQuery {
  final TicketStatus? status;
  final TicketPriority? priority;
  final String search;
  final TicketSort sort;

  const TicketQuery({
    this.status,
    this.priority,
    this.search = '',
    this.sort = TicketSort.newest,
  });

  bool get isFiltered => status != null || priority != null || search != '';

  /// [status] and [priority] are functions so they can be set back to `null`.
  TicketQuery copyWith({
    TicketStatus? Function()? status,
    TicketPriority? Function()? priority,
    String? search,
    TicketSort? sort,
  }) => TicketQuery(
    status: status == null ? this.status : status(),
    priority: priority == null ? this.priority : priority(),
    search: search ?? this.search,
    sort: sort ?? this.sort,
  );

  Map<String, String> toParameters(int page) => {
    'status': ?status?.api,
    'priority': ?priority?.api,
    if (search.isNotEmpty) 'search': search,
    'sort': sort.api,
    'page': '$page',
  };
}

DateTime _time(Object? value) =>
    DateTime.tryParse(value as String? ?? '')?.toLocal() ?? DateTime(1970);

String _personText(Object? person, String key) =>
    person is Map<String, dynamic> ? person[key] as String? ?? '' : '';

String? _name(Object? person) =>
    person == null ? null : (person as Map<String, dynamic>)['name'] as String;

/// A ticket as listed.
class Ticket {
  final String id;
  final String subject;
  final String description;
  final TicketStatus status;
  final TicketPriority priority;
  final String requester;

  /// The admin looking after it, if any.
  final String? assignee;
  final int messagesCount;
  final DateTime createdAt;

  const Ticket({
    required this.id,
    required this.subject,
    required this.description,
    required this.status,
    required this.priority,
    required this.requester,
    required this.assignee,
    required this.messagesCount,
    required this.createdAt,
  });

  /// The same short reference the website shows.
  String get shortId => (id.length > 8 ? id.substring(0, 8) : id).toUpperCase();

  factory Ticket.fromJson(Map<String, dynamic> json) => Ticket(
    id: json['id'] as String,
    subject: json['subject'] as String,
    description: json['description'] as String,
    status: TicketStatus.parse(json['status']),
    priority: TicketPriority.parse(json['priority']),
    requester: json['requester_name'] as String? ?? '',
    assignee: _name(json['assignee']),
    messagesCount: json['messages_count'] as int,
    createdAt: _time(json['created_at']),
  );
}

class Attachment {
  final int id;

  /// A link someone pasted, as opposed to an upload only the server can hand out.
  final bool isLink;
  final String url;

  const Attachment({required this.id, required this.isLink, required this.url});

  factory Attachment.fromJson(Map<String, dynamic> json) => Attachment(
    id: json['id'] as int,
    isLink: json['kind'] == 'link',
    url: json['url'] as String,
  );
}

/// One ticket with everything its page needs.
class TicketDetail extends Ticket {
  final List<Attachment> attachments;

  /// Whether the signed-in user may post a reply now.
  final bool canReply;

  const TicketDetail({
    required super.id,
    required super.subject,
    required super.description,
    required super.status,
    required super.priority,
    required super.requester,
    required super.assignee,
    required super.messagesCount,
    required super.createdAt,
    required this.attachments,
    required this.canReply,
  });

  factory TicketDetail.fromJson(Map<String, dynamic> json) {
    final base = Ticket.fromJson(json);
    return TicketDetail(
      id: base.id,
      subject: base.subject,
      description: base.description,
      status: base.status,
      priority: base.priority,
      requester: _name(json['requester']) ?? base.requester,
      assignee: base.assignee,
      messagesCount: base.messagesCount,
      createdAt: base.createdAt,
      attachments: [
        for (final item in json['attachments'] as List<dynamic>)
          Attachment.fromJson(item as Map<String, dynamic>),
      ],
      canReply: json['can_reply'] as bool,
    );
  }
}

/// The message a reply quotes.
class QuotedMessage {
  final int id;
  final String authorName;
  final String excerpt;

  const QuotedMessage({
    required this.id,
    required this.authorName,
    required this.excerpt,
  });

  factory QuotedMessage.fromJson(Map<String, dynamic> json) => QuotedMessage(
    id: json['id'] as int,
    authorName: json['author_name'] as String,
    excerpt: json['excerpt'] as String,
  );
}

class TicketMessage {
  final int id;
  final String authorName;

  /// Empty when the server does not send them.
  final String authorUsername;
  final String authorAvatarUrl;
  final bool isAdmin;
  final bool isOwn;
  final String text;
  final QuotedMessage? replyTo;
  final DateTime createdAt;

  const TicketMessage({
    required this.id,
    required this.authorName,
    this.authorUsername = '',
    this.authorAvatarUrl = '',
    required this.isAdmin,
    required this.isOwn,
    required this.text,
    required this.replyTo,
    required this.createdAt,
  });

  factory TicketMessage.fromJson(Map<String, dynamic> json) => TicketMessage(
    id: json['id'] as int,
    authorName: _name(json['author']) ?? 'Pengguna terhapus',
    authorUsername: _personText(json['author'], 'username'),
    authorAvatarUrl: _personText(json['author'], 'avatar_url'),
    isAdmin: json['is_admin_response'] as bool,
    isOwn: json['is_own'] as bool,
    text: json['message'] as String,
    replyTo: json['reply_to'] == null
        ? null
        : QuotedMessage.fromJson(json['reply_to'] as Map<String, dynamic>),
    createdAt: _time(json['created_at']),
  );
}

class TicketPage {
  final List<Ticket> tickets;

  /// How many tickets match, across all pages.
  final int total;
  final bool hasMore;

  const TicketPage({
    required this.tickets,
    required this.total,
    required this.hasMore,
  });

  factory TicketPage.fromJson(Map<String, dynamic> json) => TicketPage(
    tickets: [
      for (final item in json['results'] as List<dynamic>)
        Ticket.fromJson(item as Map<String, dynamic>),
    ],
    total: json['count'] as int,
    hasMore: json['next'] != null,
  );
}

/// Ticket counts by status and priority.
class TicketStats {
  final Map<String, int> _counts;

  const TicketStats(this._counts);

  int status(TicketStatus status) => _counts[status.api] ?? 0;
  int priority(TicketPriority priority) => _counts[priority.api] ?? 0;

  int get total =>
      TicketStatus.values.fold(0, (sum, value) => sum + status(value));

  factory TicketStats.fromJson(Map<String, dynamic> json) => TicketStats({
    for (final item in json['stats'] as List<dynamic>)
      (item as Map<String, dynamic>)['key'] as String: item['value'] as int,
  });
}

/// A picture chosen on this device, ready to upload.
class PickedImage {
  final String name;
  final Uint8List bytes;

  const PickedImage(this.name, this.bytes);
}
