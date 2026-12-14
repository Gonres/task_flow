import 'package:material_ui/material_ui.dart';

import '../view_model/team_section.dart';

/// Switches the team tab between members, projects and statuses.
class TeamSectionSwitch extends StatelessWidget {
  const new({super.key, required this.section, required this.onChanged});

  final TeamSection section;
  final ValueChanged<TeamSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<TeamSection>(
        showSelectedIcon: false,
        segments: <ButtonSegment<TeamSection>>[
          for (final TeamSection option in TeamSection.values)
            ButtonSegment<TeamSection>(
              value: option,
              label: Text(option.label),
            ),
        ],
        selected: <TeamSection>{section},
        onSelectionChanged: (Set<TeamSection> selection) {
          onChanged(selection.first);
        },
      ),
    );
  }
}
