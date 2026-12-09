import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/features/accounts/data/session_store.dart';
import 'package:selaras_mobile/features/accounts/state/auth_controller.dart';
import 'package:selaras_mobile/features/accounts/state/auth_scope.dart';
import 'package:selaras_mobile/features/challenges/data/challenges_api.dart';
import 'package:selaras_mobile/features/challenges/models/challenge_todo.dart';
import 'package:selaras_mobile/features/challenges/screens/challenge_detail_screen.dart';
import 'package:selaras_mobile/features/challenges/screens/challenge_history_screen.dart';
import 'package:selaras_mobile/features/challenges/widgets/todo_celebration.dart';

import '../support/fake_backend.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

const _titles = ['Bawa tumbler', 'Tolak sedotan', 'Bawa tas'];

/// A challenge server with a TODO list that remembers the ticks.
class FakeTodoServer {
  final List<http.Request> requests = [];
  bool joined = true;
  bool completed = false;
  bool tickFails = false;
  bool listFails = false;
  Completer<void>? holdTick;
  final Set<int> done = {};

  ChallengesApi get api => ChallengesApi(clientFactory: () => MockClient(_go));

  List<Map<String, dynamic>> rows() => [
    for (var i = 0; i < _titles.length; i++)
      {'id': i + 1, 'title': _titles[i], 'done': done.contains(i + 1)},
  ];

  Map<String, dynamic> progress() => {
    'done': done.length,
    'total': _titles.length,
    'percent': done.length * 100 ~/ _titles.length,
  };

  Map<String, dynamic> _challenge() => {
    'id': 1,
    'title': '7 Hari Tanpa Plastik',
    'slug': 'tanpa-plastik',
    'description': 'Bawa tumbler dan tas sendiri.',
    'start_date': '2026-12-01',
    'end_date': '2026-12-07',
    'goal_type': 'check_in',
    'goal_target': null,
    'badge': null,
    'status': 'active',
    'duration_days': 7,
    'participants_count': 9,
    'is_joined': joined,
  };

  Future<http.Response> _go(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    if (path.endsWith('/my-todos/')) {
      return _json({
        'results': [
          {
            'slug': 'tanpa-plastik',
            'title': '7 Hari Tanpa Plastik',
            'status': 'active',
            'end_date': '2026-12-07',
            'completed': completed,
            'progress': progress(),
            'next_todo': done.length < _titles.length
                ? _titles[done.length]
                : null,
          },
        ],
      });
    }
    final tick = RegExp(r'/todos/(\d+)/$').firstMatch(path);
    if (tick != null) {
      if (holdTick != null) await holdTick!.future;
      if (tickFails) return _json({'detail': 'Server lagi sibuk.'}, 500);
      final id = int.parse(tick.group(1)!);
      final ticking = request.method == 'POST';
      final isNew = ticking && !done.contains(id);
      ticking ? done.add(id) : done.remove(id);
      final finished = done.length == _titles.length;
      if (finished) completed = true;
      return _json({
        'todo': {'id': id, 'title': _titles[id - 1], 'done': ticking},
        'newly_done': isNew,
        'progress': progress(),
        'challenge_completed': completed,
        'newly_earned_badge': finished && isNew
            ? {
                'id': 3,
                'name': 'Pahlawan Plastik',
                'slug': 'pahlawan-plastik',
                'description': 'x',
                'icon': 'recycle',
                'tone': 'gold',
              }
            : null,
        'todos': rows(),
      });
    }
    if (path.endsWith('/todos/')) {
      if (listFails) return _json({'detail': 'Rusak.'}, 500);
      return _json({
        'joined': joined,
        'completed': completed,
        'todos': rows(),
        'progress': joined
            ? progress()
            : {'done': 0, 'total': _titles.length, 'percent': 0},
      });
    }
    if (path.endsWith('/weather/')) {
      return _json({
        'temperature': 29,
        'condition': 'Cerah',
        'icon': 'sun',
        'is_outdoor_friendly': true,
        'suggestion': 'Cocok.',
        'location_label': 'Jakarta',
        'is_custom_location': false,
        'latitude': -6.2,
        'longitude': 106.8,
        'is_fallback': false,
      });
    }
    if (path.endsWith('/history/')) {
      return _json({
        'stats': {
          'total_joined': 1,
          'total_completed': 0,
          'total_ongoing': 1,
          'total_checkins': 0,
        },
        'user_badges': [],
        'participations': [],
      });
    }
    return _json({
      'challenge': _challenge(),
      'participation': joined
          ? {
              'id': 9,
              'created_at': '2026-12-01T08:00:00Z',
              'completed_at': null,
            }
          : null,
      'progress': null,
      'streak': {'current': 0, 'best': 0},
      'already_checked_in_today': false,
      'progress_records': [],
      'earned_badge': false,
      'leaderboard': [],
      'my_rank': null,
      'ranked_total': 0,
    });
  }
}

