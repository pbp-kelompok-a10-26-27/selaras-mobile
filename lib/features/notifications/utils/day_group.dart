/// The heading a notification is listed under.
String dayGroup(DateTime time, {DateTime? now}) {
  final today = now ?? DateTime.now();
  // Whole calendar days apart, unaffected by daylight saving
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(time.year, time.month, time.day)).inDays;
  if (days <= 0) return 'Hari ini';
  if (days == 1) return 'Kemarin';
  if (days < 7) return '7 hari terakhir';
  return 'Lebih lama';
}
