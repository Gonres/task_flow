part of 'task_schedule.dart';

/// A task that repeats every day from its start date.
final class DailySchedule extends TaskSchedule {
  const new(super.startDate);

  @override
  bool _matches(DateTime date) => true;
}
