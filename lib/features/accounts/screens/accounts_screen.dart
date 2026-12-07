import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/left_drawer.dart';
import '../../../core/widgets/motion.dart';
import '../models/app_user.dart';
import '../state/auth_scope.dart';
import '../state/profile_controller.dart';
import '../widgets/account_activity.dart';
import '../widgets/account_header.dart';
import '../widgets/account_settings.dart';
import '../widgets/floating_art.dart';
import '../widgets/photo_flow.dart';
import '../widgets/profile_avatar.dart';

/// The account tab: a header with the profile and its shortcuts, then activity
/// and settings behind a sliding switch. Wide screens show them side by side.
/// Without a session it invites the visitor to sign in.
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  /// Scrolled this far, the header's name has left the screen.
  static const double _foldAt = 96;

  final _scroll = ScrollController();
  ProfileController? _profile;
  String? _loadedFor;
  int _tab = 0;
  bool _folded = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final folded = _scroll.offset > _foldAt;
      if (folded != _folded) setState(() => _folded = folded);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AuthScope.of(context);
    final id = auth.user?.id;
    if (id == null || id == _loadedFor) return;
    _loadedFor = id;
    _profile?.dispose();
    final profile = _profile = ProfileController(auth);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The latest profile too; an expired token signs the user out
      auth.refreshUser();
      profile.load();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _profile?.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final auth = AuthScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final profile = _profile!;
    final (refreshed, _) = await (auth.refreshUser(), profile.load()).wait;
    if ((!refreshed || profile.error != null) && auth.isSignedIn) {
      showToast(
        messenger,
        type: ToastType.warning,
        title: 'Belum bisa diperbarui',
        message: 'Yang tampil masih data terakhir yang kesimpan.',
      );
    }
  }

  /// Opens a page that may change the profile, then re-reads the numbers.
  Future<void> _open(String route, {Object? argument}) async {
    await Navigator.pushNamed(context, route, arguments: argument);
    if (mounted && AuthScope.of(context).isSignedIn) await _profile?.load();
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    const bottomNav = AppBottomNav(current: AppTab.account);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Akun'),
          backgroundColor: AppColors.secondary700,
        ),
        drawer: const LeftDrawer(),
        bottomNavigationBar: bottomNav,
        body: const _SignedOut(),
      );
    }

    final profile = _profile!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = Breakpoints.isWide(constraints.maxWidth);
        return Scaffold(
          drawer: const LeftDrawer(),
          bottomNavigationBar: bottomNav,
          appBar: wide
              ? AppBar(
                  title: const Text('Akun'),
                  backgroundColor: AppColors.secondary700,
                )
              : null,
          body: ListenableBuilder(
            listenable: profile,
            builder: (context, _) => wide
                ? _wide(user, profile, constraints.maxWidth)
                : _narrow(user, profile),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------- layouts

  Widget _narrow(AppUser user, ProfileController profile) {
    return RefreshIndicator(
      color: AppColors.secondary600,
      edgeOffset: kToolbarHeight + MediaQuery.paddingOf(context).top,
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: AppColors.secondary700,
            surfaceTintColor: Colors.transparent,
            title: AnimatedSwitcher(
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              child: _folded ? _compactTitle(user) : const Text('Akun'),
            ),
          ),
          SliverToBoxAdapter(child: _header(user, profile)),
          PinnedHeaderSliver(child: _switch()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: SliverToBoxAdapter(child: _body(user, profile)),
          ),
        ],
      ),
    );
  }

  Widget _wide(AppUser user, ProfileController profile, double width) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          key: const Key('account-identity'),
          width: (width * 0.4).clamp(300, 380).toDouble(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 0, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: accountGradient,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: _identity(user, profile),
                ),
                const SizedBox(height: 12),
                _wallet(profile),
              ],
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.secondary600,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _switch(),
                  ),
                ),
                _body(user, profile),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------- parts

  Widget _compactTitle(AppUser user) => Row(
    key: const Key('compact-title'),
    mainAxisSize: MainAxisSize.min,
    children: [
      ProfileAvatar(
        user: user,
        percent: _profile?.summary?.percent ?? 0,
        size: 36,
        onDark: true,
      ),
      const SizedBox(width: 10),
      Flexible(child: Text(user.name, overflow: TextOverflow.ellipsis)),
    ],
  );

  /// The green header with the wallet card overlapping its lower edge.
  Widget _header(AppUser user, ProfileController profile) {
    return Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 64,
          child: ExcludeSemantics(child: _Backdrop()),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: _identity(user, profile),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _wallet(profile),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _identity(AppUser user, ProfileController profile) => AccountIdentity(
    user: user,
    percent: profile.summary?.percent ?? 0,
    onPhoto: () => changeProfilePhoto(context, profile),
  );

  Widget _wallet(ProfileController profile) => WalletCard(
    summary: profile.summary,
    loading: profile.loading,
    onFill: (field) => _open(AppRoutes.editProfile, argument: field),
    onEdit: () => _open(AppRoutes.editProfile),
    onPhoto: () => changeProfilePhoto(context, profile),
    onBadges: () => _open(AppRoutes.badges),
    onPassword: () => _open(AppRoutes.changePassword),
  );

  Widget _switch() => ColoredBox(
    color: AppColors.neutralSurface,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AppSegmented(
            labels: const ['Aktivitas', 'Pengaturan'],
            selected: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
        ),
      ),
    ),
  );

  /// The selected tab, sliding in from the side it sits on.
  Widget _body(AppUser user, ProfileController profile) {
    return Center(
      child: ConstrainedBox(
        key: const Key('account-content'),
        constraints: const BoxConstraints(maxWidth: 560),
        child: AnimatedSwitcher(
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOutCubic,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: Offset(child.key == const ValueKey(0) ? -0.06 : 0.06, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: SizedBox(
            key: ValueKey(_tab),
            width: double.infinity,
            child: _tab == 0 ? _activity(profile) : AccountSettings(user: user),
          ),
        ),
      ),
    );
  }

  Widget _activity(ProfileController profile) {
    final summary = profile.summary;
    final badges = profile.badges;
    if (summary != null && badges != null) {
      return AccountActivity(
        summary: summary,
        badges: badges,
        profile: profile,
        onOpen: _open,
      );
    }
    if (profile.error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: AppCard(
          child: AppMessageState(
            icon: LucideIcons.wifiOff,
            title: 'Datanya belum kebuka',
            message: profile.error!,
            actionLabel: 'Coba lagi',
            onAction: profile.load,
          ),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.only(top: 12),
      child: Column(
        children: [
          AppSkeleton(height: 96),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: AppSkeleton(height: 120)),
              SizedBox(width: 10),
              Expanded(child: AppSkeleton(height: 120)),
            ],
          ),
          SizedBox(height: 12),
          AppSkeleton(height: 130),
        ],
      ),
    );
  }
}

