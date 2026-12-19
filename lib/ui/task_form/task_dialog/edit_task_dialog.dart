import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/user.dart';
import '../task_fields/description_standalone_field.dart';
import '../task_fields/estimate_standalone_field.dart';
import '../task_fields/priority_standalone_field.dart';
import '../task_fields/project_standalone_field.dart';
import '../task_fields/title_standalone_field.dart';
import '../task_fields/type_standalone_field.dart';
import '../view_model/task_form_view_model.dart';
import 'task_form_panel.dart';

/// Full-screen dialog for changing the details of [task]. Its schedule is
/// only explained, not offered, because one-time tasks move on the calendar
/// and a recurring pattern can't change. Closes with the changed task after
/// a successful save. Owns its view model, so that abandoned changes are
/// dropped with the dialog.
class EditTaskDialog extends StatefulWidget {
  const new({
    super.key,
    required this.taskRepository,
    required this.projectRepository,
    required this.user,
    required this.task,
  });

  final TaskRepository taskRepository;
  final ProjectRepository projectRepository;
  final User user;
  final Task task;

  @override
  State<EditTaskDialog> createState() => _EditTaskDialogState();
}

/// Creates the view model when the dialog opens and disposes it on close.
class _EditTaskDialogState extends State<EditTaskDialog> {
  late final TaskFormViewModel _viewModel = TaskFormViewModel(
    taskRepository: widget.taskRepository,
    projectRepository: widget.projectRepository,
    user: widget.user,
    startDate: widget.task.startDate,
    editedTask: widget.task,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(listenable: _viewModel, builder: _buildPanel),
      ),
    );
  }

  /// Returns the form filled with the task's fields: the title and
  /// description, a note on the schedule, then the priority and remaining
  /// details.
  Widget _buildPanel(BuildContext context, Widget? child) {
    final ThemeData theme = Theme.of(context);

    return TaskFormPanel(
      title: 'Edit task',
      viewModel: _viewModel,
      fields: <Widget>[
        TitleStandaloneField(
          initialValue: _viewModel.initialTitle,
          errorText: _viewModel.titleError,
          enabled: !_viewModel.isSaving,
          autofocus: false,
          onChanged: _viewModel.onTitleChanged,
        ),
        DescriptionStandaloneField(
          initialValue: _viewModel.initialDescription,
          enabled: !_viewModel.isSaving,
          onChanged: _viewModel.onDescriptionChanged,
        ),
        const SizedBox(height: 24),
        Text(
          _viewModel.editScheduleNote,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        PriorityStandaloneField(
          priority: _viewModel.priority,
          onChanged: _viewModel.selectPriority,
        ),
        const SizedBox(height: 12),
        EstimateStandaloneField(
          minutes: _viewModel.estimatedMinutes,
          options: TaskFormViewModel.estimateOptions,
          onChanged: _viewModel.selectEstimate,
        ),
        const Divider(height: 1),
        TypeStandaloneField(
          label: _viewModel.typeLabel,
          types: _viewModel.typeOptions,
          onChanged: _viewModel.selectType,
        ),
        const Divider(height: 1),
        ProjectStandaloneField(
          label: _viewModel.projectLabel,
          projects: _viewModel.projectOptions,
          onChanged: _viewModel.selectProject,
        ),
      ],
    );
  }
}
