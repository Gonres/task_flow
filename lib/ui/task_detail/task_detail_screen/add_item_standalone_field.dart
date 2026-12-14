import 'package:material_ui/material_ui.dart';

/// Single-line input with a send button, used for new subtasks and comments.
/// Calls [onSubmitted] with the text and clears the input when it reports
/// success, so that a failed entry can be retried without retyping.
class AddItemStandaloneField extends StatefulWidget {
  const new({
    super.key,
    required this.hintText,
    required this.icon,
    required this.onSubmitted,
  });

  final String hintText;
  final IconData icon;
  final Future<bool> Function(String text) onSubmitted;

  @override
  State<AddItemStandaloneField> createState() => _AddItemStandaloneFieldState();
}

/// Owns the text controller and blocks double submits while one runs.
class _AddItemStandaloneFieldState extends State<AddItemStandaloneField> {
  final TextEditingController _controller = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: !_isSubmitting,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.send,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        hintText: widget.hintText,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        suffixIcon: IconButton(
          tooltip: widget.hintText,
          onPressed: _isSubmitting ? null : _submit,
          icon: Icon(widget.icon),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() => _isSubmitting = true);
    final bool succeeded = await widget.onSubmitted(_controller.text);
    if (!mounted) {
      return;
    }
    setState(() => _isSubmitting = false);
    if (succeeded) {
      _controller.clear();
    }
  }
}
