import 'dart:async';

import 'package:http/http.dart' as http;

import 'fake_backend.dart';

Map<String, dynamic> _article(String title, {String? readAt}) => {
  'slug': title.toLowerCase().replaceAll(' ', '-'),
  'title': title,
  'summary': 'Ringkasan $title',
  'category': 'Kompos',
  'image_url': null,
  'reading_minutes': 3,
  'read_at': readAt,
};

/// What is popular right now, as `/dashboard/trending/` sends it.
Map<String, dynamic> sampleTrending() => {
  'feeds': [
    {
      'id': 'p1',
      'excerpt': 'Seminggu naik sepeda ke kampus',
      'author': {'name': 'Ayu', 'username': 'ayu', 'avatar_url': ''},
      'like_count': 17,
      'comment_count': 4,
      'image_url': null,
    },
  ],
  'articles': [
    {
      'slug': 'kompos-untuk-pemula',
      'title': 'Kompos untuk pemula',
      'category': 'Kompos',
      'reads': 30,
    },
  ],
  'challenges': [
    {
      'slug': 'jalan-kaki-seminggu',
      'title': 'Jalan kaki seminggu',
      'participants': 25,
      'days_left': 3,
    },
  ],
  'campaigns': [
    {
      'slug': 'mangrove',
      'title': 'Tanam seribu mangrove',
      'image_url': null,
      'target_amount': '2000000.00',
      'collected': '900000.00',
      'percent': 45,
      'ends_at': null,
    },
  ],
};

/// What a signed-in member's home looks like.
Map<String, dynamic> sampleHome() => {
  'profile': {
    'completion': 50,
    'featured_badge': {
      'name': 'Pejuang Sepeda',
      'icon': 'bike',
      'tone': 'gold',
    },
    'stats': [
      {'label': 'Tiket dibuat', 'value': 3, 'icon': 'ticket'},
      {'label': 'Sedang diproses', 'value': 1, 'icon': 'hourglass'},
      {'label': 'Terjawab', 'value': 2, 'icon': 'circle-check'},
    ],
    'impact': {'articles_read': 12, 'challenges_completed': 4, 'badges': 2},
  },
  'todo': {'open_tickets': 1, 'pending_donations': 2},
  'challenges': [
    {
      'slug': 'bawa-botol',
      'title': 'Bawa botol sendiri',
      'goal_type': 'check_in',
      'current': 2,
      'target': 7,
      'percent': 28,
      'completed': false,
      'unit': 'check-in',
      'days_left': 3,
      'checked_in_today': false,
    },
    {
      'slug': 'rajin-baca',
      'title': 'Rajin baca',
      'goal_type': 'articles_read',
      'current': 4,
      'target': 4,
      'percent': 100,
      'completed': true,
      'unit': 'artikel',
      'days_left': 0,
      'checked_in_today': null,
    },
  ],
  'recent_reads': [
    _article('Cara bikin kompos', readAt: '2026-12-01T10:00:00+07:00'),
  ],
  'articles': [_article('Hemat air di rumah')],
  'campaigns': [
    {
      'slug': 'sungai',
      'title': 'Bersihkan Sungai Ciliwung',
      'image_url': null,
      'target_amount': '5000000.00',
      'collected': '1250000.00',
      'percent': 25,
      'ends_at': null,
    },
  ],
  'personalized': false,
  'trending': sampleTrending(),
  'goals': [
    {
      'id': 1,
      'title': 'Baca bareng',
      'current': 150,
      'target': 200,
      'percent': 75,
      'mine': 3,
      'unit': 'artikel',
      'is_money': false,
      'days_left': 5,
    },
  ],
};

/// A home with nothing in it, as a brand new account or a guest sees it.
Map<String, dynamic> emptyHome({bool guest = false}) => {
  'profile': guest
      ? null
      : {
          'completion': 25,
          'featured_badge': null,
          'stats': <Object>[],
          'impact': <String, Object>{},
        },
  'todo': guest ? null : {'open_tickets': 0, 'pending_donations': 0},
  'challenges': <Object>[],
  'recent_reads': <Object>[],
  'articles': <Object>[],
  'campaigns': <Object>[],
  'goals': <Object>[],
  'personalized': false,
  'trending': {
    'feeds': <Object>[],
    'articles': <Object>[],
    'challenges': <Object>[],
    'campaigns': <Object>[],
  },
};

/// A stand-in for `/api/v1/dashboard/home/`, added to [FakeBackend].
class FakeHome {
  final FakeBackend backend;
  Map<String, dynamic> data = sampleHome();
  bool broken = false;

  /// What the title search was asked, in order.
  final List<String> searches = [];

  /// Answers a search only once its completer is done, to test slow replies.
  final Map<String, Completer<void>> holdSearch = {};
  bool searchBroken = false;

  static const _articles = [
    {
      'slug': 'kompos-untuk-pemula',
      'title': 'Kompos untuk pemula',
      'category': 'Kompos',
    },
    {'slug': 'hemat-air-mandi', 'title': 'Hemat air mandi', 'category': 'Air'},
  ];
  static const _challenges = [
    {
      'slug': 'tanpa-plastik',
      'title': 'Seminggu tanpa plastik',
      'days_left': 3,
    },
  ];

  Future<http.Response> _search(http.Request request) async {
    final query = request.url.queryParameters['q'] ?? '';
    searches.add(query);
    final hold = holdSearch[query];
    if (hold != null) await hold.future;
    if (searchBroken) {
      return jsonResponse({'detail': 'Pencarian lagi sibuk.'}, 500);
    }
    final q = query.trim().toLowerCase();
    bool match(Map<String, Object> item) =>
        q.length >= 2 && (item['title'] as String).toLowerCase().contains(q);
    return jsonResponse({
      'articles': _articles.where(match).toList(),
      'challenges': _challenges.where(match).toList(),
    });
  }

  FakeHome(this.backend) {
    final previous = backend.override;
    backend.override = (request) {
      if (request.url.path == '/api/v1/dashboard/search/') {
        return _search(request);
      }
      if (request.url.path != '/api/v1/dashboard/home/') {
        return previous?.call(request);
      }
      if (broken) return jsonResponse({'detail': 'Server lagi sibuk.'}, 500);
      final header = request.headers['Authorization'];
      if (header == null) {
        return jsonResponse({...data, 'profile': null, 'todo': null});
      }
      if (header != 'Token ${backend.token}') {
        return jsonResponse({'detail': 'Token tidak valid.'}, 401);
      }
      return jsonResponse(data);
    };
  }

  int get calls => backend.requests
      .where((request) => request.url.path == '/api/v1/dashboard/home/')
      .length;
}
