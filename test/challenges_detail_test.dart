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
import 'package:selaras_mobile/features/challenges/screens/challenge_detail_screen.dart';
import 'package:selaras_mobile/features/challenges/screens/challenges_screen.dart';

import 'support/fake_backend.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class _FakeDetailServer {
  bool joined;
  bool checkedInToday;
  bool completed = false;
  String status;
  String goalType;
  int? goalTarget;
  int currentProgress;
  String todayNotes;
  bool failDetail = false;
  bool earnBadgeOnCheckIn = false;

  _FakeDetailServer({
    this.joined = false,
    this.checkedInToday = false,
    this.status = 'active',
    this.goalType = 'check_in',
    this.goalTarget,
    this.currentProgress = 0,
    this.todayNotes = '',
  });

  ChallengesApi get api => ChallengesApi(clientFactory: () => MockClient(_go));

  Map<String, dynamic> _badgeJson() => {
    'id': 3,
    'name': 'Pejuang Tanpa Plastik',
    'slug': 'pejuang-tanpa-plastik',
    'description': 'Selesaikan target 7 hari bebas plastik.',
    'icon': 'recycle',
    'tone': 'gold',
  };

  Map<String, dynamic> _challengeJson() => {
    'id': 1,
    'title': '7 Hari Tanpa Plastik',
    'slug': 'tanpa-plastik',
    'description': 'Bawa tumbler dan kantong belanja sendiri setiap hari.',
    'start_date': '2026-12-01',
    'end_date': '2026-12-07',
    'goal_type': goalType,
    'goal_target': goalTarget,
    'badge': _badgeJson(),
    'status': status,
    'duration_days': 7,
    'participants_count': joined ? 15 : 14,
    'is_joined': joined,
  };

  Map<String, dynamic> _detailJson() {
    final target = goalType == 'check_in' ? 7 : (goalTarget ?? 5);
    final percent = ((currentProgress * 100) ~/ target).clamp(0, 100);
    final today = DateTime.now();
    final todayIso =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';

    return {
      'challenge': _challengeJson(),
      'participation': joined
          ? {
              'id': 99,
              'created_at': '2026-12-01T08:00:00Z',
              'completed_at': completed ? '2026-12-07T08:00:00Z' : null,
            }
          : null,
      'progress': joined
          ? {
              'current': currentProgress,
              'target': target,
              'remaining': (target - currentProgress).clamp(0, target),
              'percent': percent,
              'reached': currentProgress >= target,
              'completed': completed,
              'unit': goalType == 'donation_amount'
                  ? 'rupiah'
                  : goalType == 'articles_read'
                  ? 'artikel'
                  : 'check-in',
              'is_money': goalType == 'donation_amount',
            }
          : null,
      'streak': {'current': checkedInToday ? 2 : 1, 'best': 3},
      'already_checked_in_today': checkedInToday,
      'progress_records': joined && checkedInToday
          ? [
              {
                'id': 501,
                'progress_date': todayIso,
                'notes': todayNotes,
                'is_completed': true,
              },
            ]
          : [],
      'earned_badge': completed,
      'leaderboard': joined
          ? [
              {
                'rank': 1,
                'user': {
                  'id': 'u-1',
                  'username': 'steven',
                  'display_name': 'Steven',
                  'avatar_url': '',
                  'featured_badge': _badgeJson(),
                },
                'value': currentProgress,
                'percent': percent,
                'completed': completed,
                'is_me': true,
              },
            ]
          : [],
      'my_rank': null,
      'ranked_total': joined ? 15 : 0,
    };
  }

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
      return _json([_challengeJson()]);
    }
    if (path.endsWith('/join/')) {
      joined = true;
      return _json({'message': 'Kamu sudah gabung di challenge ini!'}, 201);
    }
    if (path.endsWith('/leave/')) {
      joined = false;
      checkedInToday = false;
      currentProgress = 0;
      todayNotes = '';
      return http.Response('', 204);
    }
    if (path.endsWith('/progress/')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      todayNotes = (body['notes'] ?? '').toString();
      if (!checkedInToday) {
        checkedInToday = true;
        currentProgress = earnBadgeOnCheckIn ? 7 : currentProgress + 1;
      }
      if (earnBadgeOnCheckIn) completed = true;
      return _json({
        'message': earnBadgeOnCheckIn
            ? 'Challenge selesai! Kamu dapat lencana.'
            : 'Progres tersimpan.',
        'completed': completed,
        'newly_earned_badge': earnBadgeOnCheckIn ? _badgeJson() : null,
      }, 201);
    }

    if (failDetail) return _json({'detail': 'Server error.'}, 500);
    return _json(_detailJson());
  }
}

