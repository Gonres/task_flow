part of 'task_schedule.dart';

/// A task that repeats every month on its start date's day of the month.
/// Months without that day, such as the 31st in April, are skipped rather
/// than moved to the month's last day.
final class MonthlySchedule extends TaskSchedule {
  const new(super.startDate);

  /// Whether some months are skipped, because the start day comes after the
  /// 28th and so doesn't exist in every month.
  bool get skipsShortMonths => startDate.day > 28;

  @override
  bool _matches(DateTime date) => date.day == startDate.day;
}
