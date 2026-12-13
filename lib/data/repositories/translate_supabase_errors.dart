import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'repository_exception.dart';

/// Runs [request] and turns Supabase failures into `RepositoryException`s
/// with messages that are safe to show. Errors raised on purpose by the
/// TaskFlow database functions keep their own message, because they are
/// written for users, such as "A task needs at least one assignee".
Future<T> translateSupabaseErrors<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on Exception catch (exception) {
    throw _translate(exception);
  }
}

/// Returns [stream] with Supabase failures turned into
/// `RepositoryException`s, like [translateSupabaseErrors] does for single
/// requests, so that live lists fail with a message the screen can show.
/// Drops the errors of the live-update channel, such as a slow first
/// connection: the list has already loaded, and Supabase reconnects and
/// reloads it on its own, so reporting them would only show a false
/// "can't reach the server" over data that is there.
Stream<T> translateSupabaseStreamErrors<T>(Stream<T> stream) {
  return stream.transform(
    StreamTransformer<T, T>.fromHandlers(handleError: _forwardTranslated),
  );
}

/// Passes [error] on as a `RepositoryException`, unless it only says that
/// live updates are briefly unavailable.
void _forwardTranslated<T>(
  Object error,
  StackTrace stackTrace,
  EventSink<T> sink,
) {
  if (error is RealtimeSubscribeException) {
    return;
  }
  sink.addError(_translate(error), stackTrace);
}

const String _offlineMessage =
    "Can't reach the server. Check your connection and try again.";

/// Returns [error] as a `RepositoryException` with a safe message.
RepositoryException _translate(Object error) {
  if (error is RepositoryException) {
    return error;
  }
  if (error is PostgrestException) {
    return RepositoryException(_messageFor(error));
  }
  return const RepositoryException(_offlineMessage);
}

/// Returns the user-facing message for [exception], based on its Postgres
/// error code.
String _messageFor(PostgrestException exception) {
  switch (exception.code) {
    case 'P0001':
      return exception.message;
    case 'PGRST205':
    case '42P01':
    case 'PGRST202':
    case '42883':
      return 'The database isn’t set up yet. Run the TaskFlow migrations '
          'in Supabase and restart the app.';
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
