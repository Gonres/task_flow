import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/task_repository.dart';

/// Makes the [TaskRepository] available to every screen below it, so that it
/// doesn't have to be passed through login and sign-up to reach the screens
/// that work with tasks.
class TaskRepositoryScope extends InheritedWidget {
  const new({super.key, required this.repository, required super.child});

  final TaskRepository repository;

  /// Returns the repository of the nearest scope above [context]. Fails when
  /// there is none, because every task screen needs one.
  static TaskRepository of(BuildContext context) {
    final TaskRepositoryScope? scope = context
        .dependOnInheritedWidgetOfExactType<TaskRepositoryScope>();
    assert(scope != null, 'No TaskRepositoryScope above this widget.');
    return scope!.repository;
  }

  @override
  bool updateShouldNotify(TaskRepositoryScope oldWidget) {
    return repository != oldWidget.repository;
  }
}
