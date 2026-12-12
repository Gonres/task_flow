import 'package:material_ui/material_ui.dart';

/// Asks for the name of a new custom status, such as "In Review". Closes
/// with the entered name, or with nothing when cancelled.
class AddStatusDialog extends StatefulWidget {
  const new({super.key});

  static const Key nameFieldKey = Key('addStatusNameField');
  static const Key addButtonKey = Key('addStatusConfirmButton');

  @override
  State<AddStatusDialog> createState() => _AddStatusDialogState();
}

/// Remembers the typed name until the user confirms.
class _AddStatusDialogState extends State<AddStatusDialog> {
  String _name = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New status'),
      content: TextField(
        key: AddStatusDialog.nameFieldKey,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'e.g. In Review',
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        ),
        onChanged: (String value) => setState(() => _name = value),
        onSubmitted: (_) => _confirm(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: AddStatusDialog.addButtonKey,
          onPressed: _name.trim().isEmpty ? null : _confirm,
          child: const Text('Add'),
        ),
      ],
    );
  }

  void _confirm() {
    if (_name.trim().isNotEmpty) {
      Navigator.of(context).pop(_name);
    }
  }
}
