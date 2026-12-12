import 'package:material_ui/material_ui.dart';

import '../../core/format/format_minutes.dart';
import '../../core/widgets/form_row_tile.dart';

/// Row with a task's estimated duration. Offers [options] in a menu on tap
/// and applies the chosen one right away through [onChanged].
class EstimateStandaloneField extends StatelessWidget {
  const new({
    super.key,
    required this.minutes,
    required this.options,
    required this.onChanged,
  });

  final int minutes;
  final List<int> options;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      initialValue: minutes,
      onSelected: onChanged,
      tooltip: 'Choose estimate',
      itemBuilder: _buildItems,
      child: FormRowTile(
        icon: Icons.schedule_rounded,
        label: 'Estimate',
        value: formatMinutes(minutes),
      ),
    );
  }

  List<PopupMenuEntry<int>> _buildItems(BuildContext context) {
    return <PopupMenuEntry<int>>[
      for (final int option in options)
        PopupMenuItem<int>(value: option, child: Text(formatMinutes(option))),
    ];
  }
}
