import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:selaras_mobile/core/constants/api_endpoints.dart';
import 'package:selaras_mobile/core/navigation/route_names.dart';
import 'package:selaras_mobile/features/challenges/data/challenges_api.dart';
import 'package:selaras_mobile/features/challenges/models/challenge.dart';
import 'package:selaras_mobile/features/challenges/models/challenge_badge.dart';
import 'package:selaras_mobile/features/challenges/utils/challenge_formatters.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _sampleBadgeJson() => {
  'id': 3,
  'name': 'Pejuang Tanpa Plastik',
  'slug': 'pejuang-tanpa-plastik',
  'description': 'Selesaikan 7 hari bebas plastik sekali pakai.',
  'icon': 'recycle',
  'tone': 'gold',
};

Map<String, dynamic> _sampleChallengeJson({
  int id = 1,
  String slug = 'tanpa-plastik-7-hari',
  String goalType = 'check_in',
  int? goalTarget,
  bool includeExtras = true,
}) => {
  'id': id,
  'title': '7 Hari Tanpa Plastik',
  'slug': slug,
  'description': 'Bawa tumbler dan kantong belanja sendiri setiap hari.',
  'start_date': '2026-12-01',
  'end_date': '2026-12-07',
  'goal_type': goalType,
  'goal_target': goalTarget,
  'badge': _sampleBadgeJson(),
  'status': 'active',
  'duration_days': 7,
  if (includeExtras) 'participants_count': 14,
  if (includeExtras) 'is_joined': true,
};

