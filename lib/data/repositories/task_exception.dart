/// Thrown by a `TaskRepository` with a message that is safe to show to the
/// user, such as when a change is not permitted or the server is offline.
class TaskException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'TaskException: $message';
}
