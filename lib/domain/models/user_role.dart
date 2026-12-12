/// What a team member may do (REQ-F07). Admins can do everything members
/// can, and also manage roles, projects and statuses.
enum UserRole {
  member('Member'),
  admin('Admin');

  const UserRole(this.label);

  /// Name of the role as shown to the user.
  final String label;
}
