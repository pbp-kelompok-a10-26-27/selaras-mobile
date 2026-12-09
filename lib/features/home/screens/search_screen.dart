import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_states.dart';
import '../../accounts/state/auth_scope.dart';
import '../data/search_api.dart';
import '../models/home_data.dart';
import '../models/search_results.dart';
import '../navigation/open_target.dart';
import '../search/search_destinations.dart';
import '../state/global_search_controller.dart';
import '../widgets/trending_section.dart';
import '../widgets/popular_feeds.dart';

/// Type what you want to do and jump straight there: to a page of the app, or
/// to an article or challenge found by its title.
class SearchScreen extends StatefulWidget {
  /// What is popular right now, offered before anything is typed.
  final HomeTrending trending;

  const SearchScreen({super.key, this.trending = const HomeTrending.empty()});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  GlobalSearchController? _search;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _search ??= GlobalSearchController(SearchApi(AuthScope.of(context).api));
  }

  @override
  void dispose() {
    _controller.dispose();
    _search?.dispose();
    super.dispose();
  }

  void _open(SearchDestination item) {
    final signedIn = AuthScope.of(context).isSignedIn;
    final route = item.needsAccount && !signedIn ? AppRoutes.login : item.route;
    // Replace this page, so back from the destination is Beranda
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final search = _search!;

    return ListenableBuilder(
      listenable: Listenable.merge([_controller, search]),
      builder: (context, _) {
        final query = _controller.text;
        final empty = query.trim().isEmpty;
        final pages = searchDestinations(
          query,
          signedIn: auth.isSignedIn,
          isAdmin: auth.user?.isAdmin ?? false,
        );
        final found = search.results;
        final nothing =
            !empty &&
            pages.isEmpty &&
            !search.loading &&
            search.error == null &&
            (found == null || found.isEmpty);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: TextField(
              key: const Key('search-field'),
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: search.onChanged,
              onSubmitted: (_) {
                if (pages.isNotEmpty) _open(pages.first);
              },
              decoration: const InputDecoration(
                hintText: 'Cari tugas, artikel, atau challenge',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
            actions: [
              if (!empty)
                IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(LucideIcons.x),
                  onPressed: () {
                    _controller.clear();
                    search.onChanged('');
                  },
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(3),
              child: search.loading
                  ? const LinearProgressIndicator(
                      key: Key('search-loading'),
                      minHeight: 3,
                      color: AppColors.secondary600,
                      backgroundColor: AppColors.neutral400,
                    )
                  : const SizedBox(height: 3),
            ),
          ),
          body: nothing
              ? const Center(
                  child: AppMessageState(
                    icon: LucideIcons.searchX,
                    title: 'Nggak ketemu',
                    message:
                        'Coba kata lain, misalnya “donasi”, “tiket”, atau '
                        '“kompos”.',
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    if (empty)
                      PopularFeeds(
                        feeds: widget.trending.feeds,
                        onOpen: () => openFeed(context, replace: true),
                      ),
                    if (empty && widget.trending.hasTabs)
                      TrendingSection(
                        trending: widget.trending,
                        onArticle: (slug) =>
                            openArticle(context, slug, replace: true),
                        onChallenge: (slug) =>
                            openChallenge(context, slug, replace: true),
                        onCampaign: (slug) =>
                            openCampaign(context, slug, replace: true),
                      ),
                    if (pages.isNotEmpty) ...[
                      AppSectionTitle(empty ? 'Yang sering dicari' : 'Hasil'),
                      for (final item in pages)
                        _row(
                          leading: SvgPicture.asset(
                            item.picture.asset,
                            width: 44,
                            height: 44,
                            excludeFromSemantics: true,
                          ),
                          title: item.title,
                          subtitle: item.needsAccount && !auth.isSignedIn
                              ? '${item.subtitle} · perlu masuk'
                              : item.subtitle,
                          onTap: () => _open(item),
                        ),
                    ],
                    ..._remote(search, found),
                  ],
                ),
        );
      },
    );
  }

  List<Widget> _remote(GlobalSearchController search, SearchResults? found) {
    if (search.error != null) {
      return [
        const SizedBox(height: 12),
        AppMessageState.error(
          title: 'Artikel dan challenge belum muncul',
          message: search.error!,
          onRetry: search.retry,
        ),
      ];
    }
    if (found == null) return const [];
    return [
      if (found.articles.isNotEmpty) ...[
        const AppSectionTitle('Artikel yang cocok'),
        for (final article in found.articles)
          _row(
            leading: const _Badge(LucideIcons.bookOpen),
            title: article.title,
            subtitle: article.category,
            onTap: () => openArticle(context, article.slug, replace: true),
          ),
      ],
      if (found.challenges.isNotEmpty) ...[
        const AppSectionTitle('Challenge yang cocok'),
        for (final challenge in found.challenges)
          _row(
            leading: const _Badge(LucideIcons.trophy),
            title: challenge.title,
            subtitle: challenge.daysLeft == 0
                ? 'Berakhir hari ini'
                : '${challenge.daysLeft} hari lagi',
            onTap: () => openChallenge(context, challenge.slug, replace: true),
          ),
      ],
    ];
  }

  Widget _row({
    required Widget leading,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.neutral900,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: AppColors.neutral800,
          ),
        ],
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  final IconData icon;

  const _Badge(this.icon);

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: AppColors.primary200,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, size: 22, color: AppColors.secondary700),
  );
}
