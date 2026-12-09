import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/challenges/data/challenges_api.dart';
import 'package:selaras_mobile/features/challenges/models/challenge.dart';
import 'package:selaras_mobile/features/challenges/screens/challenges_screen.dart';
import 'package:selaras_mobile/features/challenges/state/challenges_controller.dart';

import 'support/fake_backend.dart';

import 'package:flutter/rendering.dart';
import 'package:selaras_mobile/core/theme/app_fonts.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class _FakeChallengesServer {
  final List<http.Request> requests = [];
  bool failList = false;
  bool failOptional = false;
  bool unauthorizedList = false;

  final List<Map<String, dynamic>> items = [
    {
      'id': 1,
      'title': '7 Hari Tanpa Plastik',
      'slug': 'tanpa-plastik',
      'description': 'Kurangi plastik sekali pakai dengan tumbler pribadi.',
      'start_date': '2026-12-01',
      'end_date': '2026-12-07',
      'goal_type': 'check_in',
      'goal_target': null,
      'badge': {
        'id': 10,
        'name': 'Pejuang Tanpa Plastik',
        'slug': 'pejuang-tanpa-plastik',
        'description': 'Bebas plastik 7 hari.',
        'icon': 'recycle',
        'tone': 'gold',
      },
      'status': 'active',
      'duration_days': 7,
      'participants_count': 24,
      'is_joined': true,
    },
    {
      'id': 2,
      'title': 'Baca 5 Artikel Hijau',
      'slug': 'baca-5-artikel',
      'description': 'Perluas wawasan gaya hidup rendah karbon.',
      'start_date': '2026-12-10',
      'end_date': '2026-12-20',
      'goal_type': 'articles_read',
      'goal_target': 5,
      'badge': null,
      'status': 'upcoming',
      'duration_days': 11,
      'participants_count': 8,
      'is_joined': false,
    },
  ];

  ChallengesApi get api => ChallengesApi(clientFactory: () => MockClient(_go));

  Future<http.Response> _go(http.Request request) async {
    requests.add(request);
    final path = request.url.path;

    if (path.endsWith('/weather/')) {
      if (failOptional) return _json({'detail': 'Weather down'}, 503);
      final isCustom = request.url.queryParameters.containsKey('lat');
      return _json({
        'temperature': isCustom ? 24 : 30,
        'condition': isCustom ? 'Hujan' : 'Cerah',
        'icon': isCustom ? 'cloud-rain' : 'sun',
        'is_outdoor_friendly': !isCustom,
        'suggestion': isCustom
            ? 'Lagi hujan. Saatnya aksi hemat listrik di dalam rumah.'
            : 'Langit cerah! Cocok untuk bersepeda atau jalan kaki.',
        'location_label': isCustom ? 'Lokasimu' : 'Jakarta (bawaan)',
        'is_custom_location': isCustom,
        'latitude':
            double.tryParse(request.url.queryParameters['lat'] ?? '') ??
            -6.2088,
        'longitude':
            double.tryParse(request.url.queryParameters['lon'] ?? '') ??
            106.8456,
        'is_fallback': false,
      });
    }

    if (path.endsWith('/community-goals/')) {
      if (failOptional) return _json({'detail': 'Not deployed'}, 404);
      final signedIn = request.headers.containsKey('Authorization');
      return _json([
        {
          'goal': {
            'id': 4,
            'title': '2.000 artikel dibaca bulan ini',
            'description': 'Mari belajar hidup berkelanjutan bersama.',
            'goal_type': 'articles_read',
            'target': 2000,
          },
          'current': 900,
          'target': 2000,
          'percent': 45,
          'reached': false,
          'mine': signedIn ? 6 : null,
          'unit': 'artikel',
          'days_left': 10,
          'action_label': 'Baca artikel',
        },
      ]);
    }

    if (unauthorizedList) {
      return _json({'detail': 'Token tidak valid.'}, 401);
    }
    if (failList) {
      return _json({'detail': 'Server sedang sibuk.'}, 500);
    }

    final status = request.url.queryParameters['status'];
    final search = (request.url.queryParameters['search'] ?? '').toLowerCase();
    final filtered = items.where((item) {
      if (status == 'active' && item['status'] != 'active') return false;
      if (status == 'upcoming' && item['status'] != 'upcoming') return false;
      if (status == 'ended' && item['status'] != 'ended') return false;
      if (status == 'my' && item['is_joined'] != true) return false;
      if (search.isNotEmpty) {
        final hay = '${item['title']} ${item['description']}'.toLowerCase();
        if (!hay.contains(search)) return false;
      }
      return true;
    }).toList();

    return _json(filtered);
  }
}

