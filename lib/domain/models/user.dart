import 'user_role.dart';

/// A TaskFlow user, as returned by sign-in or the team's member list.
/// Sign-in doesn't know the role, so it starts as [UserRole.member] there;
/// the member list carries the real one.
class const User({
  required this.id,
  required this.email,
  required this.name,
  this.role = UserRole.member,
  this.isActive = true,
}) {
  final String id;
  final String email;
  final String name;
  final UserRole role;

  /// Whether the member is still on the team. Removed members stay in the
  /// list, so that their names still show on their comments and tasks, but
  /// can't be assigned or sign in.
  final bool isActive;

  bool get isAdmin => role == UserRole.admin;
}
