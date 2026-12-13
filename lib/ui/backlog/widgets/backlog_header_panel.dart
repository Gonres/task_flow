import 'package:material_ui/material_ui.dart';

import '../../task_filter/view_model/task_filter_view_model.dart';
import '../../task_filter/widgets/filter_button.dart';
import '../../task_filter/widgets/search_button.dart';
import '../../task_filter/widgets/show_task_filter_dialog.dart';

/// One-line header of the backlog tab: its title on the left, search and
/// filters on the right, laid out like the today tab's header.
class BacklogHeaderPanel extends StatelessWidget {
  const new({super.key, required this.filterViewModel});

  final TaskFilterViewModel filterViewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Backlog',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SearchButton(onPressed: filterViewModel.openSearch),
        const SizedBox(width: 8),
        FilterButton(
          count: filterViewModel.filterCount,
          onPressed: () => showTaskFilterDialog(context, filterViewModel),
        ),
      ],
    );
  }
}
