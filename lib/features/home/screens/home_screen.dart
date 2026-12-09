import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/navigation/route_observer.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/widgets/app_backdrop.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/app_quick_action.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/count_up.dart';
import '../../accounts/models/app_user.dart';
import '../../accounts/state/auth_controller.dart';
import '../../accounts/state/auth_scope.dart';
import '../../accounts/widgets/profile_avatar.dart';
import '../../accounts/widgets/profile_icons.dart';
import '../../notifications/state/unread_scope.dart';
import '../models/home_data.dart';
import '../state/home_controller.dart';
import '../utils/greeting.dart';
import '../widgets/home_cards.dart';
import '../../articles/data/article_api.dart';
import '../../articles/screens/article_detail_screen.dart';
import '../../articles/state/reader_progress.dart';
import '../../challenges/screens/challenge_detail_screen.dart';
import '../../donations/data/donations_api.dart';
import '../../donations/screens/campaign_detail_screen.dart';
import '../../../core/widgets/home_icons.dart';
import 'search_screen.dart';
import '../navigation/open_target.dart';
import '../widgets/trending_section.dart';
import '../widgets/popular_feeds.dart';

/// The user dashboard: shortcuts to every feature and what the user was doing.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  HomeController? _home;
  String? _loadedFor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) routeObserver.subscribe(this, route);

    final auth = AuthScope.of(context);
    final who = auth.user?.id ?? '';
    if (who == _loadedFor) return;
    _loadedFor = who;
    _home?.dispose();
    final home = _home = HomeController(auth);
    WidgetsBinding.instance.addPostFrameCallback((_) => home.load());
  }

  /// A page opened from here was closed: progress may have changed.
  @override
  void didPopNext() {
    // Signing out also returns here, on the way to the sign-in page
    if (!mounted) return;
    if (AuthScope.of(context).status == AuthStatus.signedOut) return;
    unawaited(_home!.load());
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _home?.dispose();
    super.dispose();
  }

  void _go(String route) => Navigator.pushNamed(context, route);

  /// Guests are asked to sign in before pages that need an account.
  void _goSignedIn(String route) =>
      _go(AuthScope.of(context).isSignedIn ? route : AppRoutes.login);

  Future<void> _preview({
    required String kind,
    required String title,
    required String body,
    required String action,
    required Widget Function() page,
    String? imageUrl,
  }) async {
    final open = await showAppSheet<bool>(
      context,
      title: kind,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageUrl != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(height: 150, child: AppNetworkImage(imageUrl)),
              ),
            ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(height: 1.5, color: AppColors.neutral900),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: action,
            iconRight: LucideIcons.arrowRight,
            onPressed: () => Navigator.pop(sheet, true),
          ),
        ],
      ),
    );
    if (open != true || !mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => page()),
    );
  }

  Future<void> _article(HomeArticle article) async {
    const api = ArticleApi();
    // The reader reports "finished" through this; the catalog has its own
    final progress = ReaderProgress(api, AuthScope.of(context));
    await _preview(
      kind: article.category,
      title: article.title,
      body: article.summary,
      imageUrl: article.imageUrl,
      action: 'Buka Artikel',
      page: () =>
          ArticleDetailScreen(slug: article.slug, api: api, progress: progress),
    );
    progress.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    final home = _home!;

    return Scaffold(
      key: const Key('home-screen'),
      bottomNavigationBar: const AppBottomNav(current: AppTab.home),
      body: RefreshIndicator(
        color: AppColors.secondary600,
        onRefresh: home.load,
        child: ListenableBuilder(
          listenable: home,
          builder: (context, _) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                _header(user, home.data),
                _column(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (user != null && !user.personalized)
                          _personalizeCard(),
                        const AppSectionTitle('Akses cepat'),
                        _shortcuts(user),
                        ..._sections(user, home),
                        const SizedBox(height: 28),
                        const Text(
                          'SELARAS · Group A10 · PBP Gasal 26/27',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.neutral900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _column(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: child,
    ),
  );

  Widget _header(AppUser? user, HomeData? data) {
    final name = user == null
        ? 'Sobat Hijau'
        : user.firstName.isNotEmpty
        ? user.firstName
        : user.name;

    return Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 48,
          child: AppBackdrop(),
        ),
        _column(
          Padding(
            // Under the status bar: Beranda has no top bar
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 12,
              16,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _searchRow(user, data),
                const SizedBox(height: 16),
                Text(
                  '${greeting()}, $name!',
                  style: AppFonts.heading.copyWith(
                    fontSize: 22,
                    color: AppColors.neutral50,
                  ),
                ),
                const Text(
                  'Mau berbuat baik apa hari ini?',
                  style: TextStyle(color: AppColors.primary200),
                ),
                const SizedBox(height: 12),
                if (user == null) _guestCard() else _profileCard(user, data),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The search bar, with the profile picture beside it.
  Widget _searchRow(AppUser? user, HomeData? data) {
    final search = Material(
      color: AppColors.neutral50,
      borderRadius: BorderRadius.circular(28),
      elevation: 2,
      shadowColor: AppColors.secondary900.withValues(alpha: .25),
      child: InkWell(
        key: const Key('home-search'),
        borderRadius: BorderRadius.circular(28),
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '/search'),
            builder: (_) => SearchScreen(
              trending: _home?.data?.trending ?? const HomeTrending.empty(),
            ),
          ),
        ),
        child: const SizedBox(
          height: 52,
          child: Row(
            children: [
              SizedBox(width: 16),
              Icon(LucideIcons.search, size: 20, color: AppColors.secondary600),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari tugas, artikel, atau challenge',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.neutral800),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final profile = Semantics(
      button: true,
      label: user == null ? 'Masuk' : 'Akun saya',
      child: InkWell(
        key: const Key('home-profile-button'),
        customBorder: const CircleBorder(),
        onTap: () => _go(user == null ? AppRoutes.login : AppRoutes.accounts),
        child: SizedBox.square(
          dimension: 52,
          child: Center(
            child: user == null
                ? const CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.neutral50,
                    child: Icon(
                      LucideIcons.user,
                      color: AppColors.secondary700,
                    ),
                  )
                : IgnorePointer(
                    child: ProfileAvatar(
                      user: user,
                      percent: data?.profile?.completion ?? 0,
                      size: 48,
                      onDark: true,
                    ),
                  ),
          ),
        ),
      ),
    );

    return Row(
      children: [
        Expanded(child: search),
        const SizedBox(width: 12),
        profile,
      ],
    );
  }

  Widget _guestCard() => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Masuk biar progresmu kesimpan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.secondary900,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Challenge, bacaan, dan lencanamu nunggu di sini.',
          style: TextStyle(color: AppColors.neutral900),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Masuk',
          size: AppButtonSize.small,
          onPressed: () => _go(AppRoutes.login),
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Daftar',
          size: AppButtonSize.small,
          variant: AppButtonVariant.outline,
          onPressed: () => _go(AppRoutes.register),
        ),
      ],
    ),
  );

  Widget _profileCard(AppUser user, HomeData? data) {
    final profile = data?.profile;
    final badge = profile?.badge;

    Widget stat(int? value, String label) => Expanded(
      child: Column(
        children: [
          if (value == null)
            const Text('–', style: _statNumber)
          else
            CountUp(value, style: _statNumber),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.neutral900),
          ),
        ],
      ),
    );

    return AppCard(
      key: const Key('profile-card'),
      onTap: () => _go(AppRoutes.accounts),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary900,
                      ),
                    ),
                    if (badge != null)
                      Row(
                        children: [
                          Icon(
                            profileIcon(badge.icon),
                            size: 14,
                            color: AppColors.secondary600,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              badge.name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondary600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (profile != null)
                      Text(
                        'Profil ${profile.completion}% lengkap',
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
          const Divider(height: 24, color: AppColors.neutral400),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stat(profile?.articlesRead, 'Artikel dibaca'),
              stat(profile?.challengesCompleted, 'Challenge tuntas'),
              stat(profile?.badges, 'Lencana'),
            ],
          ),
        ],
      ),
    );
  }

  static const TextStyle _statNumber = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.secondary900,
  );

  Widget _shortcuts(AppUser? user) {
    final items = <(HomeIcon, String, VoidCallback)>[
      (HomeIcon.articles, 'Artikel', () => _go(AppRoutes.articles)),
      (HomeIcon.challenges, 'Challenge', () => _go(AppRoutes.challenges)),
      (HomeIcon.feed, 'Feed', () => _go(AppRoutes.feed)),
      (HomeIcon.donations, 'Donasi', () => _go(AppRoutes.donations)),
      (HomeIcon.help, 'Bantuan', () => _go(AppRoutes.helpdesk)),
      (
        HomeIcon.newTicket,
        'Buat tiket',
        () => _goSignedIn(AppRoutes.createTicket),
      ),
      (HomeIcon.badges, 'Lencana', () => _goSignedIn(AppRoutes.badges)),
      (HomeIcon.account, 'Akun', () => _go(AppRoutes.accounts)),
      if (user?.isAdmin ?? false)
        (HomeIcon.admin, 'Admin', () => _go(AppRoutes.dashboard)),
    ];

    return AppCard(
      key: const Key('shortcuts'),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final columns = constraints.maxWidth >= 600
              ? 8
              : scale > 1.4
              ? 3
              : 4;
          return Wrap(
            runSpacing: 6,
            children: [
              for (final (icon, label, onTap) in items)
                SizedBox(
                  width: constraints.maxWidth / columns,
                  child: AppQuickAction(
                    illustration: icon,
                    label: label,
                    onTap: onTap,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _sections(AppUser? user, HomeController home) {
    final data = home.data;
    if (data == null) {
      return [
        const SizedBox(height: 20),
        if (home.error == null) ...const [
          AppSkeleton(height: 120),
          SizedBox(height: 10),
          AppSkeleton(height: 120),
        ] else
          AppMessageState(
            icon: LucideIcons.wifiOff,
            title: 'Berandanya belum lengkap',
            message: home.error!,
            actionLabel: 'Coba lagi',
            onAction: home.load,
          ),
      ];
    }

    final signedIn = user != null;
    return [
      if (signedIn) ..._todo(data),
      PopularFeeds(feeds: data.trending.feeds, onOpen: () => openFeed(context)),
      if (data.trending.hasTabs)
        TrendingSection(
          trending: data.trending,
          onArticle: (slug) => openArticle(context, slug),
          onChallenge: (slug) => openChallenge(context, slug),
          onCampaign: (slug) => openCampaign(context, slug),
        ),
      if (signedIn) ...[
        AppSectionTitle(
          'Challenge yang kamu ikuti',
          actionLabel: 'Semua',
          onAction: () => _go(AppRoutes.challenges),
        ),
        if (data.challenges.isEmpty)
          _empty(
            'Belum ikut challenge nih',
            'Pilih satu dan mulai kebiasaan baikmu.',
            'Cari challenge',
            AppRoutes.challenges,
          )
        else
          CardRail(
            children: [
              for (final item in data.challenges)
                ChallengeCard(
                  challenge: item,
                  onTap: () => _preview(
                    kind: 'Challenge',
                    title: item.title,
                    body: 'Progresmu ${item.percent}%. Lanjutin, yuk!',
                    action: 'Buka Challenge',
                    page: () => ChallengeDetailScreen(slug: item.slug),
                  ),
                ),
            ],
          ),
        const AppSectionTitle('Terakhir kamu baca'),
        if (data.recentReads.isEmpty)
          _empty(
            'Belum ada bacaan',
            'Artikel yang kamu selesaikan muncul di sini.',
            'Mulai baca',
            AppRoutes.articles,
          )
        else
          CardRail(
            width: 190,
            children: [
              for (final item in data.recentReads)
                ArticleCard(article: item, onTap: () => _article(item)),
            ],
          ),
      ],
      if (data.articles.isNotEmpty) ...[
        AppSectionTitle(
          data.personalized ? 'Dipilihin buat kamu' : 'Bacaan buat kamu',
          actionLabel: 'Semua',
          onAction: () => _go(AppRoutes.articles),
        ),
        CardRail(
          width: 190,
          children: [
            for (final item in data.articles)
              ArticleCard(article: item, onTap: () => _article(item)),
          ],
        ),
      ],
      if (data.campaigns.isNotEmpty) ...[
        AppSectionTitle(
          'Yuk ikut donasi',
          actionLabel: 'Semua',
          onAction: () => _go(AppRoutes.donations),
        ),
        CardRail(
          width: 240,
          children: [
            for (final item in data.campaigns)
              CampaignCard(
                campaign: item,
                onTap: () => _preview(
                  kind: 'Donasi',
                  title: item.title,
                  body: 'Udah terkumpul ${item.percent}% dari targetnya.',
                  imageUrl: item.imageUrl,
                  action: 'Buka Donasi',
                  page: () => CampaignDetailScreen(
                    slug: item.slug,
                    api: const DonationsApi(),
                  ),
                ),
              ),
          ],
        ),
      ],
      if (data.goals.isNotEmpty) ...[
        const AppSectionTitle('Target bareng'),
        for (final goal in data.goals)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GoalCard(goal: goal),
          ),
      ],
    ];
  }

  /// Asks a member who skipped it to answer the personalisation questions.
  Widget _personalizeCard() => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: AppCard(
      onTap: () => _go(AppRoutes.personalization),
      gradient: const LinearGradient(
        colors: [AppColors.primary200, AppColors.neutral50],
      ),
      child: const Row(
        children: [
          Icon(LucideIcons.sparkles, color: AppColors.secondary600),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bikin Berandamu makin pas',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary900,
                  ),
                ),
                Text(
                  'Jawab beberapa pertanyaan singkat, nggak sampai semenit.',
                  style: TextStyle(fontSize: 12, color: AppColors.neutral900),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: AppColors.neutral800),
        ],
      ),
    ),
  );

  /// What is waiting for the user right now; nothing when all is done.
  List<Widget> _todo(HomeData data) {
    final unread = UnreadScope.maybeOf(context)?.count ?? 0;
    final checkIns = data.challenges.where((c) => c.needsCheckIn).length;
    final items = [
      if (unread > 0)
        (
          LucideIcons.bell,
          '$unread notifikasi belum dibaca',
          AppRoutes.notifications,
        ),
      if (checkIns > 0)
        (
          LucideIcons.calendarCheck,
          '$checkIns challenge belum check-in',
          AppRoutes.challenges,
        ),
      if (data.openTickets > 0)
        (
          LucideIcons.ticket,
          '${data.openTickets} tiket masih berjalan',
          AppRoutes.helpdesk,
        ),
      if (data.pendingDonations > 0)
        (
          LucideIcons.hourglass,
          '${data.pendingDonations} donasi nunggu verifikasi',
          AppRoutes.donations,
        ),
    ];
    if (items.isEmpty) return const [];

    return [
      const AppSectionTitle('Perlu kamu cek'),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (icon, label, route) in items)
              AppMenuRow(icon: icon, title: label, onTap: () => _go(route)),
          ],
        ),
      ),
    ];
  }

  Widget _empty(String title, String message, String action, String route) =>
      AppCard(
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.secondary900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.neutral900),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: action,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outline,
              expand: false,
              onPressed: () => _go(route),
            ),
          ],
        ),
      );
}
