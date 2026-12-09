/// The admin API's data. Readers throw a [TypeError] for payloads of the wrong
/// shape.
library;

import '../../helpdesk/models/ticket.dart';
import '../data/admin_api.dart';

DateTime? _time(Object? value) =>
    DateTime.tryParse(value as String? ?? '')?.toLocal();

String _name(Object? person) =>
    (person as Json?)?['name'] as String? ?? 'Pengguna terhapus';

num _number(Object? value) => num.parse('${value ?? 0}');

class TodoItem {
  final String key;
  final String label;
  final int value;

  /// Money still waiting, for donations.
  final String? hint;
  final String icon;
  final String tone;

  TodoItem.fromJson(Json json)
    : key = json['key'] as String,
      label = json['label'] as String,
      value = json['value'] as int,
      hint = json['hint']?.toString(),
      icon = json['icon'] as String,
      tone = json['tone'] as String;
}

class WeekStat {
  final String label;
  final num value;
  final String icon;
  final bool isMoney;

  WeekStat.fromJson(Json json)
    : label = json['label'] as String,
      value = _number(json['value']),
      icon = json['icon'] as String,
      isMoney = json['is_money'] as bool? ?? false;
}

class Overview {
  final int mine;
  final int unassigned;
  final int active;
  final List<TodoItem> todo;
  final List<WeekStat> week;

  Overview.fromJson(Json json)
    : mine = (json['helpdesk'] as Json)['assigned_to_me'] as int,
      unassigned = (json['helpdesk'] as Json)['unassigned'] as int,
      active = (json['helpdesk'] as Json)['active_total'] as int,
      todo = [
        for (final item in json['todo'] as List<dynamic>)
          TodoItem.fromJson(item as Json),
      ],
      week = [
        for (final item in json['week'] as List<dynamic>)
          WeekStat.fromJson(item as Json),
      ];

  int count(String key) =>
      todo.where((item) => item.key == key).firstOrNull?.value ?? 0;
}

/// A ticket as an admin sees it. It is also a help desk [Ticket], so the help
/// desk's cards and pills work with it.
class AdminTicket extends Ticket {
  final String requesterEmail;
  final bool canAssign;
  final bool canReply;
  final bool canUpdateStatus;
  final List<Attachment> attachments;

  AdminTicket.fromJson(Json json)
    : requesterEmail = (json['requester'] as Json?)?['email'] as String? ?? '',
      canAssign = json['can_assign_to_me'] as bool,
      canReply = json['can_reply'] as bool,
      canUpdateStatus = json['can_update_status'] as bool? ?? false,
      attachments = [
        for (final item in json['attachments'] as List<dynamic>? ?? const [])
          Attachment.fromJson(item as Json),
      ],
      super(
        id: json['id'] as String,
        subject: json['subject'] as String,
        description: json['description'] as String,
        status: TicketStatus.parse(json['status']),
        priority: TicketPriority.parse(json['priority']),
        requester: _name(json['requester']),
        assignee: (json['assignee'] as Json?)?['name'] as String?,
        messagesCount: json['messages_count'] as int,
        createdAt: _time(json['created_at']) ?? DateTime(1970),
      );
}

/// How a challenge or community goal is counted.
const Map<String, String> goalTypes = {
  'check_in': 'Check-in harian',
  'articles_read': 'Artikel dibaca',
  'donation_amount': 'Jumlah donasi (Rp)',
  'posts_created': 'Cerita dibagikan',
  'likes_received': 'Suka diterima',
  'comments_written': 'Komentar ditulis',
};

const Map<String, String> programStatuses = {
  'active': 'Berjalan',
  'upcoming': 'Akan datang',
  'ended': 'Selesai',
  'draft': 'Draf',
};

class AdminChallenge {
  final int id;
  final String slug;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final String goalType;
  final int? goalTarget;
  final int? badge;
  final bool isPublished;
  final String status;
  final int participants;

  AdminChallenge.fromJson(Json json)
    : id = json['id'] as int,
      slug = json['slug'] as String,
      title = json['title'] as String,
      description = json['description'] as String,
      startDate = DateTime.parse(json['start_date'] as String),
      endDate = DateTime.parse(json['end_date'] as String),
      goalType = json['goal_type'] as String,
      goalTarget = json['goal_target'] as int?,
      badge = json['badge'] as int?,
      isPublished = json['is_published'] as bool,
      status = json['status'] as String,
      participants = json['participants_count'] as int;
}

class AdminBadge {
  final int id;
  final String slug;
  final String name;
  final String description;
  final String icon;
  final String tone;
  final int holders;
  final int challenges;

  AdminBadge.fromJson(Json json)
    : id = json['id'] as int,
      slug = json['slug'] as String,
      name = json['name'] as String,
      description = json['description'] as String? ?? '',
      icon = json['icon'] as String,
      tone = json['tone'] as String,
      holders = json['holder_count'] as int,
      challenges = json['challenge_count'] as int;
}

