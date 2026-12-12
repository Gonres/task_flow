/// Workflow stage of a task. Statuses are data rather than an enum, so that
/// teams can add custom ones, such as "In Review", next to the defaults.
class const TaskStatus({
  required this.id,
  required this.name,
  required this.order,
  this.isDone = false,
  this.isDefault = false,
}) {
  final String id;

  /// Name of the status as shown to the user.
  final String name;

  /// Position of the status in the workflow; lower comes first. Defaults are
  /// 10 apart so that custom statuses fit between them.
  final int order;

  /// Whether tasks in this status count as finished, so that the end-of-day
  /// rule leaves them alone.
  final bool isDone;

  /// Whether this is one of the built-in statuses that can't be removed.
  final bool isDefault;
}
