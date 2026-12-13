/// Kind of work a task is, such as "Bug" or "Feature", used to categorize
/// and filter tasks. The team's types are stored data, so adding one needs
/// no code change.
class const TaskType({
  required this.id,
  required this.name,
  required this.colorHex,
}) {
  final String id;
  final String name;

  /// Colour of the type's label as `#RRGGBB`.
  final String colorHex;
}
