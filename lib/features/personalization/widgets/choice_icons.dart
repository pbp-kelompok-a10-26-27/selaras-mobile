import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A picture for each answer the server can offer; unknown ones get a leaf, so
/// a new choice added on the website still shows up fine.
IconData choiceIcon(String value) => switch (value) {
  'female' => LucideIcons.venus,
  'male' => LucideIcons.mars,
  'private' => LucideIcons.eyeOff,
  'under_18' => LucideIcons.baby,
  '18_24' => LucideIcons.zap,
  '25_34' => LucideIcons.rocket,
  '35_plus' => LucideIcons.award,
  'school' => LucideIcons.backpack,
  'college' => LucideIcons.graduationCap,
  'employee' => LucideIcons.briefcase,
  'entrepreneur' => LucideIcons.store,
  'homemaker' => LucideIcons.house,
  'other' => LucideIcons.sparkles,
  'daur-ulang' => LucideIcons.recycle,
  'hemat-energi' => LucideIcons.lightbulb,
  'transportasi-hijau' => LucideIcons.bike,
  'hemat-air' => LucideIcons.droplets,
  'berkebun' => LucideIcons.sprout,
  'minim-sampah' => LucideIcons.trash2,
  'makanan-berkelanjutan' => LucideIcons.salad,
  'alam-satwa' => LucideIcons.bird,
  _ => LucideIcons.leaf,
};