void main() {
  group('ApiEndpoints (challenges)', () {
    test('builds challenge routes with encoded slugs', () {
      expect(ApiEndpoints.challenges, endsWith('/api/v1/challenges/'));
      expect(
        ApiEndpoints.challengeDetail('zero-waste'),
        endsWith('/api/v1/challenges/zero-waste/'),
      );
      expect(
        ApiEndpoints.challengeJoin('zero-waste'),
        endsWith('/api/v1/challenges/zero-waste/join/'),
      );
      expect(
        ApiEndpoints.challengeLeave('zero-waste'),
        endsWith('/api/v1/challenges/zero-waste/leave/'),
      );
      expect(
        ApiEndpoints.challengeProgress('zero-waste'),
        endsWith('/api/v1/challenges/zero-waste/progress/'),
      );
      expect(
        ApiEndpoints.challengeHistory,
        endsWith('/api/v1/challenges/history/'),
      );
      expect(
        ApiEndpoints.challengeFeaturedBadge,
        endsWith('/api/v1/challenges/badges/feature/'),
      );
      expect(
        ApiEndpoints.challengeCommunityGoals,
        endsWith('/api/v1/challenges/community-goals/'),
      );
      expect(
        ApiEndpoints.challengeWeather,
        endsWith('/api/v1/challenges/weather/'),
      );
    });
  });

  group('Challenge models & formatters', () {
    test('parses minimal ChallengeListSerializer payload safely', () {
      final challenge = Challenge.fromJson(
        _sampleChallengeJson(includeExtras: false),
      );
      expect(challenge.id, 1);
      expect(challenge.goalType, ChallengeGoalType.checkIn);
      expect(challenge.isTracked, isFalse);
      expect(challenge.target, 7);
      expect(challenge.participantsCount, 0);
      expect(challenge.isJoined, isFalse);
      expect(challenge.badge?.tone, BadgeTone.gold);
    });

    test('computes target for tracked challenges', () {
      final challenge = Challenge.fromJson(
        _sampleChallengeJson(goalType: 'donation_amount', goalTarget: 150000),
      );
      expect(challenge.isTracked, isTrue);
      expect(challenge.goalType.isMoney, isTrue);
      expect(challenge.target, 150000);
    });

    test('formats rupiah, numbers, dates, icons, and goal routes', () {
      expect(ChallengeFormatters.number(0), '0');
      expect(ChallengeFormatters.number(1250000), '1.250.000');
      expect(ChallengeFormatters.rupiah(50000), 'Rp 50.000');
      expect(
        ChallengeFormatters.shortDate(DateTime(2026, 12, 5)),
        '5 Des 2026',
      );
      expect(
        ChallengeFormatters.fullDateWithWeekday(DateTime(2026, 12, 5)),
        'Sabtu, 5 Desember 2026',
      );
      expect(ChallengeFormatters.lucideIcon('recycle'), LucideIcons.recycle);
      expect(
        ChallengeFormatters.lucideIcon('cloud-rain'),
        LucideIcons.cloudRain,
      );
      expect(ChallengeFormatters.lucideIcon('unknown-icon'), LucideIcons.award);
      expect(
        ChallengeFormatters.actionRouteForGoal(ChallengeGoalType.articlesRead),
        AppRoutes.articles,
      );
      expect(
        ChallengeFormatters.actionRouteForGoal(
          ChallengeGoalType.donationAmount,
        ),
        AppRoutes.donations,
      );
      expect(
        ChallengeFormatters.actionRouteForGoal(ChallengeGoalType.postsCreated),
        AppRoutes.feed,
      );
      expect(
        ChallengeFormatters.actionRouteForGoal(ChallengeGoalType.checkIn),
        isNull,
      );
    });
  });

  group('ChallengesApi', () {
    test('listChallenges parses array and sends search/status/token', () async {
      late http.Request captured;
      final api = ChallengesApi(
        clientFactory: () => MockClient((request) async {
          captured = request;
          return _json([_sampleChallengeJson()]);
        }),
      );

      final items = await api.listChallenges(
        search: 'plastik',
        status: 'active',
        token: 'tok-123',
      );

      expect(items, hasLength(1));
      expect(items.single.slug, 'tanpa-plastik-7-hari');
      expect(captured.method, 'GET');
      expect(captured.url.queryParameters, {
        'search': 'plastik',
        'status': 'active',
      });
      expect(captured.headers['Authorization'], 'Token tok-123');
    });

    test('listChallenges also supports paginated results envelope', () async {
      final api = ChallengesApi(
        clientFactory: () => MockClient(
          (_) async => _json({
            'count': 1,
            'results': [_sampleChallengeJson(id: 9)],
          }),
        ),
      );

      final items = await api.listChallenges(status: 'all');
      expect(items.single.id, 9);
    });

    test('getChallengeDetail parses nested detail, progress, streak and leaderboard', () async {
      final api = ChallengesApi(
        clientFactory: () => MockClient(
          (_) async => _json({
            'challenge': _sampleChallengeJson(),
            'participation': {
              'id': 11,
              'created_at': '2026-12-01T08:00:00+07:00',
              'completed_at': null,
            },
            'progress': {
              'current': 3,
              'target': 7,
              'remaining': 4,
              'percent': 42,
              'reached': false,
              'completed': false,
              'unit': 'check-in',
              'is_money': false,
            },
            'streak': {'current': 3, 'best': 3},
            'already_checked_in_today': true,
            'progress_records': [
              {
                'id': 101,
                'progress_date': '2026-12-05',
                'notes': 'Bawa tumbler ke kampus',
                'is_completed': true,
              },
            ],
            'earned_badge': false,
            'leaderboard': [
              {
                'rank': 1,
                'user': {
                  'id': 'u-1',
                  'username': 'fayyad',
                  'display_name': 'Fayyad',
                  'avatar_url': '',
                  'featured_badge': _sampleBadgeJson(),
                },
                'value': 3,
                'percent': 42,
                'completed': false,
                'is_me': true,
              },
            ],
            'my_rank': null,
            'ranked_total': 14,
          }),
        ),
      );

      final detail = await api.getChallengeDetail(
        'tanpa-plastik-7-hari',
        token: 'tok-1',
      );

      expect(detail.isJoined, isTrue);
      expect(detail.progress?.percent, 42);
      expect(detail.streak.current, 3);
      expect(detail.streak.best, 3);
      expect(detail.alreadyCheckedInToday, isTrue);
      expect(detail.progressRecords.single.notes, 'Bawa tumbler ke kampus');
      expect(detail.leaderboard.single.name, 'Fayyad');
      expect(detail.leaderboard.single.featuredBadge?.name, isNotEmpty);
      expect(detail.rankedTotal, 14);
    });

    test(
      'joinChallenge, leaveChallenge, and submitCheckIn send POST + token',
      () async {
        final requests = <http.Request>[];
        final api = ChallengesApi(
          clientFactory: () => MockClient((request) async {
            requests.add(request);
            if (request.url.path.endsWith('/join/')) {
              return _json({'message': 'Kamu sudah gabung!'}, 201);
            }
            if (request.url.path.endsWith('/leave/')) {
              return http.Response('', 204);
            }
            if (request.url.path.endsWith('/progress/')) {
              return _json({
                'message': 'Challenge selesai!',
                'completed': true,
                'streak': {'current': 7, 'best': 7},
                'progress': {
                  'current': 7,
                  'target': 7,
                  'percent': 100,
                  'completed': true,
                },
                'record': {
                  'id': 202,
                  'progress_date': '2026-12-07',
                  'notes': 'Hari terakhir berhasil!',
                  'is_completed': true,
                },
                'newly_earned_badge': _sampleBadgeJson(),
              }, 201);
            }
            return _json({'detail': 'Not found'}, 404);
          }),
        );

        final joined = await api.joinChallenge('demo', token: 'tok-abc');
        expect(joined.message, 'Kamu sudah gabung!');

        final checkIn = await api.submitCheckIn(
          'demo',
          notes: '  Hari terakhir berhasil!  ',
          token: 'tok-abc',
        );
        expect(checkIn.completed, isTrue);
        expect(checkIn.newlyEarnedBadge?.name, 'Pejuang Tanpa Plastik');
        expect(checkIn.streak?.best, 7);
        expect(jsonDecode(requests[1].body), {
          'notes': 'Hari terakhir berhasil!',
        });

        await api.leaveChallenge('demo', token: 'tok-abc');
        expect(requests.map((r) => r.method), ['POST', 'POST', 'POST']);
        for (final req in requests) {
          expect(req.headers['Authorization'], 'Token tok-abc');
        }
      },
    );

    test('getHistory and setFeaturedBadge parse stats and badges', () async {
      final requests = <http.Request>[];
      final api = ChallengesApi(
        clientFactory: () => MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/history/')) {
            return _json({
              'total_joined': 2,
              'total_ongoing': 1,
              'total_completed': 1,
              'total_checkins': 9,
              'participations': [
                {
                  'id': 5,
                  'challenge': _sampleChallengeJson(),
                  'progress': {'current': 7, 'target': 7, 'percent': 100},
                  'created_at': '2026-12-01T00:00:00Z',
                  'completed_at': '2026-12-07T10:00:00Z',
                },
              ],
              'user_badges': [
                {
                  'id': 88,
                  'badge': _sampleBadgeJson(),
                  'challenge': {
                    'id': 1,
                    'title': '7 Hari Tanpa Plastik',
                    'slug': 'tanpa-plastik-7-hari',
                  },
                  'awarded_at': '2026-12-07T10:00:00Z',
                  'is_featured': true,
                },
              ],
            });
          }
          return _json({'detail': 'ok'});
        }),
      );

      final history = await api.getHistory(tab: 'completed', token: 'tok-1');
      expect(requests.first.url.queryParameters, {'tab': 'completed'});
      expect(history.stats.totalJoined, 2);
      expect(history.stats.totalCheckIns, 9);
      expect(history.participations.single.isCompleted, isTrue);
      expect(history.userBadges.single.isFeatured, isTrue);
      expect(history.userBadges.single.challengeTitle, '7 Hari Tanpa Plastik');

      await api.setFeaturedBadge(88, token: 'tok-1');
      expect(jsonDecode(requests.last.body), {'user_badge_id': 88});
    });

    test('getCommunityGoals and getWeather parse payloads', () async {
      late http.Request weatherRequest;
      final api = ChallengesApi(
        clientFactory: () => MockClient((request) async {
          if (request.url.path.endsWith('/community-goals/')) {
            return _json([
              {
                'goal': {
                  'id': 4,
                  'title': '2.000 artikel dibaca bulan ini',
                  'description': 'Baca artikel keberlanjutan bersama.',
                  'goal_type': 'articles_read',
                  'target': 2000,
                },
                'current': 850,
                'target': 2000,
                'percent': 42,
                'reached': false,
                'mine': 5,
                'unit': 'artikel',
                'days_left': 12,
                'action_label': 'Baca artikel',
              },
            ]);
          }
          weatherRequest = request;
          return _json({
            'temperature': 30,
            'condition': 'Cerah',
            'icon': 'sun',
            'is_outdoor_friendly': true,
            'suggestion': 'Langit cerah! Cocok bersepeda.',
            'location_label': 'Lokasimu',
            'is_custom_location': true,
            'latitude': -6.364,
            'longitude': 106.828,
            'is_fallback': false,
          });
        }),
      );

      final goals = await api.getCommunityGoals(token: 'tok-1');
      expect(goals.single.title, '2.000 artikel dibaca bulan ini');
      expect(goals.single.mine, 5);
      expect(goals.single.percent, 42);

      final weather = await api.getWeather(lat: -6.364, lon: 106.828);
      expect(weatherRequest.url.queryParameters, {
        'lat': '-6.364',
        'lon': '106.828',
      });
      expect(weather.temperature, 30);
      expect(weather.isOutdoorFriendly, isTrue);
      expect(weather.isCustomLocation, isTrue);
    });

    test('maps 401, 400 validation errors, offline, and bad JSON', () async {
      final unauthorizedApi = ChallengesApi(
        clientFactory: () =>
            MockClient((_) async => _json({'detail': 'Token invalid.'}, 401)),
      );
      await expectLater(
        unauthorizedApi.joinChallenge('demo', token: 'bad'),
        throwsA(
          isA<ChallengesException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.message, 'message', 'Token invalid.'),
        ),
      );

      final validationApi = ChallengesApi(
        clientFactory: () => MockClient(
          (_) async => _json({
            'notes': ['Catatan terlalu panjang.'],
          }, 400),
        ),
      );
      await expectLater(
        validationApi.submitCheckIn('demo', notes: 'x', token: 'tok'),
        throwsA(
          isA<ChallengesException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.fieldErrors['notes'],
                'notes error',
                'Catatan terlalu panjang.',
              ),
        ),
      );

      final offlineApi = ChallengesApi(
        clientFactory: () =>
            MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        offlineApi.listChallenges(),
        throwsA(
          isA<ChallengesException>()
              .having((e) => e.statusCode, 'statusCode', isNull)
              .having((e) => e.message, 'message', contains('terhubung')),
        ),
      );

      final badJsonApi = ChallengesApi(
        clientFactory: () =>
            MockClient((_) async => http.Response('<html>error</html>', 200)),
      );
      await expectLater(
        badJsonApi.listChallenges(),
        throwsA(
          isA<ChallengesException>().having(
            (e) => e.message,
            'message',
            contains('tidak dikenali'),
          ),
        ),
      );
    });
  });
}
