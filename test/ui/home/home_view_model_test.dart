import 'package:flutter_test/flutter_test.dart';

import 'package:task_flow/domain/models/task_status.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/home/view_model/home_tab.dart';
import 'package:task_flow/ui/home/view_model/home_view_model.dart';

void main() {
  late HomeViewModel viewModel;

  setUp(() {
    viewModel = HomeViewModel(
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: DateTime(2026, 3, 12, 9, 41),
    );
  });

  tearDown(() => viewModel.dispose());

  test('starts on today with to-do filter and today tab', () {
    expect(viewModel.selectedDate, DateTime(2026, 3, 12));
    expect(viewModel.title, 'Today');
    expect(viewModel.dateLabel, 'Thursday, 12 March');
    expect(viewModel.selectedStatusId, 'to-do');
    expect(viewModel.selectedTab, HomeTab.today);
  });

  test('shows the three default statuses in workflow order', () {
    expect(viewModel.statuses.map((TaskStatus status) => status.name), <String>[
      'To Do',
      'In Progress',
      'Completed',
    ]);
  });

  test('week runs from Monday to Sunday of the current week', () {
    expect(viewModel.week.first, DateTime(2026, 3, 9));
    expect(viewModel.week.last, DateTime(2026, 3, 15));
    expect(viewModel.week, hasLength(7));
  });

  test('selecting another day shows its weekday as title', () {
    viewModel.selectDate(DateTime(2026, 3, 13, 18));

    expect(viewModel.selectedDate, DateTime(2026, 3, 13));
    expect(viewModel.title, 'Friday');
    expect(viewModel.dateLabel, 'Friday, 13 March');
  });

  test('selecting status and tab notifies listeners', () {
    int notifications = 0;
    viewModel.addListener(() => notifications++);

    viewModel.selectStatus(
      const TaskStatus(id: 'in-review', name: 'In Review', order: 2),
    );
    viewModel.selectTab(HomeTab.team);

    expect(viewModel.selectedStatusId, 'in-review');
    expect(viewModel.selectedTab, HomeTab.team);
    expect(notifications, 2);
  });
}
