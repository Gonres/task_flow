import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task.dart';
import '../../../domain/models/user.dart';
import '../../core/widgets/repository_scope.dart';
import 'task_form_dialog.dart';

/// Opens the task screen to change [task] for [user], and confirms with a
/// snack bar when the changes were saved. Returns the changed task, or null
/// when the user closed the screen without saving.
Future<Task?> showEditTaskDialog(
  BuildContext context, {
  required Task task,
  required User user,
}) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final Task? saved = await Navigator.of(context).push<Task>(
    MaterialPageRoute<Task>(
      fullscreenDialog: true,
      builder: (BuildContext dialogContext) {
        return TaskFormDialog(
          taskRepository: RepositoryScope.tasksOf(context),
          projectRepository: RepositoryScope.projectsOf(context),
          user: user,
          initialDate: task.startDate,
          editedTask: task,
        );
      },
    ),
  );
  if (saved != null) {
    messenger.showSnackBar(const SnackBar(content: Text('Changes saved')));
  }
  return saved;
}
