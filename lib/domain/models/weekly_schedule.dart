part of 'task_schedule.dart';

/// A task that repeats every week on its start date's weekday.
final class WeeklySchedule extends TaskSchedule {
  const new(super.startDate);

  @override
  bool _matches(DateTime date) => date.weekday == startDate.weekday;
}
