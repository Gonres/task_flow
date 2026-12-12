import 'package:material_ui/material_ui.dart';

/// Switches a new task between happening once and repeating. Reports true
/// through [onChanged] when the user picks "Recurring".
class RecurrenceSwitch extends StatelessWidget {
  const new({super.key, required this.isRecurring, required this.onChanged});

  static const Key recurringSegmentKey = Key('recurrenceSwitchRecurring');

  final bool isRecurring;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const <ButtonSegment<bool>>[
          ButtonSegment<bool>(
            value: false,
            label: Text('One-time'),
            icon: Icon(Icons.event_outlined),
          ),
          ButtonSegment<bool>(
            value: true,
            label: Text('Recurring', key: recurringSegmentKey),
            icon: Icon(Icons.repeat_rounded),
          ),
        ],
        selected: <bool>{isRecurring},
        onSelectionChanged: (Set<bool> selection) => onChanged(selection.first),
      ),
    );
  }
}
