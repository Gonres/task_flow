import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../../domain/models/subtask.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../core/theme/priority_color.dart';
import '../../core/widgets/member_picker_dialog.dart';
import '../../core/widgets/repository_scope.dart';
import '../../core/widgets/show_confirm_dialog.dart';
import '../../core/widgets/status_picker_dialog.dart';
import '../../task_form/task_dialog/show_edit_task_dialog.dart';
import '../comments/comment_list.dart';
import '../subtasks/subtask_list.dart';
import '../view_model/task_detail_view_model.dart';
import 'add_item_standalone_field.dart';
import 'task_properties_panel.dart';
import 'task_unavailable_placeholder.dart';

/// Full-screen details of one task on one day (M-04): status, priority,
/// schedule, assignees (UC-02), subtasks (UC-05) and comments (UC-06), with
/// a comment input pinned above the keyboard. Owns its view model.
class TaskDetailScreen extends StatefulWidget {
  const new({
    super.key,
    required this.user,
    required this.taskId,
    required this.date,
  });

  static const Key menuKey = Key('taskDetailMenu');

  final User user;
  final String taskId;

  /// Day of the occurrence whose status the screen shows.
  final DateTime date;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

/// Creates the view model when the screen opens and disposes it on close.
class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late final TaskDetailViewModel _viewModel = TaskDetailViewModel(
    taskRepository: RepositoryScope.tasksOf(context),
    memberRepository: RepositoryScope.membersOf(context),
    projectRepository: RepositoryScope.projectsOf(context),
    user: widget.user,
    taskId: widget.taskId,
    date: widget.date,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Task'),
          actions: <Widget>[
            ListenableBuilder(
              listenable: _viewModel,
              builder: (BuildContext context, Widget? child) {
                return _buildMenu(context);
              },
            ),
          ],
        ),
        body: ListenableBuilder(listenable: _viewModel, builder: _buildBody),
      ),
    );
  }

  /// Returns the Edit and Delete menu, with only the actions the user may
  /// take, or nothing when they may take none.
  Widget _buildMenu(BuildContext context) {
    final Task? task = _viewModel.task;
    if (task == null || (!_viewModel.canEdit && !_viewModel.canDelete)) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<VoidCallback>(
      key: TaskDetailScreen.menuKey,
      tooltip: 'Task actions',
      onSelected: (VoidCallback action) => action(),
      itemBuilder: (BuildContext menuContext) {
        return <PopupMenuEntry<VoidCallback>>[
          if (_viewModel.canEdit)
            PopupMenuItem<VoidCallback>(
              value: () =>
                  showEditTaskDialog(context, task: task, user: widget.user),
              child: const Text('Edit'),
            ),
          if (_viewModel.canDelete)
            PopupMenuItem<VoidCallback>(
              value: () => _deleteTask(context, task),
              child: const Text('Delete'),
            ),
        ];
      },
    );
  }

  /// Asks before deleting [task], deletes it and closes the screen.
  Future<void> _deleteTask(BuildContext context, Task task) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete "${task.title}"?',
      message: task.isRecurring
          ? 'All its days, subtasks and comments are deleted for everyone.'
          : 'Its subtasks and comments are deleted for everyone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await _viewModel.deleteTask();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text('Deleted "${task.title}"')));
    navigator.pop();
  }

  /// Returns the loading, unavailable or loaded state of the task.
  Widget _buildBody(BuildContext context, Widget? child) {
    final String? loadError = _viewModel.loadError;
    final Task? task = _viewModel.task;
    if (loadError != null) {
      return TaskUnavailablePlaceholder(message: loadError);
    }
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (task == null) {
      return const TaskUnavailablePlaceholder(
        message: 'This task is no longer scheduled on this day.',
      );
    }
    return Column(
      children: <Widget>[
        Expanded(child: _buildDetails(context, task)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: AddItemStandaloneField(
              hintText: 'Write a comment',
              icon: Icons.send_rounded,
              onSubmitted: (String text) {
                return _report(_viewModel.addComment(text));
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Returns the scrolling part: title, description, properties, subtasks
  /// and comments.
  Widget _buildDetails(BuildContext context, Task task) {
    final ThemeData theme = Theme.of(context);
    final String? escalationNote = _viewModel.escalationNote;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: <Widget>[
        Text(task.title, style: theme.textTheme.headlineSmall),
        if (escalationNote != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            escalationNote,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: priorityColor(Priority.medium, theme.brightness),
            ),
          ),
        ],
        if (task.description.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            task.description,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (!_viewModel.canEdit) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'You can comment, but only the task’s assignees, its creator '
            'and admins can change it.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 16),
        TaskPropertiesPanel(
          task: task,
          status: _viewModel.status,
          scheduleLabel: _viewModel.scheduleLabel,
          typeName: _viewModel.typeName,
          projectName: _viewModel.projectName,
          assigneeNames: _viewModel.assigneeNames,
          onStatusTap: _viewModel.canEdit ? () => _pickStatus(context) : null,
          onAssigneesTap: _viewModel.canAssign
              ? () => _pickAssignees(context, task)
              : null,
        ),
        const Divider(height: 32),
        SubtaskList(
          subtasks: _viewModel.subtasks,
          doneCount: _viewModel.doneSubtaskCount,
          canEdit: _viewModel.canEdit,
          onToggle: (Subtask subtask) =>
              _report(_viewModel.toggleSubtask(subtask)),
          onAdd: (String title) => _report(_viewModel.addSubtask(title)),
        ),
        const Divider(height: 32),
        CommentList(
          comments: _viewModel.comments,
          authorName: _viewModel.memberName,
          ageOf: _viewModel.commentAge,
        ),
      ],
    );
  }

  /// Offers the workflow statuses and moves the task on this day.
  Future<void> _pickStatus(BuildContext context) async {
    final TaskStatus? current = _viewModel.status;
    final TaskStatus? picked = await showModalBottomSheet<TaskStatus>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) {
        return StatusPickerDialog(
          taskTitle: _viewModel.task?.title ?? '',
          statuses: _viewModel.statuses,
          selectedStatusId: current?.id ?? '',
        );
      },
    );
    if (picked != null && picked.id != current?.id) {
      await _report(_viewModel.changeStatus(picked));
    }
  }

  /// Offers the people who can work on the task and replaces its
  /// assignees.
  Future<void> _pickAssignees(BuildContext context, Task task) async {
    final List<String>? picked = await showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return MemberPickerDialog(
          title: 'Assignees',
          members: _viewModel.assignableMembers,
          selectedIds: task.assigneeIds,
        );
      },
    );
    if (picked != null) {
      await _report(_viewModel.updateAssignees(picked));
    }
  }

  /// Waits for [result] and shows its error in a snack bar. Returns whether
  /// it succeeded, so that inputs know whether to clear.
  Future<bool> _report(Future<String?> result) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await result;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
    return error == null;
  }
}
