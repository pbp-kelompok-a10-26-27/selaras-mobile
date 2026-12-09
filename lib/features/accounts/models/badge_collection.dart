/// How a badge looks and what it is for.
class BadgeInfo {
  final String name;
  final String description;

  /// Lucide icon name, e.g. `sprout`.
  final String icon;

  /// `primary`, `secondary`, `tertiary` or `gold`.
  final String tone;

  const BadgeInfo({
    required this.name,
    required this.description,
    required this.icon,
    required this.tone,
  });

  factory BadgeInfo.fromJson(Map<String, dynamic> json) => BadgeInfo(
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    icon: json['icon'] as String,
    tone: json['tone'] as String,
  );
}

/// A badge the user has.
class EarnedBadge {
  /// The user's own badge record; this is what gets featured.
  final int id;
  final BadgeInfo badge;
  final String? challengeTitle;
  final DateTime? awardedAt;

  const EarnedBadge({
    required this.id,
    required this.badge,
    this.challengeTitle,
    this.awardedAt,
  });

  factory EarnedBadge.fromJson(Map<String, dynamic> json) => EarnedBadge(
    id: json['id'] as int,
    badge: BadgeInfo.fromJson(json['badge'] as Map<String, dynamic>),
    challengeTitle:
        (json['challenge'] as Map<String, dynamic>?)?['title'] as String?,
    awardedAt: DateTime.tryParse(json['awarded_at'] as String? ?? ''),
  );
}

/// A badge still to unlock, and where to get it.
class LockedBadge {
  final BadgeInfo badge;
  final List<String> challengeTitles;

  const LockedBadge({required this.badge, required this.challengeTitles});

  factory LockedBadge.fromJson(Map<String, dynamic> json) => LockedBadge(
    badge: BadgeInfo.fromJson(json),
    challengeTitles: [
      for (final challenge in json['challenges'] as List)
        (challenge as Map<String, dynamic>)['title'] as String,
    ],
  );
}

/// `/api/v1/accounts/me/badges/`.
class BadgeCollection {
  final List<EarnedBadge> earned;
  final List<LockedBadge> locked;

  /// The earned badge shown beside the user's name.
  final int? featuredId;
  final int total;

  const BadgeCollection({
    required this.earned,
    required this.locked,
    required this.featuredId,
    required this.total,
  });

  EarnedBadge? get featured {
    for (final item in earned) {
      if (item.id == featuredId) return item;
    }
    return null;
  }

  BadgeCollection withFeatured(int? id) => BadgeCollection(
    earned: earned,
    locked: locked,
    featuredId: id,
    total: total,
  );

  factory BadgeCollection.fromJson(Map<String, dynamic> json) =>
      BadgeCollection(
        earned: [
          for (final item in json['earned'] as List)
            EarnedBadge.fromJson(item as Map<String, dynamic>),
        ],
        locked: [
          for (final item in json['locked'] as List)
            LockedBadge.fromJson(item as Map<String, dynamic>),
        ],
        featuredId: json['featured'] as int?,
        total: json['total'] as int,
      );
}
