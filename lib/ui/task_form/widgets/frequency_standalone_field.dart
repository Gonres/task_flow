import 'package:material_ui/material_ui.dart';

import '../../../domain/models/recurrence_frequency.dart';

/// Chips for how often a recurring task repeats. Applies the choice right
/// away through [onChanged].
class FrequencyStandaloneField extends StatelessWidget {
  const new({super.key, required this.frequency, required this.onChanged});

  final RecurrenceFrequency frequency;
  final ValueChanged<RecurrenceFrequency> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Repeats', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final RecurrenceFrequency option in RecurrenceFrequency.values)
              ChoiceChip(
                label: Text(_label(option)),
                selected: option == frequency,
                onSelected: (_) => onChanged(option),
              ),
          ],
        ),
      ],
    );
  }
}

String _label(RecurrenceFrequency frequency) {
  return switch (frequency) {
    RecurrenceFrequency.daily => 'Daily',
    RecurrenceFrequency.weekly => 'Weekly',
    RecurrenceFrequency.monthly => 'Monthly',
  };
}
