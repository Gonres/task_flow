import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    hide AuthException, User;

import '../../../domain/models/user.dart';
import 'auth_exception.dart';
import 'auth_repository.dart';

/// Signs in through Supabase Auth. Translates Supabase errors into
/// `AuthException`s with messages that are safe to show to the user.
class SupabaseAuthRepository implements AuthRepository {
  new({required this._client, required this._redirectUrl});

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  /// Deep link that the email confirmation link returns to.
  final String _redirectUrl;

  /// Signs in with Supabase's email provider. Throws an `AuthException` when
  /// the credentials are wrong, the email isn't confirmed yet, or the server
  /// can't be reached.
  @override
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      final Session? session = response.session;
      if (session == null) {
        throw const AuthException('Sign-in failed. Please try again.');
      }
      await _refuseRemovedMember(session.user.id);
      return _toUser(session);
    } on AuthApiException catch (exception) {
      throw AuthException(_messageForCode(exception.code, exception.message));
    } on AuthRetryableFetchException {
      throw const AuthException(_offlineMessage);
    }
  }

  /// Returns the user of the session that `Supabase.initialize` restored from
  /// the device, or null when there's none or an admin removed the member
  /// from the team, in which case the session is ended. Keeps the session
  /// when the removal can't be checked, such as when offline, because the
  /// database still guards the data.
  @override
  Future<User?> getCurrentUser() async {
    final Session? session = _auth.currentSession;
    if (session == null) {
      return null;
    }
    try {
      await _refuseRemovedMember(session.user.id);
    } on AuthException {
      return null;
    } on Exception catch (exception) {
      debugPrint('Could not check the restored member: $exception');
    }
    return _toUser(session);
  }

  /// Ends the session on this device. Throws an `AuthException` when the
  /// server can't be reached.
  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthRetryableFetchException {
      throw const AuthException(_offlineMessage);
    }
  }

  /// Signs out again and throws an `AuthException` when an admin removed the
  /// member with [userId] from the team, because the database no longer
  /// shows them any team data. Lets sign-in through when the profile can't
  /// be read, such as before the `remove_members` migration; the database
  /// still guards the data.
  Future<void> _refuseRemovedMember(String userId) async {
    Map<String, dynamic>? profile;
    try {
      profile = await _client
          .from('profiles')
          .select('is_active')
          .eq('id', userId)
          .maybeSingle();
    } on PostgrestException {
      return;
    }
    if (profile?['is_active'] == false) {
      await _auth.signOut();
      throw const AuthException(_removedMessage);
    }
  }

  /// Creates the account in Supabase with [name] stored as `full_name` in the
  /// user metadata. The confirmation email links back into the app through
  /// the redirect URL.
  @override
  Future<User?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _auth.signUp(
        email: email,
        password: password,
        data: <String, Object>{'full_name': name},
        emailRedirectTo: _redirectUrl,
      );
      return _signedUpUser(response);
    } on AuthWeakPasswordException {
      throw const AuthException(_weakPasswordMessage);
    } on AuthApiException catch (exception) {
      throw AuthException(_messageForCode(exception.code, exception.message));
    } on AuthRetryableFetchException {
      throw const AuthException(_offlineMessage);
    }
  }

  /// Returns the user of a sign-up [response], or null when the email still
  /// needs to be confirmed. Throws an `AuthException` when the email is
  /// taken: with confirmation on, Supabase hides that by returning a user
  /// without identities instead of an error.
  static User? _signedUpUser(AuthResponse response) {
    if (response.session != null) {
      return _toUser(response.session!);
    }
    if (response.user?.identities?.isEmpty ?? false) {
      throw const AuthException(_emailTakenMessage);
    }
    return null;
  }

  static const String _removedMessage =
      'This account was removed from the team. Ask an admin to restore it.';

  static const String _offlineMessage =
      "Can't reach the server. Check your connection and try again.";
  static const String _emailTakenMessage =
      'An account with this email already exists.';
  static const String _weakPasswordMessage =
      'Choose a stronger password with letters and numbers.';

  /// Returns a user-facing message for the Supabase error [code], falling
  /// back to Supabase's own [message] for codes without a custom text.
  static String _messageForCode(String? code, String message) {
    switch (code) {
      case 'invalid_credentials':
        return 'Incorrect email or password.';
      case 'email_not_confirmed':
        return 'Confirm your email address before signing in.';
      case 'user_already_exists':
      case 'email_exists':
        return _emailTakenMessage;
      case 'weak_password':
        return _weakPasswordMessage;
      case 'over_request_rate_limit':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return message;
    }
  }

  /// Converts the Supabase user of [session] to the app's user. Takes the name
  /// from the `full_name` or `name` profile metadata, or from the local part
  /// of the email when there's none.
  static User _toUser(Session session) {
    final String email = session.user.email ?? '';
    final Object? name =
        session.user.userMetadata?['full_name'] ??
        session.user.userMetadata?['name'];
    return User(
      id: session.user.id,
      email: email,
      name: name is String && name.isNotEmpty ? name : email.split('@').first,
    );
  }
}
