/// The 3D pictures on Beranda: a glossy tile in an accent colour with a shaded
/// object on it. Drawn as SVG so they stay sharp at any size.
enum HomeIcon {
  articles('assets/icons/home/articles.svg'),
  challenges('assets/icons/home/challenges.svg'),
  feed('assets/icons/home/feed.svg'),
  donations('assets/icons/home/donations.svg'),
  help('assets/icons/home/help.svg'),
  newTicket('assets/icons/home/new_ticket.svg'),
  badges('assets/icons/home/badges.svg'),
  account('assets/icons/home/account.svg'),
  admin('assets/icons/home/admin.svg');

  final String asset;

  const HomeIcon(this.asset);
}
