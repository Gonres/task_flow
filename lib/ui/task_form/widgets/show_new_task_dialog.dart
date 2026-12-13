import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task.dart';
import '../../../domain/models/user.dart';
import '../../core/widgets/repository_scope.dart';
import 'task_form_dialog.dart';

/// Opens the new task screen for [user], starting on [initialDate], and
/// confirms with a snack bar when a task was saved. Returns the saved task,
/// or null when the user closed the screen without saving.
Future<Task?> showNewTaskDialog(
  BuildContext context, {
  required User user,
  required DateTime initialDate,
}) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final Task? task = await Navigator.of(context).push<Task>(
    MaterialPageRoute<Task>(
      fullscreenDialog: true,
      builder: (BuildContext dialogContext) {
        return TaskFormDialog(
          taskRepository: RepositoryScope.tasksOf(context),
          projectRepository: RepositoryScope.projectsOf(context),
          user: user,
          initialDate: initialDate,
        );
      },
    ),
  );
  if (task != null) {
    messenger.showSnackBar(SnackBar(content: Text('Created "${task.title}"')));
  }
  return task;
}
