/// `/api/v1/dashboard/home/`. Readers throw a [TypeError] for payloads of the
/// wrong shape.
library;

typedef Json = Map<String, dynamic>;

List<T> _list<T>(Object? items, T Function(Json json) read) => [
  for (final item in items as List<dynamic>) read(item as Json),
];

class FeaturedBadge {
  final String name;
  final String icon;
  final String tone;

  FeaturedBadge.fromJson(Json json)
    : name = json['name'] as String,
      icon = json['icon'] as String,
      tone = json['tone'] as String;
}

class HomeProfile {
  /// Percent, 0 to 100.
  final int completion;
  final FeaturedBadge? badge;
  final int articlesRead;
  final int challengesCompleted;
  final int badges;

  HomeProfile.fromJson(Json json)
    : completion = json['completion'] as int,
      badge = json['featured_badge'] == null
          ? null
          : FeaturedBadge.fromJson(json['featured_badge'] as Json),
      articlesRead = (json['impact'] as Json)['articles_read'] as int? ?? 0,
      challengesCompleted =
          (json['impact'] as Json)['challenges_completed'] as int? ?? 0,
      badges = (json['impact'] as Json)['badges'] as int? ?? 0;
}

class JoinedChallenge {
  final String slug;
  final String title;
  final String goalType;
  final num current;
  final num target;
  final int percent;
  final bool completed;
  final String unit;
  final int daysLeft;

  /// `null` for challenges without a daily check-in.
  final bool? checkedInToday;

  JoinedChallenge.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      goalType = json['goal_type'] as String,
      current = num.parse('${json['current']}'),
      target = num.parse('${json['target']}'),
      percent = json['percent'] as int,
      completed = json['completed'] as bool,
      unit = json['unit'] as String,
      daysLeft = json['days_left'] as int,
      checkedInToday = json['checked_in_today'] as bool?;

  bool get needsCheckIn => checkedInToday == false && !completed;
}

class HomeArticle {
  final String slug;
  final String title;
  final String summary;
  final String category;
  final String? imageUrl;
  final int readingMinutes;

  HomeArticle.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      summary = json['summary'] as String? ?? '',
      category = json['category'] as String,
      imageUrl = json['image_url'] as String?,
      readingMinutes = json['reading_minutes'] as int;
}

class HomeCampaign {
  final String slug;
  final String title;
  final String? imageUrl;
  final String target;
  final String collected;
  final int percent;

  HomeCampaign.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      imageUrl = json['image_url'] as String?,
      target = '${json['target_amount']}',
      collected = '${json['collected']}',
      percent = json['percent'] as int;
}

class HomeGoal {
  final int id;
  final String title;
  final num current;
  final num target;
  final int percent;

  /// The signed-in user's share; `null` for guests.
  final num? mine;
  final String unit;
  final bool isMoney;
  final int daysLeft;

  HomeGoal.fromJson(Json json)
    : id = json['id'] as int,
      title = json['title'] as String,
      current = num.parse('${json['current']}'),
      target = num.parse('${json['target']}'),
      percent = json['percent'] as int,
      mine = json['mine'] == null ? null : num.parse('${json['mine']}'),
      unit = json['unit'] as String,
      isMoney = json['is_money'] as bool,
      daysLeft = json['days_left'] as int;
}

class TrendingFeed {
  final String id;
  final String excerpt;
  final String authorName;

  /// Empty when the server does not send them.
  final String authorUsername;
  final String authorAvatarUrl;
  final int likeCount;
  final int commentCount;

  TrendingFeed.fromJson(Json json)
    : id = json['id'] as String,
      excerpt = json['excerpt'] as String,
      authorName = (json['author'] as Json)['name'] as String,
      authorUsername = (json['author'] as Json)['username'] as String? ?? '',
      authorAvatarUrl = (json['author'] as Json)['avatar_url'] as String? ?? '',
      likeCount = json['like_count'] as int,
      commentCount = json['comment_count'] as int;
}

class TrendingArticle {
  final String slug;
  final String title;
  final String category;
  final int reads;

  TrendingArticle.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      category = json['category'] as String,
      reads = json['reads'] as int;
}

class TrendingChallenge {
  final String slug;
  final String title;
  final int participants;
  final int daysLeft;

  TrendingChallenge.fromJson(Json json)
    : slug = json['slug'] as String,
      title = json['title'] as String,
      participants = json['participants'] as int,
      daysLeft = json['days_left'] as int;
}

/// What is popular right now. Missing from older servers, which then simply
/// have nothing trending.
class HomeTrending {
  final List<TrendingFeed> feeds;
  final List<TrendingArticle> articles;
  final List<TrendingChallenge> challenges;
  final List<HomeCampaign> campaigns;

  const HomeTrending.empty()
    : feeds = const [],
      articles = const [],
      challenges = const [],
      campaigns = const [];

  HomeTrending.fromJson(Json json)
    : feeds = _list(json['feeds'], TrendingFeed.fromJson),
      articles = _list(json['articles'], TrendingArticle.fromJson),
      challenges = _list(json['challenges'], TrendingChallenge.fromJson),
      campaigns = _list(json['campaigns'], HomeCampaign.fromJson);

  /// Whether there is anything besides feeds, which are shown on their own.
  bool get hasTabs =>
      articles.isNotEmpty || challenges.isNotEmpty || campaigns.isNotEmpty;

  bool get isEmpty =>
      feeds.isEmpty &&
      articles.isEmpty &&
      challenges.isEmpty &&
      campaigns.isEmpty;
}

class HomeData {
  final HomeProfile? profile;
  final int openTickets;
  final int pendingDonations;
  final List<JoinedChallenge> challenges;
  final List<HomeArticle> recentReads;
  final List<HomeArticle> articles;
  final List<HomeCampaign> campaigns;
  final List<HomeGoal> goals;
  final HomeTrending trending;

  /// Whether [articles] were picked for the user's age and interests.
  final bool personalized;

  HomeData.fromJson(Json json)
    : profile = json['profile'] == null
          ? null
          : HomeProfile.fromJson(json['profile'] as Json),
      openTickets = (json['todo'] as Json?)?['open_tickets'] as int? ?? 0,
      pendingDonations =
          (json['todo'] as Json?)?['pending_donations'] as int? ?? 0,
      challenges = _list(json['challenges'], JoinedChallenge.fromJson),
      recentReads = _list(json['recent_reads'], HomeArticle.fromJson),
      articles = _list(json['articles'], HomeArticle.fromJson),
      campaigns = _list(json['campaigns'], HomeCampaign.fromJson),
      goals = _list(json['goals'], HomeGoal.fromJson),
      trending = json['trending'] == null
          ? const HomeTrending.empty()
          : HomeTrending.fromJson(json['trending'] as Json),
      personalized = json['personalized'] == true;
}
