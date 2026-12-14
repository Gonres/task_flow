import 'package:material_ui/material_ui.dart';

/// Search input that filters tasks as the user types. The close button
/// clears the search and hides the field through [onClose].
class SearchStandaloneField extends StatefulWidget {
  const new({
    super.key,
    required this.initialQuery,
    required this.onChanged,
    required this.onClose,
  });

  static const Key fieldKey = Key('taskSearchField');

  final String initialQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  @override
  State<SearchStandaloneField> createState() => _SearchStandaloneFieldState();
}

/// Owns the text controller, so that the typed text survives rebuilds.
class _SearchStandaloneFieldState extends State<SearchStandaloneField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialQuery,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: SearchStandaloneField.fieldKey,
      controller: _controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Search tasks',
        prefixIcon: const Icon(Icons.search_rounded),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        suffixIcon: IconButton(
          tooltip: 'Close search',
          onPressed: widget.onClose,
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );
  }
}
