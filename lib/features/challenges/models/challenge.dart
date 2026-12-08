import 'challenge_badge.dart';
import 'check_in_record.dart';

/// Goal types mirroring `apps.challenges.models.Challenge.GoalType`.
enum ChallengeGoalType {
  checkIn(
    apiValue: 'check_in',
    label: 'Check-in harian',
    unit: 'check-in',
    iconName: 'calendar-check',
  ),
  articlesRead(
    apiValue: 'articles_read',
    label: 'Artikel dibaca',
    unit: 'artikel',
    iconName: 'book-open',
  ),
  donationAmount(
    apiValue: 'donation_amount',
    label: 'Jumlah donasi (Rp)',
    unit: 'rupiah',
    iconName: 'hand-heart',
  ),
  postsCreated(
    apiValue: 'posts_created',
    label: 'Cerita dibagikan',
    unit: 'postingan',
    iconName: 'image-plus',
  ),
  likesReceived(
    apiValue: 'likes_received',
    label: 'Suka diterima',
    unit: 'suka',
    iconName: 'heart',
  ),
  commentsWritten(
    apiValue: 'comments_written',
    label: 'Komentar ditulis',
    unit: 'komentar',
    iconName: 'message-circle',
  );

  final String apiValue;
  final String label;
  final String unit;
  final String iconName;

  const ChallengeGoalType({
    required this.apiValue,
    required this.label,
    required this.unit,
    required this.iconName,
  });

  /// True when progress is tracked automatically from other SELARAS modules.
  bool get isTracked => this != ChallengeGoalType.checkIn;

  /// True when numeric progress represents Indonesian Rupiah.
  bool get isMoney => this == ChallengeGoalType.donationAmount;

  static ChallengeGoalType fromApi(String? value) {
    return ChallengeGoalType.values.firstWhere(
      (type) => type.apiValue == value,
      orElse: () => ChallengeGoalType.checkIn,
    );
  }
}

/// Lifecycle status computed by the backend from publish flag and date range.
enum ChallengeStatus {
  draft('draft', 'Draf'),
  upcoming('upcoming', 'Segera'),
  active('active', 'Berjalan'),
  ended('ended', 'Selesai');

  final String apiValue;
  final String label;

  const ChallengeStatus(this.apiValue, this.label);

  static ChallengeStatus fromApi(String? value) {
    return ChallengeStatus.values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () => ChallengeStatus.active,
    );
  }
}

/// A sustainable living challenge returned by `/api/v1/challenges/`.
class Challenge {
  final int id;
  final String title;
  final String slug;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final ChallengeGoalType goalType;
  final int? goalTarget;
  final ChallengeBadge? badge;
  final ChallengeStatus status;
  final int durationDays;
  final int participantsCount;
  final bool isJoined;

  const Challenge({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.startDate,
    required this.endDate,
    this.goalType = ChallengeGoalType.checkIn,
    this.goalTarget,
    this.badge,
    this.status = ChallengeStatus.active,
    required this.durationDays,
    this.participantsCount = 0,
    this.isJoined = false,
  });

  bool get isTracked => goalType.isTracked;
  bool get isActive => status == ChallengeStatus.active;
  bool get isUpcoming => status == ChallengeStatus.upcoming;
  bool get isEnded => status == ChallengeStatus.ended;

  /// Effective numeric target (mirrors `Challenge.target` in Django).
  int get target {
    if (!isTracked) return durationDays;
    final raw = goalTarget ?? 1;
    return raw > 0 ? raw : 1;
  }

  factory Challenge.fromJson(Map<String, dynamic> json) {
    final id = _nullableInt(json['id']);
    final title = (json['title'] ?? '').toString();
    final slug = (json['slug'] ?? '').toString();
    final startDate = DateTime.tryParse((json['start_date'] ?? '').toString());
    final endDate = DateTime.tryParse((json['end_date'] ?? '').toString());

    if (id == null ||
        title.isEmpty ||
        slug.isEmpty ||
        startDate == null ||
        endDate == null) {
      throw const FormatException('Incomplete challenge payload');
    }

    final computedDays = endDate.difference(startDate).inDays + 1;
    final durationDays =
        _nullableInt(json['duration_days']) ??
        (computedDays > 0 ? computedDays : 1);

    ChallengeBadge? badge;
    final badgeJson = json['badge'];
    if (badgeJson is Map<String, dynamic>) {
      badge = ChallengeBadge.fromJson(badgeJson);
    }

    return Challenge(
      id: id,
      title: title,
      slug: slug,
      description: (json['description'] ?? '').toString(),
      startDate: startDate,
      endDate: endDate,
      goalType: ChallengeGoalType.fromApi(json['goal_type']?.toString()),
      goalTarget: _nullableInt(json['goal_target']),
      badge: badge,
      status: ChallengeStatus.fromApi(json['status']?.toString()),
      durationDays: durationDays > 0 ? durationDays : 1,
      participantsCount: _nullableInt(json['participants_count']) ?? 0,
      isJoined: json['is_joined'] == true,
    );
  }
}

