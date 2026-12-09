/// One thing still missing (or done) in the profile.
class CompletionStep {
  /// API field name, e.g. `first_name`.
  final String field;
  final String label;
  final bool done;

  const CompletionStep({
    required this.field,
    required this.label,
    required this.done,
  });

  factory CompletionStep.fromJson(Map<String, dynamic> json) => CompletionStep(
    field: json['field'] as String,
    label: json['label'] as String,
    done: json['done'] as bool,
  );
}

/// A headline number about the user's help desk tickets.
class ProfileStat {
  final String label;
  final int value;

  /// Lucide icon name chosen by the server.
  final String icon;
  final String hint;

  const ProfileStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.hint,
  });

  factory ProfileStat.fromJson(Map<String, dynamic> json) => ProfileStat(
    label: json['label'] as String,
    value: json['value'] as int,
    icon: json['icon'] as String,
    hint: json['hint'] as String,
  );
}

/// What the user has done across SELARAS.
class Impact {
  final int articlesRead;
  final int articlesPublished;
  final int challengesJoined;
  final int challengesCompleted;
  final int longestStreak;
  final int badges;
  final int posts;
  final int encouragements;
  final int likesReceived;
  final int campaignsSupported;

  const Impact({
    required this.articlesRead,
    required this.articlesPublished,
    required this.challengesJoined,
    required this.challengesCompleted,
    required this.longestStreak,
    required this.badges,
    required this.posts,
    required this.encouragements,
    required this.likesReceived,
    required this.campaignsSupported,
  });

  factory Impact.fromJson(Map<String, dynamic> json) => Impact(
    articlesRead: json['articles_read'] as int,
    articlesPublished: json['articles_published'] as int,
    challengesJoined: json['challenges_joined'] as int,
    challengesCompleted: json['challenges_completed'] as int,
    longestStreak: json['longest_streak'] as int,
    badges: json['badges'] as int,
    posts: json['posts'] as int,
    encouragements: json['encouragements'] as int,
    likesReceived: json['likes_received'] as int,
    campaignsSupported: json['campaigns_supported'] as int,
  );
}

/// `/api/v1/accounts/me/summary/`.
class ProfileSummary {
  final int percent;
  final List<CompletionStep> steps;
  final List<ProfileStat> stats;
  final Impact impact;

  const ProfileSummary({
    required this.percent,
    required this.steps,
    required this.stats,
    required this.impact,
  });

  /// The first thing still to fill in, if any.
  CompletionStep? get nextStep {
    for (final step in steps) {
      if (!step.done) return step;
    }
    return null;
  }

  factory ProfileSummary.fromJson(Map<String, dynamic> json) {
    final completion = json['completion'] as Map<String, dynamic>;
    return ProfileSummary(
      percent: completion['percent'] as int,
      steps: [
        for (final step in completion['steps'] as List)
          CompletionStep.fromJson(step as Map<String, dynamic>),
      ],
      stats: [
        for (final stat in json['stats'] as List)
          ProfileStat.fromJson(stat as Map<String, dynamic>),
      ],
      impact: Impact.fromJson(json['impact'] as Map<String, dynamic>),
    );
  }
}
