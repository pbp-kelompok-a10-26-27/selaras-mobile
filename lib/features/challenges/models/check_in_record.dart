import 'challenge_badge.dart';

/// Daily check-in streak counters for a participation.
class StreakInfo {
  final int current;
  final int best;

  const StreakInfo({this.current = 0, this.best = 0});

  factory StreakInfo.fromJson(Map<String, dynamic> json) {
    return StreakInfo(
      current: _parseInt(json['current'] ?? json['streak']),
      best: _parseInt(json['best'] ?? json['best_streak']),
    );
  }
}

/// One daily check-in log recorded by a participant.
class CheckInRecord {
  final int id;
  final DateTime progressDate;
  final String notes;
  final bool isCompleted;

  const CheckInRecord({
    required this.id,
    required this.progressDate,
    this.notes = '',
    this.isCompleted = true,
  });

  factory CheckInRecord.fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse((json['progress_date'] ?? '').toString());
    if (date == null) {
      throw const FormatException('Missing progress_date in check-in record');
    }
    return CheckInRecord(
      id: _parseInt(json['id']),
      progressDate: date,
      notes: (json['notes'] ?? '').toString(),
      isCompleted: json['is_completed'] != false,
    );
  }
}

/// One row on a challenge's participant leaderboard.
class LeaderboardEntry {
  final int rank;
  final String userId;
  final String username;
  final String displayName;
  final String avatarUrl;
  final ChallengeBadge? featuredBadge;
  final int value;
  final int percent;
  final bool completed;
  final bool isMe;

  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    this.displayName = '',
    this.avatarUrl = '',
    this.featuredBadge,
    required this.value,
    required this.percent,
    this.completed = false,
    this.isMe = false,
  });

  String get name => displayName.isNotEmpty ? displayName : username;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    String userId = (json['user_id'] ?? '').toString();
    String username = (json['username'] ?? '').toString();
    String displayName = (json['display_name'] ?? '').toString();
    String avatarUrl = (json['avatar_url'] ?? '').toString();
    Object? badgeRaw = json['featured_badge'];

    if (userJson is Map<String, dynamic>) {
      userId = (userJson['id'] ?? userId).toString();
      username = (userJson['username'] ?? username).toString();
      displayName = (userJson['display_name'] ?? displayName).toString();
      avatarUrl = (userJson['avatar_url'] ?? avatarUrl).toString();
      badgeRaw ??= userJson['featured_badge'];
    } else if (userJson is String && username.isEmpty) {
      username = userJson;
    }

    ChallengeBadge? featuredBadge;
    if (badgeRaw is Map<String, dynamic>) {
      try {
        featuredBadge = ChallengeBadge.fromJson(badgeRaw);
      } on FormatException {
        featuredBadge = null;
      }
    }

    return LeaderboardEntry(
      rank: _parseInt(json['rank']),
      userId: userId,
      username: username,
      displayName: displayName,
      avatarUrl: avatarUrl,
      featuredBadge: featuredBadge,
      value: _parseInt(json['value']),
      percent: _parseInt(json['percent']).clamp(0, 100),
      completed: json['completed'] == true,
      isMe: json['is_me'] == true,
    );
  }
}

int _parseInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
