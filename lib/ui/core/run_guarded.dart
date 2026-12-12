import '../../data/repositories/repository_exception.dart';

/// Runs [action] and returns the message to show when it fails, or null when
/// it succeeds. Uses the message of a `RepositoryException`, and a generic one for
/// other errors, so that internals aren't shown to the user.
Future<String?> runGuarded(Future<void> Function() action) async {
  try {
    await action();
    return null;
  } on RepositoryException catch (exception) {
    return exception.message;
  } catch (_) {
    return 'Something went wrong. Please try again.';
  }
}
