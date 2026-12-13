import 'package:material_ui/material_ui.dart';

import '../../task_filter/view_model/task_filter_view_model.dart';
import '../../task_filter/widgets/filter_button.dart';
import '../../task_filter/widgets/search_button.dart';
import '../../task_filter/widgets/show_task_filter_dialog.dart';
import '../view_model/home_view_model.dart';

/// One-line header of the today tab: the month on the left, search and
/// filters on the right. The day strip below shows the selected day, so the
/// header doesn't repeat it.
class TodayHeaderPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TaskFilterViewModel filter = viewModel.filterViewModel;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            viewModel.monthLabel,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SearchButton(onPressed: filter.openSearch),
        const SizedBox(width: 8),
        FilterButton(
          count: filter.filterCount,
          onPressed: () => showTaskFilterDialog(context, filter),
        ),
      ],
    );
  }
}
