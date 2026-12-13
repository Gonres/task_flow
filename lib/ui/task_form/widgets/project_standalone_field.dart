import 'package:material_ui/material_ui.dart';

import '../../../domain/models/project.dart';
import '../../core/widgets/form_row_tile.dart';

/// Row with the project a task belongs to. Offers [projects] and "No
/// project" in a menu on tap and applies the choice right away through
/// [onChanged], with null meaning no project.
class ProjectStandaloneField extends StatelessWidget {
  const new({
    super.key,
    required this.label,
    required this.projects,
    required this.onChanged,
  });

  static const Key fieldKey = Key('projectField');

  /// Name of the chosen project, or "None".
  final String label;
  final List<Project> projects;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_Choice>(
      key: fieldKey,
      tooltip: 'Choose project',
      onSelected: (_Choice choice) => onChanged(choice.projectId),
      itemBuilder: _buildItems,
      child: FormRowTile(
        icon: Icons.folder_outlined,
        label: 'Project',
        value: label,
      ),
    );
  }

  List<PopupMenuEntry<_Choice>> _buildItems(BuildContext context) {
    return <PopupMenuEntry<_Choice>>[
      const PopupMenuItem<_Choice>(
        value: _Choice(null),
        child: Text('No project'),
      ),
      for (final Project project in projects)
        PopupMenuItem<_Choice>(
          value: _Choice(project.id),
          child: Text(project.name),
        ),
    ];
  }
}

/// Menu value wrapping the chosen project id, because a popup menu treats a
/// null value as "nothing chosen" and wouldn't report "No project".
class const _Choice(final String? projectId);
