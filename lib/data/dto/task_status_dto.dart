/// A stored workflow status, in storage-neutral Dart types. Each DAO parses
/// its own rows into it.
class const TaskStatusDto({
  required this.id,
  required this.name,
  required this.sortOrder,
  required this.isDone,
  required this.isDefault,
}) {
  final String id;
  final String name;
  final int sortOrder;
  final bool isDone;
  final bool isDefault;
}
