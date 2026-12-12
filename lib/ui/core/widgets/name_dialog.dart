import 'package:material_ui/material_ui.dart';

/// Asks for a name, such as for a new status or a renamed project. Starts
/// with [initialName] and closes with the entered name on [confirmLabel], or
/// with nothing when cancelled.
class NameDialog extends StatefulWidget {
  const new({
    super.key,
    required this.title,
    required this.hintText,
    required this.confirmLabel,
    this.initialName = '',
  });

  static const Key fieldKey = Key('nameDialogField');
  static const Key confirmButtonKey = Key('nameDialogConfirmButton');

  final String title;
  final String hintText;
  final String confirmLabel;
  final String initialName;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

/// Owns the text controller and enables the confirm button once a name is
/// entered.
class _NameDialogState extends State<NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasName = _controller.text.trim().isNotEmpty;

    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: NameDialog.fieldKey,
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: widget.hintText,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _confirm(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: NameDialog.confirmButtonKey,
          onPressed: hasName ? _confirm : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }

  void _confirm() {
    if (_controller.text.trim().isNotEmpty) {
      Navigator.of(context).pop(_controller.text);
    }
  }
}
