/// A stored project membership, in storage-neutral Dart types. Each DAO
/// parses its own rows into it.
class const ProjectMembershipDto({
  required this.projectId,
  required this.userId,
}) {
  final String projectId;
  final String userId;
}
