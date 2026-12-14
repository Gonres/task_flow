import 'package:material_ui/material_ui.dart';

import '../../profile/widgets/profile_button.dart';
import '../../task_filter/filter_bar/search_button.dart';
import '../../task_filter/filter_dialog/filter_button.dart';
import '../../task_filter/filter_dialog/show_task_filter_dialog.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';
import '../view_model/home_view_model.dart';

/// Header of the today tab: the selected weekday and day above the month
/// on the left, marked "Today" in the primary colour when it is today, and
/// search, filters and the signed-in user's avatar, which opens the profile,
/// on the right.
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                viewModel.dayLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: viewModel.isTodaySelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                viewModel.monthLabel,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        SearchButton(onPressed: filter.openSearch),
        const SizedBox(width: 8),
        FilterButton(
          count: filter.filterCount,
          onPressed: () => showTaskFilterDialog(context, filter),
        ),
        const SizedBox(width: 8),
        ProfileButton(user: viewModel.user),
      ],
    );
  }
}
