/// Thrown by a repository with a message that is safe to show to the user,
/// such as when a change is not permitted or the server is offline.
class RepositoryException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'RepositoryException: $message';
}
