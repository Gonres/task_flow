/// A stored comment on a task, in storage-neutral Dart types. Each DAO
/// parses its own rows into it.
class const CommentDto({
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
