import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/models/app_user.dart';

import 'fake_backend.dart';

const AppUser admin = AppUser(
  id: 'u-1',
  username: 'steven',
  email: 'steven@example.com',
  displayName: 'Steven',
  role: 'admin',
);

const AuthSession adminSession = AuthSession(token: 'token-1', user: admin);

Map<String, dynamic> _person(String name) => {
  'id': 'p-$name',
  'name': name,
  'role': 'Pengguna',
};

typedef Json = Map<String, dynamic>;

/// A stand-in for the admin side of `/api/v1/dashboard/`, added to
/// [FakeBackend].
class FakeAdmin {
  final FakeBackend backend;

  /// Everything but reads, as `METHOD path body`.
  final List<String> writes = [];

  /// Answers the next write with this instead.
  http.Response? failure;

  final Json ticket = {
    'id': 'abcdef12-0000-0000-0000-000000000000',
    'subject': 'Poin challenge hilang',
    'description': 'Check-in kemarin nggak kecatat.',
    'status': 'open',
    'status_display': 'Terbuka',
    'priority': 'high',
    'priority_display': 'Tinggi',
    'requester': {..._person('Budi'), 'email': 'budi@example.com'},
    'assignee': null,
    'messages_count': 1,
    'is_assigned_to_me': false,
    'can_assign_to_me': true,
    'can_reply': false,
    'can_update_status': false,
    'closed_at': null,
    'attachments': <Object>[],
    'created_at': '2026-12-01T10:00:00+07:00',
    'updated_at': '2026-12-01T10:00:00+07:00',
  };

  final List<Json> messages = [
    {
      'id': 1,
      'author': _person('Budi'),
      'is_admin_response': false,
      'is_own': false,
      'message': 'Tolong dicek ya, kak.',
      'reply_to': null,
      'created_at': '2026-12-01T10:05:00+07:00',
    },
  ];

  final List<Json> challenges = [
    {
      'id': 1,
      'title': 'Bawa botol sendiri',
      'slug': 'bawa-botol',
      'description': 'Kurangi botol sekali pakai.',
      'start_date': '2026-12-01',
      'end_date': '2026-12-14',
      'goal_type': 'check_in',
      'goal_target': null,
      'badge': null,
      'is_published': true,
      'status': 'active',
      'duration_days': 14,
      'participants_count': 5,
    },
  ];

  final List<Json> badges = [
    {
      'id': 7,
      'name': 'Pejuang Sepeda',
      'slug': 'pejuang-sepeda',
      'description': 'Rajin gowes.',
      'icon': 'bike',
      'tone': 'gold',
      'challenge_count': 0,
      'holder_count': 3,
    },
  ];

  final List<Json> goals = [
    {
      'id': 3,
      'title': 'Baca bareng',
      'description': '',
      'goal_type': 'articles_read',
      'target': 200,
      'start_date': '2026-12-01',
      'end_date': '2026-12-31',
      'is_published': true,
      'status': 'active',
      'progress': {
        'current': 150,
        'percent': 75,
        'reached': false,
        'is_money': false,
        'unit': 'artikel',
        'days_left': 23,
      },
    },
  ];

  final Json member = {
    'id': 'u-2',
    'username': 'budi',
    'email': 'budi@example.com',
    'first_name': '',
    'last_name': '',
    'display_name': 'Budi',
    'avatar_url': '',
    'role': 'user',
    'is_active': true,
    'date_joined': '2026-11-01T10:00:00+07:00',
    'last_login': null,
    'post_count': 2,
    'article_count': 1,
    'guard': null,
  };

  final List<Json> posts = [
    {
      'id': 'post-1',
      'author': _person('Budi'),
      'content': 'Jual follower murah!',
      'challenge': null,
      'like_count': 0,
      'comment_count': 1,
      'image_count': 0,
      'created_at': '2026-12-01T10:00:00+07:00',
    },
  ];

  final List<Json> comments = [
    {
      'id': 'comment-1',
      'author': _person('Sari'),
      'content': 'Spam nih.',
      'post': {'id': 'post-1', 'excerpt': 'Jual', 'author_name': 'Budi'},
      'parent': null,
      'created_at': '2026-12-01T11:00:00+07:00',
    },
  ];

  FakeAdmin(this.backend) {
    final previous = backend.override;
    backend.override = (request) {
      final path = request.url.path;
      if (path.endsWith('/accounts/me/')) return jsonResponse(admin.toJson());
      const base = '/api/v1/dashboard/';
      if (!path.startsWith(base) || path == '${base}home/') {
        return previous?.call(request);
      }
      if (request.headers['Authorization'] != 'Token ${backend.token}') {
        return jsonResponse({'detail': 'Token tidak valid.'}, 401);
      }
      final rest = path.substring(base.length);
      if (request.method != 'GET') {
        writes.add('${request.method} $rest ${request.body}'.trim());
        if (failure != null) return failure;
      }
      return _answer(request, rest);
    };
  }

  /// The query of the last read of [path].
  Map<String, String> queryOf(String path) => backend.requests
      .lastWhere(
        (r) => r.method == 'GET' && r.url.path == '/api/v1/dashboard/$path',
      )
      .url
      .queryParameters;

  http.Response _page(List<Object> results, [Json? metrics]) => jsonResponse({
    'count': results.length,
    'next': null,
    'previous': null,
    'results': results,
    'metrics': ?metrics,
  });

