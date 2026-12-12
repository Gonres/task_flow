/// An initiative that groups related tasks (REQ-F01.1). Archived projects
/// stay attached to their tasks but aren't offered for new ones.
class const Project({
  required this.id,
  required this.name,
  this.description = '',
  this.isArchived = false,
}) {
  final String id;
  final String name;
  final String description;
  final bool isArchived;
}
