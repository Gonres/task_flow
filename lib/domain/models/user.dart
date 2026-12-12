import 'user_role.dart';

/// A TaskFlow user, as returned by sign-in or the team's member list.
/// Sign-in doesn't know the role, so it starts as [UserRole.member] there;
/// the member list carries the real one.
class const User({
  required this.id,
  required this.email,
  required this.name,
  this.role = UserRole.member,
}) {
  final String id;
  final String email;
  final String name;
  final UserRole role;

  bool get isAdmin => role == UserRole.admin;
}
