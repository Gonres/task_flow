import 'package:material_ui/material_ui.dart';

/// Top bar of the task sheet: close on the left, [title] in the middle and
/// Save on the right. Shows a spinner instead of Save while
/// [isSaving].
class TaskFormHeaderPanel extends StatelessWidget {
  const new({
    super.key,
    required this.title,
    required this.isSaving,
    required this.onClose,
    required this.onSave,
  });

  static const Key saveButtonKey = Key('newTaskSaveButton');

  final String title;
  final bool isSaving;
  final VoidCallback onClose;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      children: <Widget>[
        IconButton(
          onPressed: onClose,
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ),
        SizedBox(
          width: 72,
          child: isSaving
              ? const Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              : TextButton(
                  key: saveButtonKey,
                  onPressed: onSave,
                  child: const Text('Save'),
                ),
        ),
      ],
    );
  }
}
