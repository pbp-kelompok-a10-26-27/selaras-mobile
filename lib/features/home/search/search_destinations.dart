import '../../../core/navigation/route_names.dart';
import '../../../core/widgets/home_icons.dart';

/// A page the user can jump to from the search bar on Beranda.
class SearchDestination {
  final String title;
  final String subtitle;
  final String route;
  final HomeIcon picture;

  /// Other words people use for it, so "tantangan" finds Challenge.
  final List<String> keywords;

  /// Needs an account: guests are asked to sign in first.
  final bool needsAccount;
  final bool adminOnly;

  const SearchDestination({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.picture,
    this.keywords = const [],
    this.needsAccount = false,
    this.adminOnly = false,
  });
}

const _destinations = [
  SearchDestination(
    title: 'Artikel',
    subtitle: 'Baca dan tulis artikel hijau',
    route: AppRoutes.articles,
    picture: HomeIcon.articles,
    keywords: ['baca', 'belajar', 'edukasi', 'tulis', 'berita'],
  ),
  SearchDestination(
    title: 'Challenge',
    subtitle: 'Ikut tantangan dan catat progresmu',
    route: AppRoutes.challenges,
    picture: HomeIcon.challenges,
    keywords: ['tantangan', 'check-in', 'checkin', 'streak', 'cuaca', 'ikut'],
  ),
  SearchDestination(
    title: 'Feed',
    subtitle: 'Cerita dan obrolan komunitas',
    route: AppRoutes.feed,
    picture: HomeIcon.feed,
    keywords: ['postingan', 'komunitas', 'komentar', 'like', 'cerita'],
  ),
  SearchDestination(
    title: 'Donasi',
    subtitle: 'Dukung kampanye lingkungan',
    route: AppRoutes.donations,
    picture: HomeIcon.donations,
    keywords: ['sumbang', 'kampanye', 'berbagi', 'bayar', 'bukti'],
  ),
  SearchDestination(
    title: 'Bantuan',
    subtitle: 'Tiket bantuan dan percakapannya',
    route: AppRoutes.helpdesk,
    picture: HomeIcon.help,
    keywords: ['tiket', 'support', 'lapor', 'masalah', 'cs', 'kendala'],
  ),
  SearchDestination(
    title: 'Buat tiket baru',
    subtitle: 'Ceritain kendalamu ke tim SELARAS',
    route: AppRoutes.createTicket,
    picture: HomeIcon.newTicket,
    keywords: ['lapor', 'keluhan', 'tanya', 'bantuan baru'],
    needsAccount: true,
  ),
  SearchDestination(
    title: 'Notifikasi',
    subtitle: 'Kabar terbaru buat kamu',
    route: AppRoutes.notifications,
    picture: HomeIcon.feed,
    keywords: ['pemberitahuan', 'lonceng', 'kabar', 'inbox'],
  ),
  SearchDestination(
    title: 'Akun saya',
    subtitle: 'Profil, dampak, dan pengaturan',
    route: AppRoutes.accounts,
    picture: HomeIcon.account,
    keywords: ['profil', 'pengaturan', 'keluar', 'logout'],
  ),
  SearchDestination(
    title: 'Edit profil',
    subtitle: 'Ubah nama, foto, dan bio',
    route: AppRoutes.editProfile,
    picture: HomeIcon.account,
    keywords: ['nama', 'foto', 'bio', 'avatar', 'ubah'],
    needsAccount: true,
  ),
  SearchDestination(
    title: 'Lencana',
    subtitle: 'Koleksi lencana yang kamu dapat',
    route: AppRoutes.badges,
    picture: HomeIcon.badges,
    keywords: ['badge', 'medali', 'penghargaan', 'koleksi'],
    needsAccount: true,
  ),
  SearchDestination(
    title: 'Ganti kata sandi',
    subtitle: 'Biar akunmu tetap aman',
    route: AppRoutes.changePassword,
    picture: HomeIcon.account,
    keywords: ['password', 'keamanan', 'aman'],
    needsAccount: true,
  ),
  SearchDestination(
    title: 'Dashboard Admin',
    subtitle: 'Kelola pengguna, tiket, dan konten',
    route: AppRoutes.dashboard,
    picture: HomeIcon.admin,
    keywords: ['admin', 'kelola', 'moderasi', 'review'],
    adminOnly: true,
  ),
];

/// The pages matching [query], best match first. With no query, every page the
/// user can open. Every word typed has to match, in any order.
List<SearchDestination> searchDestinations(
  String query, {
  required bool signedIn,
  required bool isAdmin,
}) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  final candidates = _destinations.where((item) => !item.adminOnly || isAdmin);
  if (words.isEmpty) return candidates.toList();

  int? score(SearchDestination item) {
    final title = item.title.toLowerCase();
    final keywords = item.keywords.join(' ').toLowerCase();
    final haystack = '$title $keywords ${item.subtitle.toLowerCase()}';
    if (!words.every(haystack.contains)) return null;
    final joined = words.join(' ');
    if (title.startsWith(joined)) return 0;
    if (words.every(title.contains)) return 1;
    if (words.every(keywords.contains)) return 2;
    return 3;
  }

  final scored = [
    for (final item in candidates)
      if (score(item) case final int rank) (rank, item),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, item) in scored) item];
}
