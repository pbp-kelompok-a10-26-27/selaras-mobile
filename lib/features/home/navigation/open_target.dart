import 'package:flutter/material.dart';

import '../../../core/navigation/route_names.dart';
import '../../accounts/state/auth_scope.dart';
import '../../articles/data/article_api.dart';
import '../../articles/screens/article_detail_screen.dart';
import '../../articles/state/reader_progress.dart';
import '../../challenges/screens/challenge_detail_screen.dart';
import '../../donations/data/donations_api.dart';
import '../../donations/screens/campaign_detail_screen.dart';

/// Straight to a page from a list on Beranda or the search, no preview first.
/// It opens on top of the current page, so back returns to it; with [replace]
/// it takes the current page's place instead (back is then the page below).
Future<void> _show(BuildContext context, Widget page, bool replace) {
  final route = MaterialPageRoute<void>(builder: (_) => page);
  return replace
      ? Navigator.pushReplacement<void, void>(context, route)
      : Navigator.push<void>(context, route);
}

Future<void> openArticle(
  BuildContext context,
  String slug, {
  bool replace = false,
}) async {
  const api = ArticleApi();
  // The reader reports "finished" through this; the catalog has its own
  final progress = ReaderProgress(api, AuthScope.of(context));
  await _show(
    context,
    ArticleDetailScreen(slug: slug, api: api, progress: progress),
    replace,
  );
  progress.dispose();
}

Future<void> openChallenge(
  BuildContext context,
  String slug, {
  bool replace = false,
}) => _show(context, ChallengeDetailScreen(slug: slug), replace);

Future<void> openCampaign(
  BuildContext context,
  String slug, {
  bool replace = false,
}) => _show(
  context,
  CampaignDetailScreen(slug: slug, api: const DonationsApi()),
  replace,
);

/// Posts have no page of their own, so the feed opens.
Future<void> openFeed(BuildContext context, {bool replace = false}) => replace
    ? Navigator.pushReplacementNamed(context, AppRoutes.feed)
    : Navigator.pushNamed(context, AppRoutes.feed);
