import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/project_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/user.dart';
import '../view_model/task_form_view_model.dart';
import 'estimate_standalone_field.dart';
import 'frequency_standalone_field.dart';
import 'new_task_header_panel.dart';
import 'priority_standalone_field.dart';
import 'project_standalone_field.dart';
import 'recurrence_switch.dart';
import 'start_date_standalone_field.dart';

/// Bottom sheet for recording a new task (UC-01) and its schedule (UC-03).
/// Closes with the stored task after a successful save. Owns its view model,
/// so that an abandoned draft is dropped with the sheet.
class NewTaskDialog extends StatefulWidget {
  const new({
    super.key,
    required this.taskRepository,
    required this.projectRepository,
    required this.user,
    required this.initialDate,
  });

  static const Key titleFieldKey = Key('newTaskTitleField');

  final TaskRepository taskRepository;
  final ProjectRepository projectRepository;
  final User user;

  /// Day the task starts on unless the user picks another one.
  final DateTime initialDate;

  @override
  State<NewTaskDialog> createState() => _NewTaskDialogState();
}

/// Creates the view model when the sheet opens and disposes it on close.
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
    final EdgeInsets keyboard = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard.bottom),
      child: ListenableBuilder(listenable: _viewModel, builder: _buildContent),
    );
  }

  /// Returns the scrollable form, so that it still fits above the keyboard.
  Widget _buildContent(BuildContext context, Widget? child) {
    final ThemeData theme = Theme.of(context);
    final String? errorMessage = _viewModel.errorMessage;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          NewTaskHeaderPanel(
            isSaving: _viewModel.isSaving,
            onClose: () => Navigator.of(context).pop(),
            onSave: _save,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildFields(theme),
          ),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Returns the title, description and schedule fields in the order of the
  /// M-05 mockup.
  Widget _buildFields(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: NewTaskDialog.titleFieldKey,
          autofocus: true,
          enabled: !_viewModel.isSaving,
          onChanged: _viewModel.onTitleChanged,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          style: theme.textTheme.headlineSmall,
          decoration: InputDecoration(
            hintText: 'Task title',
            errorText: _viewModel.titleError,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
        TextField(
          enabled: !_viewModel.isSaving,
          onChanged: _viewModel.onDescriptionChanged,
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Add a description…',
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 8),
          ),
        ),
        const SizedBox(height: 16),
        RecurrenceSwitch(
          isRecurring: _viewModel.isRecurring,
          onChanged: _onRecurrenceChanged,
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
        ProjectStandaloneField(
          label: _viewModel.projectLabel,
          projects: _viewModel.projectOptions,
          onChanged: _viewModel.selectProject,
        ),
      ],
    );
  }

  void _onRecurrenceChanged(bool isRecurring) {
    if (isRecurring) {
      _viewModel.selectRecurring();
    } else {
      _viewModel.selectOneTime();
    }
  }

  /// Closes the keyboard, saves the task and closes the sheet with it when
  /// saving succeeds. Failures stay visible in the form.
  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final Task? task = await _viewModel.submit();
    if (task != null && mounted) {
      Navigator.of(context).pop(task);
    }
  }
}
