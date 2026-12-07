import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;

import 'fake_backend.dart';

/// The profile half of the accounts API, in the shapes DRF sends. It plugs into
/// [FakeBackend.override] and remembers what was changed.
class FakeProfile {
  final FakeBackend backend;

  String firstName = '';
  String lastName = '';
  String email = 'steven@example.com';
  String bio = '';
  String avatarUrl = '';
  int? featured = 1;

  /// Set to answer the summary and badge requests with a server error.
  bool broken = false;

  /// Field errors for the next profile update.
  Map<String, dynamic>? rejectUpdate;

  FakeProfile(this.backend) {
    backend.override = _handle;
  }

  Map<String, dynamic> get user => {
    'id': 'u-1',
    'username': 'steven',
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'display_name': '$firstName $lastName'.trim().isEmpty
        ? 'steven'
        : '$firstName $lastName'.trim(),
    'bio': bio,
    'avatar_url': avatarUrl,
    'role': 'user',
    'date_joined': '2026-11-01T10:00:00+07:00',
  };

  Map<String, dynamic> get _summary {
    final steps = [
      ('first_name', 'Isi nama depan', firstName),
      ('last_name', 'Isi nama belakang', lastName),
      ('email', 'Isi email', email),
      ('bio', 'Tulis bio singkat', bio),
    ];
    final done = steps.where((step) => step.$3.isNotEmpty).length;
    return {
      'completion': {
        'percent': (done / steps.length * 100).round(),
        'steps': [
          for (final step in steps)
            {'field': step.$1, 'label': step.$2, 'done': step.$3.isNotEmpty},
        ],
      },
      'stats': [
        {'label': 'Tiket dibuat', 'value': 3, 'icon': 'ticket', 'hint': 'a'},
        {
          'label': 'Sedang diproses',
          'value': 1,
          'icon': 'hourglass',
          'hint': 'b',
        },
        {'label': 'Terjawab', 'value': 2, 'icon': 'circle-check', 'hint': 'c'},
      ],
      'impact': {
        'articles_read': 12,
        'articles_published': 0,
        'challenges_joined': 4,
        'challenges_completed': 2,
        'longest_streak': 7,
        'badges': 2,
        'posts': 5,
        'encouragements': 6,
        'likes_received': 9,
        'campaigns_supported': 1,
      },
    };
  }

  Map<String, dynamic> _badge(int id, String name, String icon) => {
    'id': id,
    'name': name,
    'slug': name.toLowerCase().replaceAll(' ', '-'),
    'description': 'Lencana $name',
    'icon': icon,
    'tone': 'primary',
  };

  Map<String, dynamic> get _badges => {
    'earned': [
      {
        'id': 1,
        'badge': _badge(10, 'Tunas Baru', 'sprout'),
        'challenge': {'id': 'c1', 'title': 'Minggu Tanpa Plastik', 'slug': 'a'},
        'awarded_at': '2026-11-20T10:00:00+07:00',
        'is_featured': featured == 1,
      },
      {
        'id': 2,
        'badge': _badge(11, 'Pejuang Sepeda', 'bike'),
        'challenge': null,
        'awarded_at': '2026-11-28T10:00:00+07:00',
        'is_featured': featured == 2,
      },
    ],
    'locked': [
      {
        ..._badge(12, 'Hemat Air', 'droplets'),
        'challenges': [
          {'id': 'c2', 'title': 'Mandi Lima Menit', 'slug': 'b'},
        ],
      },
    ],
    'featured': featured,
    'total': 3,
  };

  http.Response? _handle(http.Request request) {
    final path = request.url.path.replaceFirst('/api/v1/accounts/', '');
    if (!path.startsWith('me/')) return null;
    if (request.headers['Authorization'] != 'Token ${backend.token}') {
      return jsonResponse({'detail': 'Token tidak valid.'}, 401);
    }
    final failure = jsonResponse({'detail': 'Server lagi bermasalah.'}, 500);

    switch ('${request.method} $path') {
      case 'GET me/':
        return jsonResponse(user);
      case 'PATCH me/':
        final errors = rejectUpdate;
        if (errors != null) {
          rejectUpdate = null;
          return jsonResponse(errors, 400);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        firstName = body['first_name'] as String;
        lastName = body['last_name'] as String;
        email = body['email'] as String;
        bio = body['bio'] as String;
        return jsonResponse(user);
      case 'GET me/summary/':
        return broken ? failure : jsonResponse(_summary);
      case 'GET me/badges/':
        return broken ? failure : jsonResponse(_badges);
      case 'POST me/badges/featured/':
        if (broken) return failure;
        featured =
            (jsonDecode(request.body) as Map<String, dynamic>)['user_badge']
                as int?;
        return jsonResponse({'featured': featured});
      case 'POST me/avatar/':
        avatarUrl = 'http://127.0.0.1:8000/media/avatars/baru.png';
        return jsonResponse(user);
      case 'DELETE me/avatar/':
        avatarUrl = '';
        return http.Response('', 204);
    }
    return null;
  }
}

/// A small PNG: the left half red, the right half blue.
Future<Uint8List> twoTonePng({int width = 40, int height = 20}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final half = width / 2;
  canvas
    ..drawRect(
      Rect.fromLTWH(0, 0, half, height.toDouble()),
      Paint()..color = const Color(0xFFFF0000),
    )
    ..drawRect(
      Rect.fromLTWH(half, 0, half, height.toDouble()),
      Paint()..color = const Color(0xFF0000FF),
    );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
