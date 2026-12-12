import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/project_repository.dart';
import '../../../data/repositories/task_repository.dart';

/// Makes the app's repositories available to every screen below it, so that
/// they don't have to be passed through login and sign-up to reach the
/// screens that use them. The repositories stay the same for the app's
/// lifetime, so lookups don't subscribe to changes and work from `initState`
/// and callbacks too.
class RepositoryScope extends InheritedWidget {
  const new({
    super.key,
    required this.taskRepository,
    required this.memberRepository,
    required this.projectRepository,
    required super.child,
  });

  final TaskRepository taskRepository;
  final MemberRepository memberRepository;
  final ProjectRepository projectRepository;

  static TaskRepository tasksOf(BuildContext context) {
    return _of(context).taskRepository;
  }

  static MemberRepository membersOf(BuildContext context) {
    return _of(context).memberRepository;
  }

  static ProjectRepository projectsOf(BuildContext context) {
    return _of(context).projectRepository;
  }

  /// Returns the nearest scope above [context]. Fails when there is none,
  /// because the screens that call this can't work without repositories.
  static RepositoryScope _of(BuildContext context) {
    final RepositoryScope? scope = context
        .getInheritedWidgetOfExactType<RepositoryScope>();
    assert(scope != null, 'No RepositoryScope above this widget.');
    return scope!;
  }

  @override
  bool updateShouldNotify(RepositoryScope oldWidget) {
    return taskRepository != oldWidget.taskRepository ||
        memberRepository != oldWidget.memberRepository ||
        projectRepository != oldWidget.projectRepository;
  }
}
