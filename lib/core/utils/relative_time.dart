import '../../features/accounts/utils/dates.dart';

/// "5 menit lalu", falling back to the date after a week.
String relativeTime(DateTime time, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(time);
  if (age.inMinutes < 1) return 'baru aja';
  if (age.inHours < 1) return '${age.inMinutes} menit lalu';
  if (age.inDays < 1) return '${age.inHours} jam lalu';
  if (age.inDays == 1) return 'kemarin';
  if (age.inDays < 7) return '${age.inDays} hari lalu';
  return formatDate(time);
}

/// "10.05", the Indonesian way of writing the time.
String clockTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}.'
    '${time.minute.toString().padLeft(2, '0')}';
