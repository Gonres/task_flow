import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task_status.dart';

/// Sheet listing the workflow [statuses] with a check next to the one with
/// [selectedStatusId]. Closes with the tapped status.
class StatusPickerDialog extends StatelessWidget {
  const new({
    super.key,
    required this.taskTitle,
    required this.statuses,
    required this.selectedStatusId,
  });

  final String taskTitle;
  final List<TaskStatus> statuses;
  final String selectedStatusId;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Move to',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  taskTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
          for (final TaskStatus status in statuses)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(status.name),
              trailing: status.id == selectedStatusId
                  ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                  : null,
              onTap: () => Navigator.of(context).pop(status),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
