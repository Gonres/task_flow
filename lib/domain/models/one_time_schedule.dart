part of 'task_schedule.dart';

/// A task that happens once. Its day is stored as an occurrence, which can
/// be moved on the calendar, so the schedule itself never repeats.
final class OneTimeSchedule extends TaskSchedule {
  const new(super.startDate);

  @override
  DateTime? nextRepeatOnOrAfter(DateTime today) => null;

  @override
  bool _matches(DateTime date) => false;
}