/// The header's background: the gradient with a few faint leaves.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    Widget leaf(IconData icon, double size, double turns) => Transform.rotate(
      angle: turns,
      child: Icon(
        icon,
        size: size,
        color: AppColors.primary300.withValues(alpha: 0.16),
      ),
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: accountGradient),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              top: -10,
              child: leaf(LucideIcons.leaf, 120, 0.3),
            ),
            Positioned(
              left: -24,
              bottom: -14,
              child: leaf(LucideIcons.leaf, 90, -1.1),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Reveal(
            child: AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const FloatingArt(icon: LucideIcons.userRound),
                  const SizedBox(height: 18),
                  Text(
                    'Kamu belum masuk',
                    textAlign: TextAlign.center,
                    style: AppFonts.heading.copyWith(
                      fontSize: 24,
                      color: AppColors.secondary900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Masuk dulu yuk, biar bisa nikmatin semuanya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.neutral900, height: 1.5),
                  ),
                  const SizedBox(height: 10),
                  for (final (icon, text) in const [
                    (LucideIcons.trophy, 'Ikut challenge dan kumpulin lencana'),
                    (LucideIcons.rss, 'Bagikan cerita hijaumu'),
                    (LucideIcons.handHeart, 'Dukung kampanye lingkungan'),
                  ])
                    AppMenuRow(icon: icon, title: text),
                  const SizedBox(height: 18),
                  AppButton(
                    label: 'Masuk',
                    iconRight: LucideIcons.logIn,
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.login),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Buat akun',
                    variant: AppButtonVariant.outline,
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.register),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
