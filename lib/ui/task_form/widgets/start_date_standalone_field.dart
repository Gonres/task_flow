import 'package:material_ui/material_ui.dart';

import '../../core/format/format_long_date.dart';
import '../../core/widgets/form_row_tile.dart';

/// Row with the day of a one-time task, or the first day of a recurring one.
/// Opens a date picker limited to [firstDate] and [lastDate] on tap and
/// applies the picked day right away through [onChanged].
class StartDateStandaloneField extends StatelessWidget {
  const new({
    super.key,
    required this.date,
    required this.isRecurring,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  final DateTime date;
  final bool isRecurring;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return FormRowTile(
      icon: Icons.calendar_today_outlined,
      label: isRecurring ? 'Starts' : 'Date',
      value: formatLongDate(date),
      onTap: () => _pickDate(context),
    );
  }

  /// Shows the date picker and reports the picked day, if any.
  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      onChanged(picked);
    }
  }
}
