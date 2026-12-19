import '../../../domain/models/user.dart';
import 'auth_exception.dart';
import 'auth_repository.dart';

/// In-memory implementation for development until a real backend exists.
/// Accepts any valid email with the password `password123`. Every call waits
/// for [delay] to simulate network latency.
class FakeAuthRepository implements AuthRepository {
  new({this.delay = const Duration(seconds: 1)});

  final Duration delay;

  static const String _validPassword = 'password123';

  /// Returns a user named after the local part of [email] when [password] is
  /// `password123`, otherwise throws an `AuthException`.
  @override
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(delay);
    if (password != _validPassword) {
      throw const AuthException('Incorrect email or password.');
    }
    return User(id: 'user-1', email: email, name: email.split('@').first);
  }

  /// Returns a new signed-in user named [name], as if email confirmation were
  /// turned off. Doesn't remember the account, so signing in later still
  /// needs `password123`.
  @override
  Future<User?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(delay);
    return User(id: 'user-2', email: email, name: name);
  }

  /// Returns null, because the fake keeps no session between starts.
  @override
  Future<User?> getCurrentUser() async {
    return null;
  }

  /// Does nothing but wait, because the fake keeps no session.
  @override
  Future<void> signOut() async {
    await Future<void>.delayed(delay);
  }
}