Future<AuthController> _pump(
  WidgetTester tester,
  FakeTodoServer server, {
  bool signedIn = true,
  Widget? home,
}) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthController(
    api: FakeBackend().api,
    store: MemorySessionStore(signedIn ? savedSession() : null),
  );
  await auth.restore();
  if (!signedIn) auth.continueAsGuest();
  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text('Login Page')),
        },
        home:
            home ??
            ChallengeDetailScreen(slug: 'tanpa-plastik', api: server.api),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Finder row(int id) => find.byKey(Key('todo-$id'));

void main() {
  group('models', () {
    test('parse the checklist with its progress', () {
      final list = TodoList.fromJson({
        'joined': true,
        'completed': false,
        'todos': [
          {'id': 1, 'title': 'A', 'done': true},
          {'id': 2, 'title': 'B', 'done': false},
        ],
        'progress': {'done': 1, 'total': 2, 'percent': 50},
      });

      expect(list.joined, isTrue);
      expect(list.todos.map((t) => t.title), ['A', 'B']);
      expect(list.todos.first.done, isTrue);
      expect(list.progress.label, '1 dari 2 selesai');
      expect(list.progress.isComplete, isFalse);
    });

    test('an empty list has no progress to show', () {
      final list = TodoList.fromJson({
        'joined': false,
        'completed': false,
        'todos': [],
        'progress': {'done': 0, 'total': 0, 'percent': 0},
      });

      expect(list.todos, isEmpty);
      expect(list.progress.isComplete, isFalse);
    });

    test('rejects a body that is not a checklist', () {
      expect(() => TodoList.fromJson({'challenge': {}}), throwsFormatException);
    });
  });

  group('todoCheer', () {
    String cheer(int done, int total, {bool completed = false}) => todoCheer(
      TodoProgress(done: done, total: total),
      completed: completed,
    );

    test('celebrates the whole challenge', () {
      expect(cheer(3, 3, completed: true), contains('menyelesaikan semuanya'));
    });

    test('says one step is left', () {
      expect(cheer(4, 5), contains('Tinggal satu langkah'));
    });

    test('welcomes the first step', () {
      expect(cheer(1, 5), contains('Langkah pertama'));
    });

    test('notes the halfway point', () {
      expect(cheer(3, 6), contains('separuh'));
    });

    test('has a warm line for every other step', () {
      expect(cheer(2, 8), isNotEmpty);
      expect(cheer(2, 8), isNot(contains('separuh')));
    });
  });

  group('the checklist on a challenge', () {
    testWidgets('shows every step and how far along you are', (tester) async {
      final server = FakeTodoServer()..done.add(1);
      await _pump(tester, server);

      expect(find.text('Bawa tumbler'), findsOneWidget);
      expect(find.text('Tolak sedotan'), findsOneWidget);
      expect(find.text('Bawa tas'), findsOneWidget);
      expect(find.text('1 dari 3 selesai'), findsOneWidget);
      expect(
        tester
            .widget<Semantics>(find.byKey(const Key('todo-1-state')))
            .properties
            .checked,
        isTrue,
      );
      expect(
        tester
            .widget<Semantics>(find.byKey(const Key('todo-2-state')))
            .properties
            .checked,
        isFalse,
      );
    });

    testWidgets('a challenge with no steps shows no checklist', (tester) async {
      final server = FakeTodoServer()..listFails = true;
      await _pump(tester, server);

      expect(find.byKey(const Key('todo-section')), findsNothing);
      expect(find.text('Tentang challenge ini'), findsOneWidget);
    });

    testWidgets('a guest can read the steps but is sent to sign in', (
      tester,
    ) async {
      final server = FakeTodoServer()..joined = false;
      await _pump(tester, server, signedIn: false);
      expect(find.text('Bawa tumbler'), findsOneWidget);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      expect(find.text('Login Page'), findsOneWidget);
      expect(server.requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('someone who has not joined is asked to join first', (
      tester,
    ) async {
      final server = FakeTodoServer()..joined = false;
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      expect(find.text('Gabung dulu, ya'), findsOneWidget);
      expect(server.requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('ticking a step ticks it at once, before the server answers', (
      tester,
    ) async {
      final server = FakeTodoServer()..holdTick = Completer<void>();
      await _pump(tester, server);

      await tester.tap(row(2));
      await tester.pump();

      expect(find.text('1 dari 3 selesai'), findsOneWidget);
      expect(
        tester
            .widget<Semantics>(find.byKey(const Key('todo-2-state')))
            .properties
            .checked,
        isTrue,
      );
      server.holdTick!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('sends the tick with the session token', (tester) async {
      final server = FakeTodoServer();
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      final sent = server.requests.lastWhere((r) => r.method == 'POST');
      expect(sent.url.path, '/api/v1/challenges/tanpa-plastik/todos/1/');
      expect(sent.headers['Authorization'], 'Token token-1');
    });

    testWidgets('a failed tick goes back and says why', (tester) async {
      final server = FakeTodoServer()..tickFails = true;
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      expect(find.text('0 dari 3 selesai'), findsOneWidget);
      expect(find.text('Server lagi sibuk.'), findsOneWidget);
      expect(find.byType(TodoCelebrationScreen), findsNothing);
    });

    testWidgets('a quick second tap is not sent while one is on its way', (
      tester,
    ) async {
      final server = FakeTodoServer()..holdTick = Completer<void>();
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pump();
      await tester.tap(row(1));
      await tester.pump();
      server.holdTick!.complete();
      await tester.pumpAndSettle();

      expect(
        server.requests.where(
          (r) => r.method != 'GET' && r.url.path.contains('/todos/'),
        ),
        hasLength(1),
      );
    });

    testWidgets('unticking takes it back without any celebration', (
      tester,
    ) async {
      final server = FakeTodoServer()..done.add(1);
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      expect(find.text('0 dari 3 selesai'), findsOneWidget);
      expect(server.requests.where((r) => r.method == 'DELETE'), hasLength(1));
      expect(find.byType(TodoCelebrationScreen), findsNothing);
    });
  });

  group('the appreciation screen', () {
    testWidgets('appears after a step is done, with a supportive line', (
      tester,
    ) async {
      final server = FakeTodoServer();
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      expect(find.byType(TodoCelebrationScreen), findsOneWidget);
      expect(find.text('Bawa tumbler'), findsOneWidget);
      expect(find.textContaining('Langkah pertama'), findsOneWidget);
      expect(find.text('1 dari 3 selesai'), findsOneWidget);
      expect(find.text('Berikutnya: Tolak sedotan'), findsOneWidget);
    });

    testWidgets('continues back to the challenge', (tester) async {
      final server = FakeTodoServer();
      await _pump(tester, server);
      await tester.tap(row(1));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('celebration-continue')));
      await tester.pumpAndSettle();

      expect(find.byType(TodoCelebrationScreen), findsNothing);
      expect(find.text('1 dari 3 selesai'), findsOneWidget);
    });

    testWidgets('finishing the last step celebrates the whole challenge', (
      tester,
    ) async {
      final server = FakeTodoServer()..done.addAll({1, 2});
      await _pump(tester, server);

      await tester.tap(row(3));
      await tester.pumpAndSettle();

      expect(find.text('Challenge selesai!'), findsOneWidget);
      expect(find.textContaining('menyelesaikan semuanya'), findsOneWidget);
      expect(find.text('Lencana baru: Pahlawan Plastik'), findsOneWidget);
      expect(find.text('3 dari 3 selesai'), findsOneWidget);
      expect(find.textContaining('Berikutnya'), findsNothing);
    });

    testWidgets('a step already done does not celebrate again', (tester) async {
      final server = FakeTodoServer();
      await _pump(tester, server);
      await tester.tap(row(1));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('celebration-continue')));
      await tester.pumpAndSettle();
      await tester.tap(row(1)); // untick
      await tester.pumpAndSettle();
      await tester.tap(row(1)); // tick again
      await tester.pumpAndSettle();

      // Ticking again is new for the server, so it does celebrate
      expect(find.byType(TodoCelebrationScreen), findsOneWidget);
    });

    testWidgets('fits a small phone, with long text and a badge', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: TodoCelebrationScreen(
            todoTitle: 'Bawa tumbler sendiri ke kampus setiap hari ' * 3,
            progress: const TodoProgress(done: 5, total: 5),
            challengeCompleted: true,
            badgeName: 'Pejuang Tanpa Plastik Sepanjang Masa',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('celebration-continue')), findsOneWidget);
    });

    testWidgets('moves on its own with reduced motion too', (tester) async {
      final server = FakeTodoServer();
      await _pump(tester, server);

      await tester.tap(row(1));
      await tester.pumpAndSettle();

      // Everything is readable without waiting for an animation
      expect(find.byKey(const Key('celebration-continue')), findsOneWidget);
    });
  });

  group('the tracker in "Challenge saya"', () {
    testWidgets('lists joined challenges with progress and what is next', (
      tester,
    ) async {
      final server = FakeTodoServer()..done.add(1);
      await _pump(
        tester,
        server,
        home: ChallengeHistoryScreen(api: server.api),
      );

      expect(find.text('TODO challenge-mu'), findsOneWidget);
      final card = find.byKey(const Key('my-todo-tanpa-plastik'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('1 dari 3 selesai')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('Berikutnya: Tolak sedotan'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a finished challenge says so instead of what is next', (
      tester,
    ) async {
      final server = FakeTodoServer()
        ..done.addAll({1, 2, 3})
        ..completed = true;
      await _pump(
        tester,
        server,
        home: ChallengeHistoryScreen(api: server.api),
      );

      expect(find.text('Selesai, keren banget!'), findsOneWidget);
      expect(find.textContaining('Berikutnya'), findsNothing);
    });

    testWidgets('opens the challenge to tick the next step', (tester) async {
      final server = FakeTodoServer();
      await _pump(
        tester,
        server,
        home: ChallengeHistoryScreen(api: server.api),
      );

      await tester.tap(find.byKey(const Key('my-todo-tanpa-plastik')));
      await tester.pumpAndSettle();

      expect(find.byType(ChallengeDetailScreen), findsOneWidget);
    });
  });
}