Future<void> _pumpCatalog(
  WidgetTester tester, {
  required _FakeChallengesServer server,
  AuthSession? session,
  void Function(Challenge)? onOpenChallenge,
  VoidCallback? onOpenHistory,
  Size size = const Size(420, 1400),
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
        home: ChallengesScreen(
          api: server.api,
          onOpenChallenge: onOpenChallenge,
          onOpenHistory: onOpenHistory,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('ChallengesController', () {
    test(
      'loads catalog even when optional weather/goals endpoints fail',
      () async {
        final server = _FakeChallengesServer()..failOptional = true;
        final controller = ChallengesController(api: server.api);

        await controller.syncAuth(token: null, isSignedIn: false);

        expect(controller.challenges, hasLength(2));
        expect(controller.weather, isNull);
        expect(controller.communityGoals, isEmpty);
        expect(controller.errorMessage, isNull);
        controller.dispose();
      },
    );

    test('resets my filter on sign out and notifies on 401', () async {
      var unauthorizedCalled = false;
      final server = _FakeChallengesServer();
      final controller = ChallengesController(
        api: server.api,
        onUnauthorized: () => unauthorizedCalled = true,
      );

      await controller.syncAuth(token: 'tok-1', isSignedIn: true);
      await controller.setStatusFilter(ChallengeStatusFilter.my);
      expect(controller.statusFilter, ChallengeStatusFilter.my);
      expect(controller.challenges, hasLength(1));

      await controller.syncAuth(token: null, isSignedIn: false);
      expect(controller.statusFilter, ChallengeStatusFilter.all);
      expect(controller.challenges, hasLength(2));

      server.unauthorizedList = true;
      await controller.syncAuth(token: 'expired', isSignedIn: true);
      expect(unauthorizedCalled, isTrue);
      controller.dispose();
    });
  });

  group('ChallengesScreen catalog', () {
    testWidgets(
      'guest sees weather, community goals, and catalog without my filter',
      (tester) async {
        final server = _FakeChallengesServer();
        await _pumpCatalog(tester, server: server);

        expect(find.text('Cuaca hari ini: Cerah'), findsOneWidget);
        expect(find.text('Target komunitas'), findsOneWidget);
        expect(find.text('2.000 artikel dibaca bulan ini'), findsOneWidget);
        expect(
          find.text('Masuk untuk ikut menghitung kontribusimu.'),
          findsOneWidget,
        );
        expect(find.text('7 Hari Tanpa Plastik'), findsOneWidget);
        expect(find.text('Baca 5 Artikel Hijau'), findsOneWidget);
        expect(find.text('2 challenge'), findsOneWidget);
        expect(find.byKey(const Key('challenges-filter-my')), findsNothing);
      },
    );

    testWidgets(
      'signed-in user sees personal contribution, my filter, and opens card',
      (tester) async {
        final server = _FakeChallengesServer();
        Challenge? opened;
        var historyOpened = false;

        await _pumpCatalog(
          tester,
          server: server,
          session: savedSession(),
          onOpenChallenge: (c) => opened = c,
          onOpenHistory: () => historyOpened = true,
        );

        final myFilter = find.byKey(const Key('challenges-filter-my'));
        expect(myFilter, findsOneWidget);
        expect(find.textContaining('Kontribusimu:'), findsOneWidget);

        await tester.ensureVisible(myFilter);
        await tester.pumpAndSettle();
        await tester.tap(myFilter);
        await tester.pumpAndSettle();

        expect(find.text('1 challenge'), findsOneWidget);
        expect(find.text('7 Hari Tanpa Plastik'), findsOneWidget);
        expect(find.text('Baca 5 Artikel Hijau'), findsNothing);

        await tester.tap(find.text('7 Hari Tanpa Plastik'));
        await tester.pumpAndSettle();
        expect(opened?.slug, 'tanpa-plastik');

        final historyChip = find.byKey(const Key('challenges-history-chip'));
        await tester.ensureVisible(historyChip);
        await tester.pumpAndSettle();
        await tester.tap(historyChip);
        await tester.pumpAndSettle();
        expect(historyOpened, isTrue);
      },
    );

    testWidgets('buttons keep the brand font and pill shape', (tester) async {
      await _pumpCatalog(
        tester,
        server: _FakeChallengesServer(),
        session: savedSession(),
        size: const Size(320, 1400),
      );

      final chip = find.byKey(const Key('challenges-history-chip'));
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(of: chip, matching: find.byType(RichText)).last,
      );
      expect(label.text.style?.fontFamily, AppFonts.sans);
      final button = tester.widget<Material>(
        find.descendant(of: chip, matching: find.byType(Material)),
      );
      expect(button.shape, isA<StadiumBorder>());
      // The page heading is never broken in the middle of a word
      expect(tester.getSize(find.text('Challenge hijau')).height, lessThan(80));
    });

    testWidgets('search filters catalog and reset restores all challenges', (
      tester,
    ) async {
      final server = _FakeChallengesServer();
      await _pumpCatalog(tester, server: server);

      await tester.enterText(
        find.byKey(const Key('challenges-search-field')),
        'tidak-ada',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Challenge tidak ditemukan'), findsOneWidget);
      expect(find.text('0 challenge'), findsOneWidget);

      await tester.tap(find.byKey(const Key('challenges-reset-filters')));
      await tester.pumpAndSettle();

      expect(find.text('2 challenge'), findsOneWidget);
      expect(find.text('7 Hari Tanpa Plastik'), findsOneWidget);
    });

    testWidgets('location picker updates weather advice card', (tester) async {
      final server = _FakeChallengesServer();
      await _pumpCatalog(tester, server: server);

      expect(find.text('Jakarta (bawaan)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('weather-change-location')));
      await tester.pumpAndSettle();

      expect(find.text('Pilih lokasi cuaca'), findsOneWidget);
      await tester.tap(find.text('Bandung'));
      await tester.pumpAndSettle();

      expect(find.text('Cuaca hari ini: Hujan'), findsOneWidget);
      expect(find.text('Bandung'), findsOneWidget);
    });

    testWidgets('shows retry state on error and recovers cleanly', (
      tester,
    ) async {
      final server = _FakeChallengesServer()..failList = true;
      await _pumpCatalog(tester, server: server);

      expect(find.text('Gagal memuat challenge'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      server.failList = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('7 Hari Tanpa Plastik'), findsOneWidget);
    });

    testWidgets('fits a narrow 320px screen without overflow', (tester) async {
      final server = _FakeChallengesServer();
      await _pumpCatalog(
        tester,
        server: server,
        session: savedSession(),
        size: const Size(320, 1400),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
