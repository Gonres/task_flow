import 'package:material_ui/material_ui.dart';

/// Borderless field for a task's description, starting with [initialValue]
/// and growing up to four lines. Reports every edit through [onChanged].
class DescriptionStandaloneField extends StatelessWidget {
  const new({
    super.key,
    this.initialValue = '',
    required this.enabled,
    required this.onChanged,
  });

  final String initialValue;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: initialValue,
      enabled: enabled,
      onChanged: onChanged,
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
    );
  }
}
