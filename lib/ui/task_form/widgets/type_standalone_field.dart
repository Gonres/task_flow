import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task_type.dart';
import '../../core/widgets/form_row_tile.dart';

/// Row with the kind of work a task is. Offers [types] and "No type" in a
/// menu on tap and applies the choice right away through [onChanged], with
/// null meaning no type.
class TypeStandaloneField extends StatelessWidget {
  const new({
    super.key,
    required this.label,
    required this.types,
    required this.onChanged,
  });

  static const Key fieldKey = Key('typeField');

  /// Name of the chosen type, or "None".
  final String label;
  final List<TaskType> types;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_Choice>(
      key: fieldKey,
      tooltip: 'Choose type',
      onSelected: (_Choice choice) => onChanged(choice.typeId),
      itemBuilder: _buildItems,
      child: FormRowTile(
        icon: Icons.sell_outlined,
        label: 'Type',
        value: label,
      ),
    );
  }

  List<PopupMenuEntry<_Choice>> _buildItems(BuildContext context) {
    return <PopupMenuEntry<_Choice>>[
      const PopupMenuItem<_Choice>(
        value: _Choice(null),
        child: Text('No type'),
      ),
      for (final TaskType type in types)
        PopupMenuItem<_Choice>(value: _Choice(type.id), child: Text(type.name)),
    ];
  }
}

/// Menu value wrapping the chosen type id, because a popup menu treats a
/// null value as "nothing chosen" and wouldn't report "No type".
class const _Choice(final String? typeId);
