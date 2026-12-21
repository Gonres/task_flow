import '../../../domain/models/task_schedule.dart';
import 'format_long_date.dart';
import 'month_names.dart';
import 'weekday_names.dart';

/// Returns one sentence saying when a task with [schedule] appears, such as
/// "Every Thursday from 12 March". Monthly schedules mention skipped months,
/// so that a task on the 31st doesn't surprise the user in April.
String formatScheduleSummary(TaskSchedule schedule) {
  final DateTime start = schedule.startDate;
  final String from = '${start.day} ${monthNames[start.month - 1]}';
  return switch (schedule) {
    OneTimeSchedule() => 'Once, on ${formatLongDate(start)}',
    DailySchedule() => 'Every day from $from',
    WeeklySchedule() => 'Every ${weekdayNames[start.weekday - 1]} from $from',
    MonthlySchedule() => _formatMonthly(schedule, from),
  };
}

/// Summary of the monthly [schedule] starting [from], with a note about
/// skipped months when its day doesn't exist in every month.
String _formatMonthly(MonthlySchedule schedule, String from) {
  final String summary =
      'On day ${schedule.startDate.day} of every month from $from';
  if (schedule.skipsShortMonths) {
    return '$summary, skipping months without that day';
  }
  return summary;
}
