/// Timestamped note on a task (UC-06), such as an observation or handoff
/// instruction, written by the user with [authorId].
class const Comment({
  required this.id,
  required this.taskId,
  required this.authorId,
  required this.text,
  required this.createdAt,
}) {
  final String id;
  final String taskId;
  final String authorId;
  final String text;
  final DateTime createdAt;
}
