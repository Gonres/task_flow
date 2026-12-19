import '../../dto/comment_dto.dart';

/// Reads and writes comments on tasks, so that the repository doesn't
/// depend on how or where rows are stored.
abstract interface class CommentDao {
  /// Emits the comments on the task with [taskId], oldest first, and again
  /// whenever one is added.
  Stream<List<CommentDto>> streamByTaskId(String taskId);

  /// Adds a comment by the current user to the task with [taskId].
  Future<void> insert({required String taskId, required String text});
}