class AdminGoal {
  final int id;
  final String title;
  final String description;
  final String goalType;
  final int target;
  final DateTime startDate;
  final DateTime endDate;
  final bool isPublished;
  final String status;
  final num current;
  final num percent;
  final bool isMoney;
  final String unit;

  AdminGoal.fromJson(Json json)
    : id = json['id'] as int,
      title = json['title'] as String,
      description = json['description'] as String? ?? '',
      goalType = json['goal_type'] as String,
      target = json['target'] as int,
      startDate = DateTime.parse(json['start_date'] as String),
      endDate = DateTime.parse(json['end_date'] as String),
      isPublished = json['is_published'] as bool,
      status = json['status'] as String,
      current = _number((json['progress'] as Json)['current']),
      percent = _number((json['progress'] as Json)['percent']),
      isMoney = (json['progress'] as Json)['is_money'] as bool,
      unit = (json['progress'] as Json)['unit'] as String;
}

class AdminUser {
  final String id;
  final String username;
  final String email;
  final String name;
  final bool isAdmin;
  final bool isActive;
  final DateTime? joined;
  final DateTime? lastLogin;

  /// Why the signed-in admin may not change this account.
  final String? guard;

  AdminUser.fromJson(Json json)
    : id = json['id'] as String,
      username = json['username'] as String,
      email = json['email'] as String,
      name = json['display_name'] as String,
      isAdmin = json['role'] == 'admin',
      isActive = json['is_active'] as bool,
      joined = _time(json['date_joined']),
      lastLogin = _time(json['last_login']),
      guard = json['guard'] as String?;
}

class UserDonation {
  final String campaign;
  final String amount;
  final String status;

  UserDonation.fromJson(Json json)
    : campaign = json['campaign'] as String,
      amount = '${json['amount']}',
      status = json['status'] as String;
}

class AdminUserDetail {
  final AdminUser user;
  final int articlesRead;
  final int challengesJoined;
  final int posts;
  final int tickets;
  final String donated;
  final int pendingDonations;
  final List<UserDonation> donations;

  AdminUserDetail.fromJson(Json json)
    : user = AdminUser.fromJson(json),
      articlesRead = _impact(json, 'articles_read'),
      challengesJoined = _impact(json, 'challenges_joined'),
      posts = _impact(json, 'posts'),
      tickets = (json['activity'] as Json)['tickets'] as int,
      donated = '${(json['activity'] as Json)['donations_approved_amount']}',
      pendingDonations = (json['activity'] as Json)['donations_pending'] as int,
      donations = [
        for (final item in json['recent_donations'] as List<dynamic>)
          UserDonation.fromJson(item as Json),
      ];

  static int _impact(Json json, String key) =>
      ((json['activity'] as Json)['impact'] as Json)[key] as int? ?? 0;
}

class AdminArticle {
  final String title;
  final String summary;
  final String status;
  final String statusLabel;
  final String author;
  final String category;
  final int reads;
  final String reviewNote;

  AdminArticle.fromJson(Json json)
    : title = json['title'] as String,
      summary = json['summary'] as String? ?? '',
      status = json['status'] as String,
      statusLabel = json['status_display'] as String,
      author = _name(json['author']),
      category = (json['category'] as Json)['name'] as String,
      reads = json['read_count'] as int? ?? 0,
      reviewNote = json['review_note'] as String? ?? '';
}

class AdminCampaign {
  final String title;
  final String status;
  final String statusLabel;
  final String target;
  final String collected;
  final num percent;
  final bool accepting;
  final int pending;
  final int donors;

  AdminCampaign.fromJson(Json json)
    : title = json['title'] as String,
      status = json['status'] as String,
      statusLabel = json['status_display'] as String,
      target = '${json['target_amount']}',
      collected = '${json['approved_total'] ?? 0}',
      percent = _number(json['progress_percent']),
      accepting = json['accepting_donations'] as bool,
      pending = json['pending_count'] as int? ?? 0,
      donors = json['donor_count'] as int? ?? 0;
}

class AdminPost {
  final String id;
  final String author;
  final String content;
  final String? challenge;
  final int likes;
  final int comments;
  final int images;
  final DateTime? createdAt;

  AdminPost.fromJson(Json json)
    : id = json['id'] as String,
      author = _name(json['author']),
      content = json['content'] as String,
      challenge = (json['challenge'] as Json?)?['title'] as String?,
      likes = json['like_count'] as int? ?? 0,
      comments = json['comment_count'] as int? ?? 0,
      images = json['image_count'] as int? ?? 0,
      createdAt = _time(json['created_at']);
}

class AdminComment {
  final String id;
  final String author;
  final String content;
  final String postAuthor;
  final String postExcerpt;
  final DateTime? createdAt;

  AdminComment.fromJson(Json json)
    : id = '${json['id']}',
      author = _name(json['author']),
      content = json['content'] as String,
      postAuthor = (json['post'] as Json)['author_name'] as String,
      postExcerpt = (json['post'] as Json)['excerpt'] as String,
      createdAt = _time(json['created_at']);
}
