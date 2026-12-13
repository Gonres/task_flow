import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../../domain/models/recurrence_frequency.dart';
import '../../../domain/models/task.dart';
import '../../core/format/format_minutes.dart';
import '../../core/format/format_priority.dart';
import '../../core/theme/priority_color.dart';

/// Card of one task: its project and type, priority, title, estimate and, for
/// recurring tasks, how often it repeats. Tasks moved by the end-of-day rule
/// show an arrow before the priority and [escalationNote] under the title.
/// Finished tasks have their title struck through. [scheduleNote] says when
/// the task is scheduled, for lists that mix days.
class TaskTile extends StatelessWidget {
  const new({
    super.key,
    required this.task,
    required this.isDone,
    this.projectName,
    this.typeName,
    this.escalationNote,
    this.scheduleNote,
    required this.onTap,
    this.onLongPress,
  });

  final Task task;
  final bool isDone;

  /// Name of the task's project, shown above the title, or null for a
  /// standalone task.
  final String? projectName;

  /// Name of the task's type, shown next to the project, or null when it
  /// has none.
  final String? typeName;

  /// Says where the task was moved from, such as "Moved from yesterday · was
  /// Medium", or null when it wasn't moved to this day.
  final String? escalationNote;

  /// When the task is scheduled, such as "Tomorrow · In Progress", or null
  /// when the list already shows the day.
  final String? scheduleNote;
  final VoidCallback onTap;

  /// Opens a quick action, or null when the list offers none.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color muted = theme.colorScheme.onSurfaceVariant;
    final TextStyle? metaStyle = theme.textTheme.bodySmall?.copyWith(
      color: muted,
    );
    final RecurrenceFrequency? recurrence = task.recurrence;
    final String? note = escalationNote;
    final Color priorityTint = priorityColor(task.priority, theme.brightness);
    final String projectAndType = <String?>[
      projectName,
      typeName,
    ].whereType<String>().join(' · ');

    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (projectAndType.isNotEmpty) ...<Widget>[
                Text(projectAndType, style: metaStyle),
                const SizedBox(height: 4),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        color: isDone ? muted : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    note == null
                        ? formatPriority(task.priority)
                        : '↑ ${formatPriority(task.priority)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: priorityTint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (note != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  note,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: priorityColor(Priority.medium, theme.brightness),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Icon(Icons.schedule_rounded, size: 16, color: muted),
                  const SizedBox(width: 4),
                  Text(formatMinutes(task.estimatedMinutes), style: metaStyle),
                  if (scheduleNote != null) ...<Widget>[
                    const SizedBox(width: 16),
                    Icon(Icons.event_rounded, size: 16, color: muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        scheduleNote!,
                        style: metaStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  if (recurrence != null) ...<Widget>[
                    const SizedBox(width: 16),
                    Icon(
                      Icons.repeat_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _recurrenceLabel(recurrence),
                      style: metaStyle?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _recurrenceLabel(RecurrenceFrequency recurrence) {
  return switch (recurrence) {
    RecurrenceFrequency.daily => 'Daily',
    RecurrenceFrequency.weekly => 'Weekly',
    RecurrenceFrequency.monthly => 'Monthly',
  };
}
