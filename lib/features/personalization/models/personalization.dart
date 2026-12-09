import '../../accounts/models/app_user.dart';
import '../../../core/utils/text.dart';

/// One answer to pick from, e.g. `college` shown as "Mahasiswa".
class Choice {
  final String value;
  final String label;

  const Choice(this.value, this.label);
}

class Interest {
  final String slug;
  final String name;

  const Interest(this.slug, this.name);
}

/// What the personalisation steps offer, from
/// `/api/v1/accounts/personalization/options/`.
class PersonalizationOptions {
  final List<Choice> genders;
  final List<Choice> ageGroups;
  final List<Choice> professions;
  final List<Interest> interests;

  const PersonalizationOptions({
    required this.genders,
    required this.ageGroups,
    required this.professions,
    required this.interests,
  });

  /// Throws a [TypeError] for a payload of the wrong shape.
  factory PersonalizationOptions.fromJson(Map<String, dynamic> json) {
    List<Choice> choices(Object? items) => [
      for (final item in items as List<dynamic>)
        Choice(
          (item as Map<String, dynamic>)['value'] as String,
          item['label'] as String,
        ),
    ];

    return PersonalizationOptions(
      genders: choices(json['genders']),
      ageGroups: choices(json['age_groups']),
      professions: choices(json['professions']),
      interests: [
        for (final item in json['interests'] as List<dynamic>)
          Interest(
            (item as Map<String, dynamic>)['slug'] as String,
            titleCase(item['name'] as String),
          ),
      ],
    );
  }

  /// The label of [value] in [choices]; `null` when nothing is chosen.
  String? labelOf(List<Choice> choices, String value) {
    for (final choice in choices) {
      if (choice.value == value) return choice.label;
    }
    return null;
  }
}

/// What the user picked so far. An empty value means not answered.
class PersonalizationAnswers {
  final String gender;
  final String ageGroup;
  final String profession;
  final Set<String> interests;

  const PersonalizationAnswers({
    this.gender = '',
    this.ageGroup = '',
    this.profession = '',
    this.interests = const {},
  });

  factory PersonalizationAnswers.fromUser(AppUser user) =>
      PersonalizationAnswers(
        gender: user.gender,
        ageGroup: user.ageGroup,
        profession: user.profession,
        interests: user.interests.toSet(),
      );

  PersonalizationAnswers copyWith({
    String? gender,
    String? ageGroup,
    String? profession,
    Set<String>? interests,
  }) => PersonalizationAnswers(
    gender: gender ?? this.gender,
    ageGroup: ageGroup ?? this.ageGroup,
    profession: profession ?? this.profession,
    interests: interests ?? this.interests,
  );

  /// Only the answered fields, as the API takes them.
  Map<String, Object> toJson() => {
    if (gender.isNotEmpty) 'gender': gender,
    if (ageGroup.isNotEmpty) 'age_group': ageGroup,
    if (profession.isNotEmpty) 'profession': profession,
    if (interests.isNotEmpty) 'interests': interests.toList(),
  };
}
