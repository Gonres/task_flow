/// A stored project, in storage-neutral Dart types. Kept apart from the
/// domain `Project` so that sync columns added later stay in the data
/// layer. Each DAO parses its own rows into it.
class const ProjectDto({
  required this.id,
  required this.name,
  required this.description,
  required this.isArchived,
}) {
  final String id;
  final String name;
  final String description;
  final bool isArchived;
}
