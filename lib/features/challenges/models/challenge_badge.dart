/// Color tone choices mirroring `apps.challenges.models.Badge.Tone`.
enum BadgeTone {
  primary('primary'),
  secondary('secondary'),
  tertiary('tertiary'),
  gold('gold');

  final String apiValue;

  const BadgeTone(this.apiValue);

  static BadgeTone fromApi(String? value) {
    return BadgeTone.values.firstWhere(
      (tone) => tone.apiValue == value,
      orElse: () => BadgeTone.primary,
    );
  }
}

/// Reward badge attached to one or more challenges.
class ChallengeBadge {
  final int id;
  final String name;
  final String slug;
  final String description;
  final String icon;
  final BadgeTone tone;

  const ChallengeBadge({
    required this.id,
    required this.name,
    required this.slug,
    this.description = '',
    this.icon = 'award',
    this.tone = BadgeTone.primary,
  });

  factory ChallengeBadge.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    final name = (json['name'] ?? '').toString();
    if (id == null || name.isEmpty) {
      throw const FormatException('Incomplete badge payload');
    }
    return ChallengeBadge(
      id: id,
      name: name,
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      icon: (json['icon'] ?? 'award').toString(),
      tone: BadgeTone.fromApi(json['tone']?.toString()),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slug': slug,
    'description': description,
    'icon': icon,
    'tone': tone.apiValue,
  };
}

/// Badge awarded to a user after completing a challenge.
class UserBadge {
  final int id;
  final ChallengeBadge badge;
  final int? challengeId;
  final String? challengeTitle;
  final String? challengeSlug;
  final DateTime? awardedAt;
  final bool isFeatured;

  const UserBadge({
    required this.id,
    required this.badge,
    this.challengeId,
    this.challengeTitle,
    this.challengeSlug,
    this.awardedAt,
    this.isFeatured = false,
  });

  factory UserBadge.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    final badgeJson = json['badge'];
    if (id == null || badgeJson is! Map<String, dynamic>) {
      throw const FormatException('Incomplete user badge payload');
    }

    int? challengeId = _readInt(json['challenge_id']);
    String? challengeTitle = _nonEmptyString(json['challenge_title']);
    String? challengeSlug = _nonEmptyString(json['challenge_slug']);

    final challengeJson = json['challenge'];
    if (challengeJson is Map<String, dynamic>) {
      challengeId ??= _readInt(challengeJson['id']);
      challengeTitle ??= _nonEmptyString(challengeJson['title']);
      challengeSlug ??= _nonEmptyString(challengeJson['slug']);
    }

    return UserBadge(
      id: id,
      badge: ChallengeBadge.fromJson(badgeJson),
      challengeId: challengeId,
      challengeTitle: challengeTitle,
      challengeSlug: challengeSlug,
      awardedAt: DateTime.tryParse((json['awarded_at'] ?? '').toString()),
      isFeatured: json['is_featured'] == true,
    );
  }

  UserBadge copyWith({bool? isFeatured}) {
    return UserBadge(
      id: id,
      badge: badge,
      challengeId: challengeId,
      challengeTitle: challengeTitle,
      challengeSlug: challengeSlug,
      awardedAt: awardedAt,
      isFeatured: isFeatured ?? this.isFeatured,
    );
  }
}

int? _readInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _nonEmptyString(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