/// Progress snapshot for a user's participation in a challenge.
class ChallengeProgressSummary {
  final int current;
  final int target;
  final int remaining;
  final int percent;
  final bool reached;
  final bool completed;
  final String unit;
  final bool isMoney;
  final String actionLabel;

  const ChallengeProgressSummary({
    required this.current,
    required this.target,
    required this.remaining,
    required this.percent,
    required this.reached,
    required this.completed,
    required this.unit,
    this.isMoney = false,
    this.actionLabel = '',
  });

  factory ChallengeProgressSummary.fromJson(
    Map<String, dynamic> json, {
    ChallengeGoalType? fallbackGoalType,
  }) {
    final current = _nullableInt(json['current']) ?? 0;
    final rawTarget = _nullableInt(json['target']) ?? 1;
    final target = rawTarget > 0 ? rawTarget : 1;
    final remaining =
        _nullableInt(json['remaining']) ??
        (target > current ? target - current : 0);
    final computedPercent = ((current * 100) ~/ target).clamp(0, 100);
    final percent = (_nullableInt(json['percent']) ?? computedPercent).clamp(
      0,
      100,
    );
    final reached = json['reached'] is bool
        ? json['reached'] as bool
        : current >= target;
    final completed = json['completed'] is bool
        ? json['completed'] as bool
        : reached;
    final goalType = json['goal_type'] != null
        ? ChallengeGoalType.fromApi(json['goal_type']?.toString())
        : (fallbackGoalType ?? ChallengeGoalType.checkIn);

    return ChallengeProgressSummary(
      current: current,
      target: target,
      remaining: remaining < 0 ? 0 : remaining,
      percent: percent,
      reached: reached,
      completed: completed,
      unit: (json['unit'] ?? goalType.unit).toString(),
      isMoney: json['is_money'] is bool
          ? json['is_money'] as bool
          : goalType.isMoney,
      actionLabel: (json['action_label'] ?? '').toString(),
    );
  }
}

/// A user's enrollment in a challenge.
class ChallengeParticipation {
  final int id;
  final DateTime? joinedAt;
  final DateTime? completedAt;

  const ChallengeParticipation({
    required this.id,
    this.joinedAt,
    this.completedAt,
  });

  bool get isCompleted => completedAt != null;

  factory ChallengeParticipation.fromJson(Map<String, dynamic> json) {
    return ChallengeParticipation(
      id: _nullableInt(json['id']) ?? 0,
      joinedAt: DateTime.tryParse(
        (json['joined_at'] ?? json['created_at'] ?? '').toString(),
      ),
      completedAt: DateTime.tryParse((json['completed_at'] ?? '').toString()),
    );
  }
}

/// Full detail payload for `/api/v1/challenges/<slug>/`.
class ChallengeDetail {
  final Challenge challenge;
  final ChallengeParticipation? participation;
  final ChallengeProgressSummary? progress;
  final StreakInfo streak;
  final bool alreadyCheckedInToday;
  final List<CheckInRecord> progressRecords;
  final bool earnedBadge;
  final List<LeaderboardEntry> leaderboard;
  final LeaderboardEntry? myRank;
  final int rankedTotal;

  const ChallengeDetail({
    required this.challenge,
    this.participation,
    this.progress,
    this.streak = const StreakInfo(),
    this.alreadyCheckedInToday = false,
    this.progressRecords = const [],
    this.earnedBadge = false,
    this.leaderboard = const [],
    this.myRank,
    this.rankedTotal = 0,
  });

  bool get isJoined => participation != null || challenge.isJoined;

  /// Returns today's check-in record if present in [progressRecords].
  CheckInRecord? todayRecord([DateTime? now]) {
    final reference = now ?? DateTime.now();
    for (final record in progressRecords) {
      if (record.progressDate.year == reference.year &&
          record.progressDate.month == reference.month &&
          record.progressDate.day == reference.day) {
        return record;
      }
    }
    return null;
  }

