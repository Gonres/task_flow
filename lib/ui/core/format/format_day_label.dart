import 'month_names.dart';
import 'weekday_names.dart';

/// Returns [date] relative to [today] when close, as "Yesterday", "Today" or
/// "Tomorrow", and otherwise as a short date such as "Tue 15 Dec", with the
/// year added outside [today]'s year. Both dates must be without time of
/// day.
String formatDayLabel(DateTime date, DateTime today) {
  final DateTime tomorrow = DateTime(today.year, today.month, today.day + 1);
  final DateTime yesterday = DateTime(today.year, today.month, today.day - 1);
  if (date == today) {
    return 'Today';
  }
  if (date == tomorrow) {
    return 'Tomorrow';
  }
  if (date == yesterday) {
    return 'Yesterday';
  }
  final String weekday = weekdayNames[date.weekday - 1].substring(0, 3);
  final String month = monthNames[date.month - 1].substring(0, 3);
  final String label = '$weekday ${date.day} $month';
  return date.year == today.year ? label : '$label ${date.year}';
}
