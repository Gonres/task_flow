import 'package:material_ui/material_ui.dart';

import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/user.dart';
import 'task_detail_screen.dart';

/// Opens the details of [scheduled] on its day for [user].
void openTaskDetailScreen(
  BuildContext context, {
  required ScheduledTask scheduled,
  required User user,
}) {
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) {
        return TaskDetailScreen(
          user: user,
          taskId: scheduled.task.id,
          date: scheduled.occurrence.date,
        );
      },
    ),
  );
}