  http.Response _answer(http.Request request, String path) {
    final method = request.method;
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Json;
    final noContent = http.Response('', 204);
    final id = ticket['id'];

    if (path == 'overview/') {
      return jsonResponse({
        'helpdesk': {'assigned_to_me': 2, 'unassigned': 4, 'active_total': 9},
        'todo': [
          {
            'key': 'unassigned',
            'label': 'Tiket belum diambil',
            'value': 4,
            'icon': 'inbox',
            'tone': 'danger',
          },
          {
            'key': 'donations',
            'label': 'Donasi menunggu',
            'value': 3,
            'hint': '150000.00',
            'icon': 'hand-heart',
            'tone': 'secondary',
          },
        ],
        'week': [
          {'label': 'Pengguna baru', 'value': 11, 'icon': 'user-plus'},
          {
            'label': 'Donasi disetujui',
            'value': '250000.00',
            'icon': 'hand-heart',
            'is_money': true,
          },
        ],
      });
    }
    if (path == 'helpdesk/tickets/stats/') {
      return jsonResponse({
        'kpis': {
          'total': 12,
          'active': 9,
          'assigned_to_me': 2,
          'unassigned': 4,
          'high_active': 1,
          'resolved_week': 3,
        },
        'status': <Object>[],
        'priority': <Object>[],
      });
    }
    if (path == 'helpdesk/tickets/') return _page([ticket]);
    if (path == 'helpdesk/tickets/$id/') {
      if (method == 'DELETE') return noContent;
      if (method == 'PATCH') ticket['status'] = body['status'];
      return jsonResponse(ticket);
    }
    if (path == 'helpdesk/tickets/$id/assign/') {
      ticket.addAll({
        'assignee': _person('Steven'),
        'is_assigned_to_me': true,
        'can_assign_to_me': false,
        'can_reply': true,
        'can_update_status': true,
      });
      return jsonResponse(ticket);
    }
    if (path == 'helpdesk/tickets/$id/messages/') {
      if (method == 'GET') return jsonResponse(messages);
      final message = {
        'id': 2,
        'author': _person('Steven'),
        'is_admin_response': true,
        'is_own': true,
        'message': body['message'],
        'reply_to': null,
        'created_at': '2026-12-02T10:00:00+07:00',
      };
      messages.add(message);
      return jsonResponse(message, 201);
    }

    for (final (name, items, key) in [
      ('challenges', challenges, 'slug'),
      ('badges', badges, 'slug'),
      ('goals', goals, 'id'),
    ]) {
      if (path == '$name/') {
        if (method == 'GET') return _page(items);
        return jsonResponse({...items.first, ...body}, 201);
      }
      for (final item in items) {
        if (path != '$name/${item[key]}/') continue;
        if (method == 'DELETE') {
          items.remove(item);
          return noContent;
        }
        item.addAll(body);
        return jsonResponse(item);
      }
    }

    if (path == 'users/') {
      return _page(
        [member],
        {'total': 20, 'admins': 2, 'new_week': 5, 'inactive': 1},
      );
    }
    if (path == 'users/u-2/') {
      if (method == 'PATCH') member.addAll(body);
      return jsonResponse({
        ...member,
        'activity': {
          'impact': {'articles_read': 8, 'challenges_joined': 2, 'posts': 2},
          'donations_approved_amount': '75000.00',
          'donations_pending': 1,
          'tickets': 1,
        },
        'recent_posts': <Object>[],
        'recent_articles': <Object>[],
        'recent_donations': [
          {
            'id': 1,
            'campaign': 'Bersihkan Sungai',
            'amount': '75000.00',
            'status': 'APPROVED',
            'created_at': '2026-12-01T10:00:00+07:00',
          },
        ],
      });
    }
    if (path == 'articles/') {
      return _page(
        [
          {
            'id': 1,
            'title': 'Cara bikin kompos',
            'slug': 'kompos',
            'summary': 'Gampang kok.',
            'status': 'PENDING',
            'status_display': 'Menunggu review',
            'author': _person('Sari'),
            'category': {'id': 1, 'name': 'Kompos'},
            'read_count': 4,
            'review_note': '',
            'submitted_at': '2026-12-01T10:00:00+07:00',
            'published_at': null,
            'updated_at': '2026-12-01T10:00:00+07:00',
          },
        ],
        {'total': 30, 'published': 22, 'pending': 5, 'drafts': 3},
      );
    }
    if (path == 'donations/campaigns/') {
      return _page(
        [
          {
            'id': 1,
            'title': 'Bersihkan Sungai',
            'slug': 'sungai',
            'status': 'PUBLISHED',
            'status_display': 'Tayang',
            'target_amount': '5000000.00',
            'approved_total': '1250000.00',
            'progress_percent': 25.0,
            'accepting_donations': true,
            'pending_count': 3,
            'donor_count': 10,
            'starts_at': null,
            'ends_at': null,
            'created_at': '2026-12-01T10:00:00+07:00',
          },
        ],
        {
          'collected': '1250000.00',
          'pending': 3,
          'pending_amount': '150000.00',
          'donors': 10,
          'open_campaigns': 1,
        },
      );
    }
    if (path == 'feeds/posts/') {
      return _page(List.of(posts), {
        'posts': 1,
        'posts_week': 1,
        'comments': 1,
        'likes': 0,
      });
    }
    if (path == 'feeds/comments/') return _page(List.of(comments));
    if (path == 'feeds/posts/post-1/') {
      posts.clear();
      return noContent;
    }
    if (path == 'feeds/comments/comment-1/') {
      comments.clear();
      return noContent;
    }
    return jsonResponse({'detail': 'Tidak ditemukan.'}, 404);
  }
}
