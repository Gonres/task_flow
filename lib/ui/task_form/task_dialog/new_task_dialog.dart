import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/user.dart';
import '../task_fields/description_standalone_field.dart';
import '../task_fields/estimate_standalone_field.dart';
import '../task_fields/frequency_standalone_field.dart';
import '../task_fields/priority_standalone_field.dart';
import '../task_fields/project_standalone_field.dart';
import '../task_fields/recurrence_switch.dart';
import '../task_fields/start_date_standalone_field.dart';
import '../task_fields/title_standalone_field.dart';
import '../task_fields/type_standalone_field.dart';
import '../view_model/task_form_view_model.dart';
import 'task_form_panel.dart';

/// Full-screen dialog for recording a new task (UC-01), either once or on a
/// repeating schedule (UC-03). Closes with the stored task after a
/// successful save. Owns its view model, so that an abandoned draft is
/// dropped with the dialog.
class NewTaskDialog extends StatefulWidget {
  const new({
    super.key,
    required this.taskRepository,
    required this.projectRepository,
    required this.user,
    required this.initialDate,
  });

  final TaskRepository taskRepository;
  final ProjectRepository projectRepository;
  final User user;

  /// Day the task starts on unless the user picks another one.
  final DateTime initialDate;

  @override
  State<NewTaskDialog> createState() => _NewTaskDialogState();
}

/// Creates the view model when the dialog opens and disposes it on close.
class _NewTaskDialogState extends State<NewTaskDialog> {
  late final TaskFormViewModel _viewModel = TaskFormViewModel(
    taskRepository: widget.taskRepository,
    projectRepository: widget.projectRepository,
    user: widget.user,
    startDate: widget.initialDate,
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

  /// Returns the form with its fields in the order of the M-05 mockup: the
  /// title and description, the schedule with its summary, then the
  /// priority, start date and remaining details.
  Widget _buildPanel(BuildContext context, Widget? child) {
    final ThemeData theme = Theme.of(context);

    return TaskFormPanel(
      title: 'New task',
      viewModel: _viewModel,
      fields: <Widget>[
        TitleStandaloneField(
          errorText: _viewModel.titleError,
          enabled: !_viewModel.isSaving,
          autofocus: true,
          onChanged: _viewModel.onTitleChanged,
        ),
        DescriptionStandaloneField(
          enabled: !_viewModel.isSaving,
          onChanged: _viewModel.onDescriptionChanged,
        ),
        const SizedBox(height: 16),
        RecurrenceSwitch(
          isRecurring: _viewModel.isRecurring,
          onChanged: _viewModel.selectRecurrence,
        ),
        if (_viewModel.isRecurring) ...<Widget>[
          const SizedBox(height: 16),
          FrequencyStandaloneField(
            frequency: _viewModel.frequency,
            onChanged: _viewModel.selectFrequency,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          _viewModel.scheduleSummary,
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
        StartDateStandaloneField(
          date: _viewModel.startDate,
          isRecurring: _viewModel.isRecurring,
          firstDate: _viewModel.firstSelectableDate,
          lastDate: _viewModel.lastSelectableDate,
          onChanged: _viewModel.selectStartDate,
        ),
        const Divider(height: 1),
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
