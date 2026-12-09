import 'challenge.dart';
import 'challenge_badge.dart';

/// Aggregate counters shown at the top of the "Challenge Saya" screen.
class ChallengeHistoryStats {
  final int totalJoined;
  final int totalOngoing;
  final int totalCompleted;
  final int totalCheckIns;

  const ChallengeHistoryStats({
    this.totalJoined = 0,
    this.totalOngoing = 0,
    this.totalCompleted = 0,
    this.totalCheckIns = 0,
  });

  factory ChallengeHistoryStats.fromJson(Map<String, dynamic> json) {
    final totalJoined = _parseInt(json['total_joined']);
    final totalCompleted = _parseInt(json['total_completed']);
    final totalOngoing = json['total_ongoing'] != null
        ? _parseInt(json['total_ongoing'])
        : (totalJoined - totalCompleted).clamp(0, totalJoined);
    return ChallengeHistoryStats(
      totalJoined: totalJoined,
      totalOngoing: totalOngoing,
      totalCompleted: totalCompleted,
      totalCheckIns: _parseInt(json['total_checkins']),
    );
  }
}

/// One joined challenge entry inside a user's challenge history.
class ChallengeParticipationItem {
  final int id;
  final Challenge challenge;
  final ChallengeProgressSummary progress;
  final DateTime? joinedAt;
  final DateTime? completedAt;

  const ChallengeParticipationItem({
    required this.id,
    required this.challenge,
    required this.progress,
    this.joinedAt,
    this.completedAt,
  });

  bool get isCompleted => completedAt != null || progress.completed;

  factory ChallengeParticipationItem.fromJson(Map<String, dynamic> json) {
    final challengeJson = json['challenge'];
    if (challengeJson is! Map<String, dynamic>) {
      throw const FormatException('Missing challenge in participation item');
    }
    final challenge = Challenge.fromJson(challengeJson);

    final progressJson = json['progress'];
    final progress = progressJson is Map<String, dynamic>
        ? ChallengeProgressSummary.fromJson(
            progressJson,
            fallbackGoalType: challenge.goalType,
          )
        : ChallengeProgressSummary(
            current: _parseInt(json['days_completed']),
            target: challenge.target,
            remaining: (challenge.target - _parseInt(json['days_completed']))
                .clamp(0, challenge.target),
            percent: _parseInt(json['progress_percentage']).clamp(0, 100),
            reached: json['is_completed'] == true,
            completed: json['is_completed'] == true,
            unit: challenge.goalType.unit,
            isMoney: challenge.goalType.isMoney,
          );

    return ChallengeParticipationItem(
      id: _parseInt(json['id']),
      challenge: challenge,
      progress: progress,
      joinedAt: DateTime.tryParse(
        (json['joined_at'] ?? json['created_at'] ?? '').toString(),
      ),
      completedAt: DateTime.tryParse((json['completed_at'] ?? '').toString()),
    );
  }
}

/// Full payload for `/api/v1/challenges/history/`.
class ChallengeHistory {
  final ChallengeHistoryStats stats;
  final List<ChallengeParticipationItem> participations;
  final List<UserBadge> userBadges;

  const ChallengeHistory({
    required this.stats,
    required this.participations,
    required this.userBadges,
  });

  factory ChallengeHistory.fromJson(Map<String, dynamic> json) {
    final statsSource = json['stats'] is Map<String, dynamic>
        ? json['stats'] as Map<String, dynamic>
        : json;

    final rawParticipations = json['participations'];
    final participations = <ChallengeParticipationItem>[];
    if (rawParticipations is List) {
      for (final item in rawParticipations) {
        if (item is Map<String, dynamic>) {
          participations.add(ChallengeParticipationItem.fromJson(item));
        }
      }
    }

    final rawBadges = json['user_badges'];
    final badges = <UserBadge>[];
    if (rawBadges is List) {
      for (final item in rawBadges) {
        if (item is Map<String, dynamic>) {
          badges.add(UserBadge.fromJson(item));
        }
      }
    }

    return ChallengeHistory(
      stats: ChallengeHistoryStats.fromJson(statsSource),
      participations: participations,
      userBadges: badges,
    );
  }
}

int _parseInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
