import '../../../domain/models/user.dart';

/// Contract for authentication. The view model depends only on this, so the
/// backend (Firebase, REST API, fake) can be swapped freely.
abstract class AuthRepository {
  /// Signs in with [email] and [password] and returns the signed-in user.
  /// Throws an `AuthException` when the credentials are rejected.
  Future<User> signInWithEmail({
    required String email,
    required String password,
  });

  /// Creates an account with [email] and [password] and stores [name] in the
  /// user's profile. Returns the signed-in user, or null when the backend
  /// first requires the user to confirm the email address through a link sent
  /// to it. Throws an `AuthException` when the email is already registered or
  /// the password is rejected.
  Future<User?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  });

  /// Returns the user whose session was saved on this device by an earlier
  /// sign-in, or null when nobody is signed in. Lets the app skip the login
  /// screen on start until the user signs out.
  Future<User?> getCurrentUser();

  /// Signs the current user out, so that the next start needs their
  /// password again.
  Future<void> signOut();
}
