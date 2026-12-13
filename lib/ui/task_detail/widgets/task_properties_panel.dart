import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task.dart';
import '../../../domain/models/task_status.dart';
import '../../core/format/format_minutes.dart';
import '../../core/format/format_priority.dart';
import '../../core/theme/priority_color.dart';
import '../../core/widgets/form_row_tile.dart';

/// Rows with the task's status on the shown day, priority, schedule,
/// estimate, type, project and assignees. Status and assignees can be changed by
/// tapping when their callbacks are given.
class TaskPropertiesPanel extends StatelessWidget {
  const new({
    super.key,
    required this.task,
    required this.status,
    required this.scheduleLabel,
    required this.typeName,
    required this.projectName,
    required this.assigneeNames,
    required this.onStatusTap,
    required this.onAssigneesTap,
  });

  static const Key statusRowKey = Key('taskDetailStatusRow');
  static const Key assigneesRowKey = Key('taskDetailAssigneesRow');

  final Task task;

  /// Status on the shown day, or null while statuses are loading.
  final TaskStatus? status;
  final String scheduleLabel;

  /// Name of the task's type, or "None".
  final String typeName;

  /// Name of the task's project, or "None".
  final String projectName;
  final List<String> assigneeNames;

  /// Changes the status, or null when the user may not.
  final VoidCallback? onStatusTap;

  /// Changes the assignees, or null when the user may not.
  final VoidCallback? onAssigneesTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      children: <Widget>[
        FormRowTile(
          key: statusRowKey,
          icon: Icons.view_kanban_outlined,
          label: 'Status',
          value: status?.name ?? '…',
          valueColor: onStatusTap == null ? null : theme.colorScheme.primary,
          onTap: onStatusTap,
        ),
        FormRowTile(
          icon: Icons.flag_outlined,
          label: 'Priority',
          value: formatPriority(task.priority),
          valueColor: priorityColor(task.priority, theme.brightness),
        ),
        FormRowTile(
          icon: Icons.calendar_today_outlined,
          label: 'Scheduled',
          value: scheduleLabel,
        ),
        FormRowTile(
          icon: Icons.schedule_rounded,
          label: 'Estimate',
          value: formatMinutes(task.estimatedMinutes),
        ),
        FormRowTile(icon: Icons.sell_outlined, label: 'Type', value: typeName),
        FormRowTile(
          icon: Icons.folder_outlined,
          label: 'Project',
          value: projectName,
        ),
        FormRowTile(
          key: assigneesRowKey,
          icon: Icons.people_outline_rounded,
          label: 'Assignees',
          value: assigneeNames.isEmpty ? 'Nobody' : assigneeNames.join(', '),
          valueColor: onAssigneesTap == null ? null : theme.colorScheme.primary,
          onTap: onAssigneesTap,
        ),
      ],
    );
  }
}
