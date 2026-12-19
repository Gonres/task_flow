/// A stored task type, in storage-neutral Dart types. Each DAO parses its
/// own rows into it.
class const TaskTypeDto({
  required this.id,
  required this.name,
  required this.colorHex,
}) {
  final String id;
  final String name;
  final String colorHex;
}
