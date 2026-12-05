import 'package:material_ui/material_ui.dart';

import '../view_model/home_view_model.dart';
import 'day_tile.dart';

/// Days of the current week in one row. Tapping a day selects it.
class WeekStripPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final DateTime date in viewModel.week)
          Expanded(
            child: DayTile(
              date: date,
              isSelected: date == viewModel.selectedDate,
              isToday: date == viewModel.today,
              onTap: () => viewModel.selectDate(date),
            ),
          ),
      ],
    );
  }
}
