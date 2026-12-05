import 'package:flutter/foundation.dart';

import '../../../domain/models/default_task_statuses.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../core/format/format_long_date.dart';
import '../../core/format/weekday_names.dart';
import 'home_tab.dart';

/// Holds the home screen's state: the selected day of the current week, the
/// task status filter and the bottom navigation tab. Tasks aren't loaded yet,
/// so every status is empty.
class HomeViewModel extends ChangeNotifier {
  /// Starts on [today], which defaults to the current date and can be fixed
  /// in tests. Shows the default [statuses] until the team's own statuses
  /// are loaded from the backend.
  new({
    required this.user,
    DateTime? today,
    this.statuses = defaultTaskStatuses,
  }) : _today = _dateOnly(today ?? DateTime.now());

  /// The signed-in user shown in the header.
  final User user;

  /// Statuses the tasks can be filtered by, in workflow order. Must not be
  /// empty, because the first one is selected initially.
  final List<TaskStatus> statuses;

  final DateTime _today;
  late DateTime _selectedDate = _today;
  late String _selectedStatusId = statuses.first.id;
  HomeTab _selectedTab = HomeTab.today;

  DateTime get today => _today;
  DateTime get selectedDate => _selectedDate;
  String get selectedStatusId => _selectedStatusId;
  HomeTab get selectedTab => _selectedTab;

  /// "Today" when today is selected, otherwise the selected weekday's name.
  String get title {
    if (_selectedDate == _today) {
      return 'Today';
    }
    return weekdayNames[_selectedDate.weekday - 1];
  }

  /// Full date of the selected day, shown above the [title].
  String get dateLabel => formatLongDate(_selectedDate);

  /// The seven days of the current week, from Monday to Sunday.
  List<DateTime> get week {
    final int daysSinceMonday = _today.weekday - DateTime.monday;
    return List<DateTime>.generate(7, (int index) {
      return DateTime(
        _today.year,
        _today.month,
        _today.day - daysSinceMonday + index,
      );
    });
  }

  /// Number of tasks with [status] on the selected day. Always zero until
  /// tasks are stored.
  int taskCount(TaskStatus status) => 0;

  /// Shows the tasks of [date], ignoring its time of day.
  void selectDate(DateTime date) {
    _selectedDate = _dateOnly(date);
    notifyListeners();
  }

  /// Shows only tasks with [status].
  void selectStatus(TaskStatus status) {
    _selectedStatusId = status.id;
    notifyListeners();
  }

  /// Switches the screen to the section of [tab].
  void selectTab(HomeTab tab) {
    _selectedTab = tab;
    notifyListeners();
  }

  /// Returns midnight of [date], so that days compare equal regardless of
  /// their time.
  static DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
