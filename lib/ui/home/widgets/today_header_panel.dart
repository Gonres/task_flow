import 'package:material_ui/material_ui.dart';

import '../../core/widgets/user_avatar_icon.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';
import '../../task_filter/widgets/filter_button.dart';
import '../../task_filter/widgets/search_button.dart';
import '../../task_filter/widgets/show_task_filter_dialog.dart';
import '../view_model/home_view_model.dart';

/// Header of the today tab: the selected date and title on the left, search,
/// filters and the user's avatar on the right.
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
            children: <Widget>[
              Text(
                viewModel.dateLabel,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(viewModel.title, style: theme.textTheme.headlineLarge),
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
        UserAvatarIcon(name: viewModel.user.name),
      ],
    );
  }
}
