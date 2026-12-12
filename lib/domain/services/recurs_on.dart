import '../models/recurrence_frequency.dart';
import '../models/task.dart';

/// Whether the recurring [task] repeats on [date]. Always false for one-time
/// tasks, whose day is stored instead, and for days before the start date.
/// Monthly tasks skip months that don't have the start date's day, such as
/// the 31st in April. Both dates must be without time of day.
bool recursOn(Task task, DateTime date) {
  final RecurrenceFrequency? recurrence = task.recurrence;
  if (recurrence == null || date.isBefore(task.startDate)) {
    return false;
  }
  return switch (recurrence) {
    RecurrenceFrequency.daily => true,
    RecurrenceFrequency.weekly => date.weekday == task.startDate.weekday,
    RecurrenceFrequency.monthly => date.day == task.startDate.day,
  };
}
