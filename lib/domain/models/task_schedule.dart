import 'recurrence_frequency.dart';

part 'daily_schedule.dart';
part 'monthly_schedule.dart';
part 'one_time_schedule.dart';
part 'weekly_schedule.dart';

/// How far ahead [TaskSchedule.nextRepeatOnOrAfter] looks. A monthly task on
/// the 31st skips months without one, so a few months are always enough;
/// a year leaves room for any pattern.
const int _maxDaysAhead = 366;

/// When a task happens. Created only by [TaskSchedule.of], so that the
/// mapping from a task's recurrence to its rule lives in one place and
/// callers never branch on the frequency themselves. Sealed, so that a
/// `switch` over the subclasses must handle every kind of schedule.
sealed class const TaskSchedule(this.startDate) {
  /// Returns the schedule for a task with [recurrence] starting on
  /// [startDate]: a [OneTimeSchedule] when [recurrence] is null, otherwise
  /// the rule of that frequency. [startDate] must be without time of day.
  factory of({
    required RecurrenceFrequency? recurrence,
    required DateTime startDate,
  }) {
    return switch (recurrence) {
      null => OneTimeSchedule(startDate),
      RecurrenceFrequency.daily => DailySchedule(startDate),
      RecurrenceFrequency.weekly => WeeklySchedule(startDate),
      RecurrenceFrequency.monthly => MonthlySchedule(startDate),
    };
  }

  /// Day of a one-time task, or first day of a recurring one.
  final DateTime startDate;

  /// Whether a repetition of the task falls on [date]. Always false before
  /// the start date and for one-time tasks, whose day is stored instead
  /// because it can be moved. [date] must be without time of day.
  bool repeatsOn(DateTime date) {
    return !date.isBefore(startDate) && _matches(date);
  }

  /// Returns the first day on or after [today] on which the task repeats,
  /// or null when it doesn't repeat within a year. [today] must be without
  /// time of day.
  DateTime? nextRepeatOnOrAfter(DateTime today) {
    for (int offset = 0; offset < _maxDaysAhead; offset++) {
      final DateTime day = DateTime(
        today.year,
        today.month,
        today.day + offset,
      );
      if (repeatsOn(day)) {
        return day;
      }
    }
    return null;
  }

  /// Whether [date], on or after the start date, fits the rule of this
  /// schedule.
  bool _matches(DateTime date);
}
