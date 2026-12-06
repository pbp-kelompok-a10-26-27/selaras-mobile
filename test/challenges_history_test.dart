import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/challenges/data/challenges_api.dart';
import 'package:selaras_mobile/features/challenges/screens/challenge_history_screen.dart';
import 'package:selaras_mobile/features/challenges/screens/challenges_screen.dart';

import 'support/fake_backend.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class _FakeHistoryServer {
  int? featuredBadgeId = 88;
  final List<int?> featureRequests = [];

  ChallengesApi get api => ChallengesApi(clientFactory: () => MockClient(_go));

  Map<String, dynamic> _challenge1() => {
    'id': 1,
    'title': '7 Hari Tanpa Plastik',
    'slug': 'tanpa-plastik',
    'description': 'Bawa tumbler setiap hari.',
    'start_date': '2026-12-01',
    'end_date': '2026-12-07',
    'goal_type': 'check_in',
    'goal_target': null,
    'badge': {
      'id': 3,
      'name': 'Pejuang Tanpa Plastik',
      'slug': 'pejuang-tanpa-plastik',
      'description': 'Bebas plastik 7 hari.',
      'icon': 'recycle',
      'tone': 'gold',
    },
    'status': 'active',
    'duration_days': 7,
    'participants_count': 12,
    'is_joined': true,
  };

  Map<String, dynamic> _challenge2() => {
    'id': 2,
    'title': 'Baca 5 Artikel Hijau',
    'slug': 'baca-5-artikel',
    'description': 'Baca artikel pilihan bulan ini.',
    'start_date': '2026-12-01',
    'end_date': '2026-12-30',
    'goal_type': 'articles_read',
    'goal_target': 5,
    'badge': null,
    'status': 'active',
    'duration_days': 30,
    'participants_count': 9,
    'is_joined': true,
  };

  Future<http.Response> _go(http.Request request) async {
    final path = request.url.path;

    if (path.endsWith('/weather/')) {
      return _json({
        'temperature': 29,
        'condition': 'Cerah',
        'icon': 'sun',
        'is_outdoor_friendly': true,
        'suggestion': 'Cocok aktivitas hijau.',
        'location_label': 'Jakarta (bawaan)',
        'is_custom_location': false,
        'latitude': -6.2088,
        'longitude': 106.8456,
        'is_fallback': false,
      });
    }
    if (path.endsWith('/community-goals/')) {
      return _json([]);
    }
    if (path.endsWith('/api/v1/challenges/')) {
      return _json([_challenge1(), _challenge2()]);
    }
    if (path.endsWith('/badges/feature/')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      featuredBadgeId = body['user_badge_id'] as int?;
      featureRequests.add(featuredBadgeId);
      return _json({'detail': 'ok'});
    }
    if (path.endsWith('/history/')) {
      final tab = request.url.queryParameters['tab'] ?? 'all';
      final completedItem = {
        'id': 11,
        'challenge': _challenge1(),
        'progress': {
          'current': 7,
          'target': 7,
          'remaining': 0,
          'percent': 100,
          'reached': true,
          'completed': true,
          'unit': 'check-in',
          'is_money': false,
        },
        'created_at': '2026-12-01T08:00:00Z',
        'completed_at': '2026-12-07T08:00:00Z',
      };
      final ongoingItem = {
        'id': 12,
        'challenge': _challenge2(),
        'progress': {
          'current': 2,
          'target': 5,
          'remaining': 3,
          'percent': 40,
          'reached': false,
          'completed': false,
          'unit': 'artikel',
          'is_money': false,
        },
        'created_at': '2026-12-02T08:00:00Z',
        'completed_at': null,
      };

      final participations = switch (tab) {
        'ongoing' => [ongoingItem],
        'completed' => [completedItem],
        _ => [completedItem, ongoingItem],
      };

      return _json({
        'total_joined': 2,
        'total_ongoing': 1,
        'total_completed': 1,
        'total_checkins': 7,
        'participations': participations,
        'user_badges': [
          {
            'id': 88,
            'badge': {
              'id': 3,
              'name': 'Pejuang Tanpa Plastik',
              'slug': 'pejuang-tanpa-plastik',
              'description': 'Bebas plastik 7 hari.',
              'icon': 'recycle',
              'tone': 'gold',
            },
            'challenge': {
              'id': 1,
              'title': '7 Hari Tanpa Plastik',
              'slug': 'tanpa-plastik',
            },
            'awarded_at': '2026-12-07T08:00:00Z',
            'is_featured': featuredBadgeId == 88,
          },
          {
            'id': 89,
            'badge': {
              'id': 4,
              'name': 'Pembaca Tekun',
              'slug': 'pembaca-tekun',
              'description': 'Rajin membaca edukasi lingkungan.',
              'icon': 'book-open',
              'tone': 'primary',
            },
            'challenge': null,
            'awarded_at': '2026-12-05T08:00:00Z',
            'is_featured': featuredBadgeId == 89,
          },
        ],
      });
    }

    // Detail fallback
    return _json({
      'challenge': _challenge2(),
      'participation': {
        'id': 12,
        'created_at': '2026-12-02T08:00:00Z',
        'completed_at': null,
      },
      'progress': {
        'current': 2,
        'target': 5,
        'remaining': 3,
        'percent': 40,
        'reached': false,
        'completed': false,
        'unit': 'artikel',
        'is_money': false,
      },
      'streak': {'current': 0, 'best': 0},
      'already_checked_in_today': false,
      'progress_records': [],
      'earned_badge': false,
      'leaderboard': [],
      'ranked_total': 9,
    });
  }
}

