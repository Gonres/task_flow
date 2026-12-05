import 'month_names.dart';
import 'weekday_names.dart';

/// Returns [date] as weekday, day and month, e.g. "Thursday, 12 March".
String formatLongDate(DateTime date) {
  final String weekday = weekdayNames[date.weekday - 1];
  return '$weekday, ${date.day} ${monthNames[date.month - 1]}';
}
