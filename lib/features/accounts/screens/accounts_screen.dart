import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/widgets/left_drawer.dart';
import '../models/app_user.dart';
import '../state/auth_scope.dart';
import '../widgets/auth_button.dart';
import '../widgets/feedback.dart';
import '../widgets/floating_art.dart';
import '../widgets/logout.dart';
import '../widgets/motion.dart';

/// The account page: who is signed in and what they can do with the account,
/// or an invitation to sign in.
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      // Fetch the latest profile; an expired token signs the user out
      final auth = AuthScope.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) => auth.refreshUser());
    }
  }

  Future<void> _refresh() async {
    final auth = AuthScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await auth.refreshUser();
    if (!ok && auth.isSignedIn) {
      showToast(
        messenger,
        type: ToastType.warning,
        title: 'Belum bisa diperbarui',
        message: 'Menampilkan data yang tersimpan di perangkat.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;

    return Scaffold(
      appBar: AppBar(title: const Text('My Account')),
      drawer: const LeftDrawer(),
      body: user == null
          ? const _SignedOut()
          : RefreshIndicator(
              color: AppColors.secondary600,
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Reveal(child: _ProfileHeader(user)),
                          const SizedBox(height: 14),
                          Reveal(
                            delay: const Duration(milliseconds: 100),
                            child: _Details(user),
                          ),
                          const SizedBox(height: 20),
                          Reveal(
                            delay: const Duration(milliseconds: 200),
                            child: Column(
                              children: [
                                AuthButton(
                                  label: 'Ganti kata sandi',
                                  iconLeft: LucideIcons.keyRound,
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.changePassword,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                AuthButton(
                                  label: 'Keluar',
                                  iconLeft: LucideIcons.logOut,
                                  variant: AuthButtonVariant.neutral,
                                  onPressed: () => confirmAndLogout(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

BoxDecoration _panel({Gradient? gradient}) => BoxDecoration(
  color: gradient == null ? AppColors.neutral50 : null,
  gradient: gradient,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.neutral400),
);

class _ProfileHeader extends StatelessWidget {
  final AppUser user;

  const _ProfileHeader(this.user);

  @override
  Widget build(BuildContext context) {
    final initial = Text(
      user.name.characters.first.toUpperCase(),
      style: AppFonts.heading.copyWith(
        fontSize: 34,
        color: AppColors.neutral50,
      ),
    );

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _panel(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary100,
            AppColors.primary200,
            AppColors.primary50,
          ],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: AppColors.secondary500,
              shape: BoxShape.circle,
            ),
            child: user.avatarUrl.isEmpty
                ? initial
                : Image.network(
                    user.avatarUrl,
                    width: 88,
                    height: 88,
                    fit: BoxFit.cover,
                    semanticLabel: 'Foto profil',
                    errorBuilder: (_, _, _) => initial,
                  ),
          ),
          const SizedBox(height: 12),
          Text(
            user.name,
            textAlign: TextAlign.center,
            style: AppFonts.heading.copyWith(
              fontSize: 24,
              color: AppColors.secondary900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '@${user.username}',
            style: const TextStyle(color: AppColors.secondary600),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: user.isAdmin
                  ? AppColors.tertiary300
                  : AppColors.primary300,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              user.isAdmin ? 'Admin' : 'Pengguna',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  final AppUser user;

  const _Details(this.user);

  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  Widget _row(IconData icon, String label, String value) => ListTile(
    leading: Icon(icon, size: 20, color: AppColors.secondary300),
    title: Text(
      label,
      style: const TextStyle(fontSize: 12, color: AppColors.neutral800),
    ),
    subtitle: Text(
      value,
      style: const TextStyle(fontSize: 14, color: AppColors.foreground),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final joined = user.dateJoined?.toLocal();

    return Container(
      decoration: _panel(),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            _row(LucideIcons.mail, 'Email', user.email),
            _row(
              LucideIcons.userRound,
              'Bio',
              user.bio.isEmpty ? 'Belum ada bio.' : user.bio,
            ),
            if (joined != null)
              _row(
                LucideIcons.calendar,
                'Bergabung sejak',
                '${joined.day} ${_months[joined.month - 1]} ${joined.year}',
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
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: _panel(),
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
                    'Masuk untuk ikut tantangan, berbagi cerita, dan '
                    'berdonasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.neutral800, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  AuthButton(
                    label: 'Masuk',
                    iconRight: LucideIcons.logIn,
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.login),
                  ),
                  const SizedBox(height: 12),
                  AuthButton(
                    label: 'Buat akun',
                    variant: AuthButtonVariant.neutral,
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