Future<void> _pumpHistory(
  WidgetTester tester, {
  required _FakeHistoryServer server,
  AuthSession? session,
  Size size = const Size(420, 1800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final auth = AuthController(
    api: FakeBackend().api,
    store: MemorySessionStore(session),
  );
  await auth.restore();
  if (session == null) auth.continueAsGuest();

  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Login Page')),
        },
        home: ChallengeHistoryScreen(api: server.api),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('ChallengeHistoryScreen', () {
    testWidgets('guest sees login prompt and can navigate to login', (
      tester,
    ) async {
      final server = _FakeHistoryServer();
      await _pumpHistory(tester, server: server);

      expect(find.text('Kamu belum masuk'), findsOneWidget);
      await tester.tap(find.text('Masuk sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('Login Page'), findsOneWidget);
    });

    testWidgets(
      'signed-in user sees stats, toggles featured badge, filters tabs, and opens detail',
      (tester) async {
        final server = _FakeHistoryServer();
        await _pumpHistory(tester, server: server, session: savedSession());

        expect(find.text('Diikuti'), findsOneWidget);
        expect(find.text('Check-ins'), findsOneWidget);
        expect(find.text('Pejuang Tanpa Plastik'), findsOneWidget);
        expect(find.text('UTAMA'), findsOneWidget);
        expect(find.text('7 Hari Tanpa Plastik'), findsOneWidget);
        expect(find.text('Baca 5 Artikel Hijau'), findsOneWidget);

        // Switch featured badge to second badge (id 89)
        final featureSecond = find.byKey(const Key('badge-feature-89'));
        await tester.ensureVisible(featureSecond);
        await tester.pumpAndSettle();
        await tester.tap(featureSecond);
        await tester.pumpAndSettle();

        expect(server.featureRequests, [89]);
        expect(server.featuredBadgeId, 89);

        // Switch to ongoing tab
        final ongoingTab = find.byKey(const Key('history-tab-ongoing'));
        await tester.ensureVisible(ongoingTab);
        await tester.pumpAndSettle();
        await tester.tap(ongoingTab);
        await tester.pumpAndSettle();

        expect(find.text('Baca 5 Artikel Hijau'), findsOneWidget);
        expect(find.text('7 Hari Tanpa Plastik'), findsNothing);

        // Open challenge detail from history card
        await tester.tap(find.text('Baca 5 Artikel Hijau'));
        await tester.pumpAndSettle();
        expect(find.text('Tentang challenge ini'), findsOneWidget);
      },
    );

    testWidgets('tapping Challenge saya from ChallengesScreen opens history', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final server = _FakeHistoryServer();
      final auth = AuthController(
        api: FakeBackend().api,
        store: MemorySessionStore(savedSession()),
      );
      await auth.restore();

      await tester.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ChallengesScreen(api: server.api),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('challenges-history-action')));
      await tester.pumpAndSettle();

      expect(find.text('Challenge Saya'), findsOneWidget);
      expect(find.text('Lencana saya'), findsOneWidget);
    });

    testWidgets('fits a narrow 320px screen without overflow', (tester) async {
      final server = _FakeHistoryServer();
      await _pumpHistory(
        tester,
        server: server,
        session: savedSession(),
        size: const Size(320, 2000),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
