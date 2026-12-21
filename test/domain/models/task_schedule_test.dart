import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/task_schedule.dart';

/// Thursday 31 December 2026, the start of every schedule in these tests.
final DateTime _start = DateTime(2026, 12, 31);

/// The schedule with [recurrence] starting on [_start].
TaskSchedule _schedule(RecurrenceFrequency? recurrence) {
  return TaskSchedule.of(recurrence: recurrence, startDate: _start);
}

void main() {
  test('the factory picks the schedule of each recurrence', () {
    expect(_schedule(null), isA<OneTimeSchedule>());
    expect(_schedule(RecurrenceFrequency.daily), isA<DailySchedule>());
    expect(_schedule(RecurrenceFrequency.weekly), isA<WeeklySchedule>());
    expect(_schedule(RecurrenceFrequency.monthly), isA<MonthlySchedule>());
  });

  test('one-time schedules never repeat', () {
    final TaskSchedule schedule = _schedule(null);
    expect(schedule.repeatsOn(_start), isFalse);
    expect(schedule.nextRepeatOnOrAfter(_start), isNull);
  });

  test('nothing repeats before the start date', () {
    final TaskSchedule schedule = _schedule(RecurrenceFrequency.daily);
    expect(schedule.repeatsOn(DateTime(2026, 12, 30)), isFalse);
    expect(schedule.repeatsOn(_start), isTrue);
  });

  test('daily schedules repeat every day', () {
    final TaskSchedule schedule = _schedule(RecurrenceFrequency.daily);
    expect(schedule.repeatsOn(DateTime(2027, 1, 2)), isTrue);
    expect(schedule.repeatsOn(DateTime(2027, 3, 17)), isTrue);
  });

  test('weekly schedules repeat on the start weekday', () {
    final TaskSchedule schedule = _schedule(RecurrenceFrequency.weekly);
    expect(schedule.repeatsOn(DateTime(2027, 1, 7)), isTrue);
    expect(schedule.repeatsOn(DateTime(2027, 1, 8)), isFalse);
  });

  test('monthly schedules skip months without the start day', () {
    final TaskSchedule schedule = _schedule(RecurrenceFrequency.monthly);
    expect(schedule.repeatsOn(DateTime(2027, 1, 31)), isTrue);
    expect(schedule.repeatsOn(DateTime(2027, 2, 28)), isFalse);
    expect(schedule.repeatsOn(DateTime(2027, 3, 31)), isTrue);
  });

  test('the next repeat starts from the start date', () {
    final TaskSchedule schedule = _schedule(RecurrenceFrequency.weekly);
    expect(schedule.nextRepeatOnOrAfter(DateTime(2026, 12)), _start);
  });

  test('the next repeat skips to the next matching day', () {
    final TaskSchedule schedule = _schedule(RecurrenceFrequency.monthly);
    expect(
      schedule.nextRepeatOnOrAfter(DateTime(2027, 2)),
      DateTime(2027, 3, 31),
    );
  });

  test('monthly schedules after the 28th skip short months', () {
    final MonthlySchedule late = MonthlySchedule(_start);
    final MonthlySchedule early = MonthlySchedule(DateTime(2026, 12, 28));
    expect(late.skipsShortMonths, isTrue);
    expect(early.skipsShortMonths, isFalse);
  });
}
