import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/services/recurs_on.dart';

/// A task starting on Thursday 31 December 2026 with [recurrence].
Task _task(RecurrenceFrequency? recurrence) {
  return Task(
    id: 't',
    title: 'Backup check',
    priority: Priority.low,
    estimatedMinutes: 15,
    recurrence: recurrence,
    startDate: DateTime(2026, 12, 31),
    createdById: 'u',
    createdAt: DateTime(2026, 12),
  );
}

void main() {
  test('one-time tasks never recur', () {
    expect(recursOn(_task(null), DateTime(2026, 12, 31)), isFalse);
  });

  test('nothing recurs before the start date', () {
    final Task task = _task(RecurrenceFrequency.daily);
    expect(recursOn(task, DateTime(2026, 12, 30)), isFalse);
    expect(recursOn(task, DateTime(2026, 12, 31)), isTrue);
  });

  test('daily tasks recur every day', () {
    final Task task = _task(RecurrenceFrequency.daily);
    expect(recursOn(task, DateTime(2027, 1, 2)), isTrue);
    expect(recursOn(task, DateTime(2027, 3, 17)), isTrue);
  });

  test('weekly tasks recur on the start weekday', () {
    final Task task = _task(RecurrenceFrequency.weekly);
    expect(recursOn(task, DateTime(2027, 1, 7)), isTrue);
    expect(recursOn(task, DateTime(2027, 1, 8)), isFalse);
  });

  test('monthly tasks skip months without the start day', () {
    final Task task = _task(RecurrenceFrequency.monthly);
    expect(recursOn(task, DateTime(2027, 1, 31)), isTrue);
    expect(recursOn(task, DateTime(2027, 2, 28)), isFalse);
    expect(recursOn(task, DateTime(2027, 3, 31)), isTrue);
  });
}
