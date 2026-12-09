/// `/api/v1/dashboard/search/`: what matched a title, to open straight away.
library;

typedef Json = Map<String, dynamic>;

class FoundArticle {
  final String slug;
  final String title;
  final String category;

  FoundArticle.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      category = json['category'] as String;
}

class FoundChallenge {
  final String slug;
  final String title;
  final int daysLeft;

  FoundChallenge.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      daysLeft = json['days_left'] as int;
}

class SearchResults {
  final List<FoundArticle> articles;
  final List<FoundChallenge> challenges;

  const SearchResults({this.articles = const [], this.challenges = const []});

  /// Throws a [TypeError] for a payload of the wrong shape.
  SearchResults.fromJson(Json json)
    : articles = [
        for (final item in json['articles'] as List<dynamic>)
          FoundArticle.fromJson(item as Json),
      ],
      challenges = [
        for (final item in json['challenges'] as List<dynamic>)
          FoundChallenge.fromJson(item as Json),
      ];

  bool get isEmpty => articles.isEmpty && challenges.isEmpty;
}
