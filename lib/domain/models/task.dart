import 'escalation.dart';
import 'priority.dart';
import 'recurrence_frequency.dart';
import 'task_schedule.dart';

/// A unit of work recorded in the backlog. The task holds what the work is;
/// when it happens and how far it got lives in its occurrences, so that a
/// recurring task can be done on one day and missed on another.
class const Task({
  required this.id,
  required this.title,
  this.description = '',
  required this.priority,
  required this.estimatedMinutes,
  this.typeId,
  this.projectId,
  this.assigneeIds = const <String>[],
  this.recurrence,
  required this.startDate,
  required this.createdById,
  required this.createdAt,
  this.escalation,
}) {
  final String id;

  /// Short name shown on cards and in lists.
  final String title;

  /// Context or acceptance criteria; empty when the author added none.
  final String description;

  /// Current priority. Raised by the end-of-day rule for one-time tasks.
  final Priority priority;

  /// Expected effort, used for workload totals.
  final int estimatedMinutes;

  /// Kind of work, such as "Bug" or "Feature"; null until a type is picked.
  final String? typeId;

  /// Project the task belongs to; null for standalone tasks.
  final String? projectId;

  /// Team members responsible for the task.
  final List<String> assigneeIds;

  /// How often the task repeats; null for a one-time task.
  final RecurrenceFrequency? recurrence;

  /// Date of the first occurrence, without time of day.
  final DateTime startDate;

  /// User who recorded the task.
  final String createdById;

  final DateTime createdAt;

  /// Last time the end-of-day rule moved this task, or null when it never
  /// did.
  final Escalation? escalation;

  /// Whether the task repeats. One-time tasks are moved and escalated when
  /// missed, recurring ones are not.
  bool get isRecurring => recurrence != null;

  /// When the task happens, built from [recurrence] and [startDate].
  TaskSchedule get schedule {
    return TaskSchedule.of(recurrence: recurrence, startDate: startDate);
  }
}
