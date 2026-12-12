import 'month_names.dart';

/// Returns how long ago [time] was compared to [now], the way comments show
/// it: "just now", "5m ago", "3h ago", "Yesterday" or a date such as
/// "12 Mar".
String formatRelativeTime(DateTime time, DateTime now) {
  final Duration age = now.difference(time);
  if (age.inMinutes < 1) {
    return 'just now';
  }
  if (age.inHours < 1) {
    return '${age.inMinutes}m ago';
  }
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime day = DateTime(time.year, time.month, time.day);
  if (day == today) {
    return '${age.inHours}h ago';
  }
  if (day == DateTime(now.year, now.month, now.day - 1)) {
    return 'Yesterday';
  }
  return '${time.day} ${monthNames[time.month - 1].substring(0, 3)}';
}
