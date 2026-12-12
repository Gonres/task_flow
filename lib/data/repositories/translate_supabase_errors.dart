import 'package:supabase_flutter/supabase_flutter.dart';

import 'repository_exception.dart';

/// Runs [request] and turns Supabase failures into `RepositoryException`s
/// with messages that are safe to show. Errors raised on purpose by the
/// TaskFlow database functions keep their own message, because they are
/// written for users, such as "A task needs at least one assignee".
Future<T> translateSupabaseErrors<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on PostgrestException catch (exception) {
    throw RepositoryException(_messageFor(exception));
  } on Exception {
    throw const RepositoryException(
      "Can't reach the server. Check your connection and try again.",
    );
  }
}

/// Returns the user-facing message for [exception], based on its Postgres
/// error code.
String _messageFor(PostgrestException exception) {
  switch (exception.code) {
    case 'P0001':
      return exception.message;
    case '42501':
      return "You don't have permission to do that.";
    case '23503':
      return 'Something this refers to no longer exists.';
    case '23505':
      return 'That name is already taken.';
    case '23514':
      return 'Some details are invalid.';
    default:
      return 'The change could not be saved. Please try again.';
  }
}
