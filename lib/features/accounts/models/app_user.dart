/// The signed-in user, as returned by `/api/v1/accounts/me/`.
class AppUser {
  final String id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String displayName;
  final String bio;
  final String avatarUrl;
  final String role;
  final DateTime? dateJoined;

  /// Optional answers from the personalisation steps; empty when not given.
  final String gender;
  final String ageGroup;
  final String profession;
  final List<String> interests;

  /// Whether the personalisation steps were finished or skipped.
  final bool personalized;

  const AppUser({
    required this.id,
    required this.username,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.displayName = '',
    this.bio = '',
    this.avatarUrl = '',
    this.role = 'user',
    this.dateJoined,
    this.gender = '',
    this.ageGroup = '',
    this.profession = '',
    this.interests = const [],
    this.personalized = false,
  });

  bool get isAdmin => role == 'admin';

  /// Display name, or the username when no name is set.
  String get name => displayName.isNotEmpty ? displayName : username;

  /// Throws [FormatException] when the id or username is missing.
  factory AppUser.fromJson(Map<String, dynamic> json) {
    String text(String key) => json[key]?.toString() ?? '';

    final id = text('id');
    final username = text('username');
    if (id.isEmpty || username.isEmpty) {
      throw const FormatException('Incomplete user payload');
    }
    return AppUser(
      id: id,
      username: username,
      email: text('email'),
      firstName: text('first_name'),
      lastName: text('last_name'),
      displayName: text('display_name'),
      bio: text('bio'),
      avatarUrl: text('avatar_url'),
      role: text('role'),
      dateJoined: DateTime.tryParse(text('date_joined')),
      gender: text('gender'),
      ageGroup: text('age_group'),
      profession: text('profession'),
      interests: [
        for (final slug in json['interests'] as List<dynamic>? ?? const [])
          slug.toString(),
      ],
      personalized: json['personalized'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'display_name': displayName,
    'bio': bio,
    'avatar_url': avatarUrl,
    'role': role,
    'date_joined': dateJoined?.toIso8601String(),
    'gender': gender,
    'age_group': ageGroup,
    'profession': profession,
    'interests': interests,
    'personalized': personalized,
  };
}
