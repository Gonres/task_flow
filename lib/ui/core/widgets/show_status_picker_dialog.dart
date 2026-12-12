import 'package:material_ui/material_ui.dart';

import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import 'status_picker_dialog.dart';

/// Lets the user pick another status for [scheduled] from [statuses].
/// Returns the picked status, or null when the sheet was dismissed or the
/// current status was picked again.
Future<TaskStatus?> showStatusPickerDialog(
  BuildContext context, {
  required ScheduledTask scheduled,
  required List<TaskStatus> statuses,
}) async {
  final String currentId = scheduled.occurrence.statusId;
  final TaskStatus? picked = await showModalBottomSheet<TaskStatus>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) {
      return StatusPickerDialog(
        taskTitle: scheduled.task.title,
        statuses: statuses,
        selectedStatusId: currentId,
      );
    },
  );
  return picked?.id == currentId ? null : picked;
}