  factory ChallengeDetail.fromJson(Map<String, dynamic> json) {
    // Support both nested `{ "challenge": {...} }` and flat detail serializers.
    final challengeJson = json['challenge'] is Map<String, dynamic>
        ? json['challenge'] as Map<String, dynamic>
        : json;
    final challenge = Challenge.fromJson(challengeJson);

    ChallengeParticipation? participation;
    final participationJson = json['participation'];
    if (participationJson is Map<String, dynamic>) {
      participation = ChallengeParticipation.fromJson(participationJson);
    }

    ChallengeProgressSummary? progress;
    final progressJson = json['progress'];
    if (progressJson is Map<String, dynamic>) {
      progress = ChallengeProgressSummary.fromJson(
        progressJson,
        fallbackGoalType: challenge.goalType,
      );
    }

    StreakInfo streak;
    final streakJson = json['streak'];
    if (streakJson is Map<String, dynamic>) {
      streak = StreakInfo.fromJson(streakJson);
    } else {
      streak = StreakInfo(
        current: _nullableInt(json['streak']) ?? 0,
        best: _nullableInt(json['best_streak']) ?? 0,
      );
    }

    final rawRecords = json['progress_records'];
    final records = <CheckInRecord>[];
    if (rawRecords is List) {
      for (final item in rawRecords) {
        if (item is Map<String, dynamic>) {
          records.add(CheckInRecord.fromJson(item));
        }
      }
    }

    final rawRanking = json['leaderboard'] ?? json['ranking'];
    final leaderboard = <LeaderboardEntry>[];
    if (rawRanking is List) {
      for (final item in rawRanking) {
        if (item is Map<String, dynamic>) {
          leaderboard.add(LeaderboardEntry.fromJson(item));
        }
      }
    }

    LeaderboardEntry? myRank;
    final myRankJson = json['my_rank'];
    if (myRankJson is Map<String, dynamic>) {
      myRank = LeaderboardEntry.fromJson(myRankJson);
    }

    return ChallengeDetail(
      challenge: challenge,
      participation: participation,
      progress: progress,
      streak: streak,
      alreadyCheckedInToday: json['already_checked_in_today'] == true,
      progressRecords: records,
      earnedBadge: json['earned_badge'] == true,
      leaderboard: leaderboard,
      myRank: myRank,
      rankedTotal: _nullableInt(json['ranked_total']) ?? leaderboard.length,
    );
  }
}

/// Response returned after recording or updating today's check-in.
class CheckInSubmissionResult {
  final CheckInRecord? record;
  final ChallengeProgressSummary? progress;
  final StreakInfo? streak;
  final bool completed;
  final ChallengeBadge? newlyEarnedBadge;
  final String message;

  const CheckInSubmissionResult({
    this.record,
    this.progress,
    this.streak,
    this.completed = false,
    this.newlyEarnedBadge,
    this.message = '',
  });

  factory CheckInSubmissionResult.fromJson(Map<String, dynamic> json) {
    CheckInRecord? record;
    final recordJson = json['record'];
    if (recordJson is Map<String, dynamic>) {
      record = CheckInRecord.fromJson(recordJson);
    }

    ChallengeProgressSummary? progress;
    final progressJson = json['progress'];
    if (progressJson is Map<String, dynamic>) {
      progress = ChallengeProgressSummary.fromJson(progressJson);
    }

    StreakInfo? streak;
    if (json['streak'] is Map<String, dynamic>) {
      streak = StreakInfo.fromJson(json['streak'] as Map<String, dynamic>);
    } else if (json['streak'] != null || json['best_streak'] != null) {
      streak = StreakInfo(
        current: _nullableInt(json['streak']) ?? 0,
        best: _nullableInt(json['best_streak']) ?? 0,
      );
    }

    ChallengeBadge? badge;
    final badgeJson = json['newly_earned_badge'] ?? json['badge'];
    if (badgeJson is Map<String, dynamic>) {
      badge = ChallengeBadge.fromJson(badgeJson);
    }

    return CheckInSubmissionResult(
      record: record,
      progress: progress,
      streak: streak,
      completed: json['completed'] == true || (progress?.completed ?? false),
      newlyEarnedBadge: badge,
      message: (json['message'] ?? json['detail'] ?? '').toString(),
    );
  }
}

int? _nullableInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}
