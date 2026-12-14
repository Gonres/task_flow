import 'package:material_ui/material_ui.dart';

import '../../task_filter/filter_bar/task_filter_bar_panel.dart';
import '../status_filter/status_filter_list.dart';
import '../task_list/task_list.dart';
import '../today_header/today_header_panel.dart';
import '../today_header/week_strip_panel.dart';
import '../view_model/home_view_model.dart';

/// Today tab for phones: the header with the month, the week strip
/// and the status filters on the surface, and the tasks below them on a
/// slightly darker background.
class HomeSmallPane extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: TodayHeaderPanel(viewModel: viewModel),
        ),
        TaskFilterBarPanel(
          viewModel: viewModel.filterViewModel,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: WeekStripPanel(viewModel: viewModel),
        ),
        const SizedBox(height: 16),
        StatusFilterList(viewModel: viewModel),
        const SizedBox(height: 16),
        const Divider(height: 1),
        Expanded(
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerHigh,
            child: TaskList(viewModel: viewModel),
          ),
        ),
      ],
    );
  }
}