Future<void> _pumpDetail(
  WidgetTester tester, {
  required _FakeDetailServer server,
  AuthSession? session,
  VoidCallback? onMutated,
  void Function(String)? onNavigateModule,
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
        home: ChallengeDetailScreen(
          slug: 'tanpa-plastik',
          api: server.api,
          onMutated: onMutated,
          onNavigateModule: onNavigateModule,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('ChallengeDetailScreen', () {
    testWidgets('guest sees details, teaser leaderboard, and login CTA', (
      tester,
    ) async {
      final server = _FakeDetailServer();
      await _pumpDetail(tester, server: server);

      expect(find.text('7 Hari Tanpa Plastik'), findsWidgets);
      expect(find.text('Tentang challenge ini'), findsOneWidget);
      expect(find.text('Cara ikutan'), findsOneWidget);
      expect(find.text('Pejuang Tanpa Plastik'), findsOneWidget);
      expect(find.textContaining('14 peserta'), findsWidgets);
      expect(find.byKey(const Key('detail-login-to-join')), findsOneWidget);

      await tester.tap(find.byKey(const Key('detail-login-to-join')));
      await tester.pumpAndSettle();
      expect(find.text('Login Page'), findsOneWidget);
    });

    testWidgets('signed-in user can join, check in, edit notes, and leave', (
      tester,
    ) async {
      final server = _FakeDetailServer()..earnBadgeOnCheckIn = true;
      var mutatedCount = 0;

      await _pumpDetail(
        tester,
        server: server,
        session: savedSession(),
        onMutated: () => mutatedCount++,
      );

      // Join challenge
      expect(find.byKey(const Key('detail-join-button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail-join-button')));
      await tester.pumpAndSettle();

      expect(mutatedCount, 1);
      expect(find.text('Status kamu'), findsOneWidget);
      expect(find.text('Papan peringkat'), findsOneWidget);
      expect(find.byKey(const Key('detail-checkin-button')), findsOneWidget);

      // Open check-in sheet and submit reflection
      await tester.tap(find.byKey(const Key('detail-checkin-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('checkin-notes-field')),
        'Bawa tumbler ke kampus!',
      );
      await tester.tap(find.byKey(const Key('checkin-submit-button')));
      await tester.pumpAndSettle();

      expect(mutatedCount, 2);
      expect(find.text('Kamu sudah check-in hari ini'), findsOneWidget);
      expect(find.text('“Bawa tumbler ke kampus!”'), findsOneWidget);
      expect(find.text('Sudah kamu miliki'), findsOneWidget);
      expect(find.text('100%'), findsWidgets);

      // Edit today's reflection
      final editBtn = find.byKey(const Key('detail-edit-checkin-button'));
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('checkin-notes-field')),
        'Bawa tumbler dan kotak makan!',
      );
      await tester.tap(find.byKey(const Key('checkin-submit-button')));
      await tester.pumpAndSettle();

      expect(find.text('“Bawa tumbler dan kotak makan!”'), findsOneWidget);

      // Leave challenge with confirmation
      final leaveBtn = find.byKey(const Key('detail-leave-button'));
      await tester.ensureVisible(leaveBtn);
      await tester.pumpAndSettle();
      await tester.tap(leaveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari challenge?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-leave-challenge')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail-join-button')), findsOneWidget);
    });

    testWidgets('tracked donation challenge shows Rupiah progress and CTA', (
      tester,
    ) async {
      final server = _FakeDetailServer(
        joined: true,
        goalType: 'donation_amount',
        goalTarget: 100000,
        currentProgress: 25000,
      );
      String? navigatedRoute;

      await _pumpDetail(
        tester,
        server: server,
        session: savedSession(),
        onNavigateModule: (route) => navigatedRoute = route,
      );

      expect(find.textContaining('Rp 25.000'), findsWidgets);
      expect(find.textContaining('Rp 100.000'), findsWidgets);
      expect(find.byKey(const Key('detail-checkin-button')), findsNothing);

      final cta = find.byKey(const Key('detail-tracked-action-button'));
      expect(cta, findsOneWidget);
      await tester.tap(cta);
      await tester.pumpAndSettle();
      expect(navigatedRoute, AppRoutes.donations);
    });

    testWidgets('upcoming challenge shows start date notice instead of join', (
      tester,
    ) async {
      final server = _FakeDetailServer(status: 'upcoming');
      await _pumpDetail(tester, server: server, session: savedSession());

      expect(find.byKey(const Key('detail-join-button')), findsNothing);
      expect(find.textContaining('Challenge ini dimulai'), findsOneWidget);
    });

    testWidgets('tapping a card in ChallengesScreen opens detail screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final server = _FakeDetailServer();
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

      await tester.tap(find.text('7 Hari Tanpa Plastik'));
      await tester.pumpAndSettle();

      expect(find.text('Tentang challenge ini'), findsOneWidget);
      expect(find.byKey(const Key('detail-join-button')), findsOneWidget);
    });

    testWidgets('fits a narrow 320px screen without overflow', (tester) async {
      final server = _FakeDetailServer(
        joined: true,
        checkedInToday: true,
        currentProgress: 3,
        todayNotes: 'Aksi ramah lingkungan hari ini.',
      );
      await _pumpDetail(
        tester,
        server: server,
        session: savedSession(),
        size: const Size(320, 2000),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
