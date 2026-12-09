/// Each word starting with a capital: "makanan  BERKELANJUTAN" becomes
/// "Makanan Berkelanjutan". Spaces are tidied to single ones.
String titleCase(String text) => text
    .trim()
    .split(RegExp(r'\s+'))
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
    .join(' ');
