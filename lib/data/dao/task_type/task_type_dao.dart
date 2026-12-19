import '../../dto/task_type_dto.dart';

/// Reads the team's task types, so that the repository doesn't depend on
/// how or where rows are stored.
abstract interface class TaskTypeDao {
  /// Emits all types sorted by name, and again whenever one changes.
  Stream<List<TaskTypeDto>> streamAll();
}
