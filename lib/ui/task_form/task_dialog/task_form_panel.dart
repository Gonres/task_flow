import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task.dart';
import '../view_model/task_form_view_model.dart';
import 'task_form_header_panel.dart';

/// Body of the new and edit task dialogs: a header with [title], close and
/// save on top, and [fields] with the last save error below it in a scroll
/// view, so that the form still fits above the keyboard. Saving closes the
/// dialog with the stored task.
class TaskFormPanel extends StatelessWidget {
  const new({
    super.key,
    required this.title,
    required this.viewModel,
    required this.fields,
  });

  final String title;
  final TaskFormViewModel viewModel;
  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? errorMessage = viewModel.errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: TaskFormHeaderPanel(
            title: title,
            isSaving: viewModel.isSaving,
            onClose: () => Navigator.of(context).pop(),
            onSave: () => _save(context),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: fields,
                  ),
                ),
                if (errorMessage != null) _buildError(theme, errorMessage),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Returns [message] centered in the error color below the fields.
  Widget _buildError(ThemeData theme, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }

  /// Closes the keyboard, saves the task and closes the dialog with it when
  /// saving succeeds. Failures stay visible in the form.
  Future<void> _save(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final Task? task = await viewModel.submit();
    if (task != null && context.mounted) {
      Navigator.of(context).pop(task);
    }
  }
}
