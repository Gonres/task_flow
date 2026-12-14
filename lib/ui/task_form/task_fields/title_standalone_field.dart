import 'package:material_ui/material_ui.dart';

/// Large borderless field for a task's title, starting with [initialValue]
/// and showing [errorText] below it. Reports every edit through
/// [onChanged].
class TitleStandaloneField extends StatelessWidget {
  const new({
    super.key,
    this.initialValue = '',
    this.errorText,
    required this.enabled,
    required this.autofocus,
    required this.onChanged,
  });

  static const Key fieldKey = Key('titleStandaloneField');

  final String initialValue;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return TextFormField(
      key: fieldKey,
      initialValue: initialValue,
      autofocus: autofocus,
      enabled: enabled,
      onChanged: onChanged,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.next,
      style: theme.textTheme.headlineSmall,
      decoration: InputDecoration(
        hintText: 'Task title',
        errorText: errorText,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
      ),
    );
  }
}
