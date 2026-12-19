/// A stored team member profile, in storage-neutral Dart types. Each DAO
/// parses its own rows into it.
class const MemberDto({
  required this.id,
  required this.email,
  required this.fullName,
  required this.role,
  required this.isActive,
}) {
  final String id;
  final String email;
  final String fullName;

  /// Name of a `UserRole` value, such as `admin`.
  final String role;
  final bool isActive;
}
