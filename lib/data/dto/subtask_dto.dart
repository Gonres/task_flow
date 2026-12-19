/// A stored step of a task, in storage-neutral Dart types. Each DAO parses
/// its own rows into it.
class const SubtaskDto({
  required this.id,
  required this.taskId,
  required this.title,
  required this.isDone,
}) {
  final String id;
  final String taskId;
  final String title;
  final bool isDone;
}
