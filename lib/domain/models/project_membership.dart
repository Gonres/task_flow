/// That the user with [userId] belongs to the project with [projectId].
/// Members see the tasks of their projects and can be assigned to them;
/// admins add and remove members.
class const ProjectMembership({required this.projectId, required this.userId}) {
  final String projectId;
  final String userId;
}
