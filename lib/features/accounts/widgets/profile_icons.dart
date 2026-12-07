import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The Lucide icon names the server sends for stats and badges.
const Map<String, IconData> _icons = {
  'award': LucideIcons.award,
  'badge-check': LucideIcons.badgeCheck,
  'bike': LucideIcons.bike,
  'book-open': LucideIcons.bookOpen,
  'circle-check': LucideIcons.circleCheck,
  'crown': LucideIcons.crown,
  'droplets': LucideIcons.droplets,
  'flame': LucideIcons.flame,
  'gem': LucideIcons.gem,
  'hand-heart': LucideIcons.handHeart,
  'heart': LucideIcons.heart,
  'hourglass': LucideIcons.hourglass,
  'inbox': LucideIcons.inbox,
  'leaf': LucideIcons.leaf,
  'life-buoy': LucideIcons.lifeBuoy,
  'medal': LucideIcons.medal,
  'message-circle': LucideIcons.messageCircle,
  'mountain': LucideIcons.mountain,
  'recycle': LucideIcons.recycle,
  'shield-check': LucideIcons.shieldCheck,
  'sparkles': LucideIcons.sparkles,
  'sprout': LucideIcons.sprout,
  'star': LucideIcons.star,
  'sun': LucideIcons.sun,
  'ticket': LucideIcons.ticket,
  'trees': LucideIcons.trees,
  'trophy': LucideIcons.trophy,
  'zap': LucideIcons.zap,
};

IconData profileIcon(String name) => _icons[name] ?? LucideIcons.award;
