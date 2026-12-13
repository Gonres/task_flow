import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/days_between.dart';
import '../../core/format/format_long_date.dart';
import '../../core/format/month_names.dart';
import '../../core/run_guarded.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';
import 'calendar_mode.dart';

/// Holds the calendar's state (UC-07): the mode, the selected day, the tasks
/// of the visible days, and moving one-time tasks to another day. Listens to
/// the repository, so that changes from other devices show up right away.
class CalendarViewModel extends ChangeNotifier {
  /// Starts in week mode on [today], which defaults to the current date and
  /// can be fixed in tests. Shows only the tasks that match
  /// [filterViewModel], and updates when it changes.
  new({
    required this._taskRepository,
    required this.filterViewModel,
    required this.user,
    DateTime? today,
  }) : _today = dateOnly(today ?? DateTime.now()) {
    filterViewModel.addListener(notifyListeners);
    _statusSubscription = _taskRepository.streamStatuses().listen((
      List<TaskStatus> statuses,
    ) {
      _statuses = statuses;
      notifyListeners();
    }, onError: _onLoadError);
    _listenToVisibleDays();
  }

  final TaskRepository _taskRepository;

  /// Search and filters shared with the board.
  final TaskFilterViewModel filterViewModel;

  /// The signed-in user, who opens task details from the calendar.
  final User user;

  final DateTime _today;
  CalendarMode _mode = CalendarMode.week;
  late DateTime _selectedDate = _today;
  List<ScheduledTask> _tasks = <ScheduledTask>[];
  List<TaskStatus> _statuses = <TaskStatus>[];
  bool _isLoading = true;
  String? _loadError;
  late StreamSubscription<List<TaskStatus>> _statusSubscription;
  StreamSubscription<List<ScheduledTask>>? _taskSubscription;
  DateTime? _loadedFirst;
  DateTime? _loadedLast;

  DateTime get today => _today;
  CalendarMode get mode => _mode;
  DateTime get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;

  /// Why the tasks couldn't be loaded, or null.
  String? get loadError => _loadError;

  /// What the calendar shows, such as "March 2026", "9 – 15 March 2026" or
  /// "Thursday, 12 March".
  String get title {
    switch (_mode) {
      case CalendarMode.day:
        return formatLongDate(_selectedDate);
      case CalendarMode.week:
        final List<DateTime> days = visibleDays;
        return _formatSpan(days.first, days.last);
      case CalendarMode.month:
        return '${monthNames[_selectedDate.month - 1]} ${_selectedDate.year}';
    }
  }

  /// Days whose tasks are loaded: the selected day, its week from Monday to
  /// Sunday, or the full weeks covering its month, as the month grid shows
  /// them.
  List<DateTime> get visibleDays {
    switch (_mode) {
      case CalendarMode.day:
        return <DateTime>[_selectedDate];
      case CalendarMode.week:
        return _daysFrom(_mondayOf(_selectedDate), 7);
      case CalendarMode.month:
        final DateTime first = DateTime(
          _selectedDate.year,
          _selectedDate.month,
        );
        final DateTime last = DateTime(
          _selectedDate.year,
          _selectedDate.month + 1,
          0,
        );
        final DateTime start = _mondayOf(first);
        final DateTime end = _addDays(last, DateTime.sunday - last.weekday);
        return _daysFrom(start, daysBetween(start, end) + 1);
    }
  }

  /// Whether [date] belongs to the selected day's month, so that the month
  /// grid can dim the days of neighbouring months.
  bool isInSelectedMonth(DateTime date) {
    return date.year == _selectedDate.year && date.month == _selectedDate.month;
  }

  /// Tasks scheduled on [date] that match the shared filter, highest
  /// priority first.
  List<ScheduledTask> tasksOn(DateTime date) {
    return _tasks.where((ScheduledTask scheduled) {
      return scheduled.occurrence.date == date &&
          filterViewModel.filter.matches(scheduled.task);
    }).toList();
  }

  /// Whether tasks in the status with [statusId] count as finished.
  bool isDone(String statusId) {
    return _statuses.any((TaskStatus status) {
      return status.id == statusId && status.isDone;
    });
  }

  void selectMode(CalendarMode mode) {
    _mode = mode;
    _listenToVisibleDays();
    notifyListeners();
  }

  /// Selects [date], loading its tasks when it's outside the visible days.
  void selectDate(DateTime date) {
    _selectedDate = dateOnly(date);
    _listenToVisibleDays();
    notifyListeners();
  }

  /// Goes back one day, week or month, depending on the mode.
  void showPrevious() => selectDate(_shift(-1));

  /// Goes forward one day, week or month, depending on the mode.
  void showNext() => selectDate(_shift(1));

  void showToday() => selectDate(_today);

  /// Why [scheduled] can't be moved to another day, or null when it can.
  /// Recurring tasks can't, because their days follow from the pattern and
  /// moving a single day would be ambiguous.
  String? cannotMoveReason(ScheduledTask scheduled) {
    if (scheduled.task.isRecurring) {
      return 'Recurring tasks follow their schedule and can’t be moved.';
    }
    return null;
  }

  /// Moves [scheduled] to [date] (UC-07). Returns the error to show, or null
  /// on success.
  Future<String?> moveTask(ScheduledTask scheduled, DateTime date) async {
    final String? reason = cannotMoveReason(scheduled);
    if (reason != null) {
      return reason;
    }
    final DateTime to = dateOnly(date);
    if (to == scheduled.occurrence.date) {
      return null;
    }
    return runGuarded(() {
      return _taskRepository.moveTask(
        taskId: scheduled.task.id,
        from: scheduled.occurrence.date,
        to: to,
      );
    });
  }

  @override
  void dispose() {
    filterViewModel.removeListener(notifyListeners);
    _statusSubscription.cancel();
    _taskSubscription?.cancel();
    super.dispose();
  }

  /// Subscribes to the tasks of [visibleDays], unless that range is already
  /// loaded, so that selecting a day within the shown week or month doesn't
  /// reload anything.
  void _listenToVisibleDays() {
    final List<DateTime> days = visibleDays;
    if (days.first == _loadedFirst && days.last == _loadedLast) {
      return;
    }
    _loadedFirst = days.first;
    _loadedLast = days.last;
    _taskSubscription?.cancel();
    _isLoading = true;
    _loadError = null;
    _taskSubscription = _taskRepository
        .streamScheduledTasksBetween(first: days.first, last: days.last)
        .listen(_onTasks, onError: _onLoadError);
  }

  void _onTasks(List<ScheduledTask> tasks) {
    _tasks = tasks;
    _isLoading = false;
    _loadError = null;
    notifyListeners();
  }

  /// Shows the message of a `RepositoryException`, or a generic one for other
  /// errors, so that internals aren't shown to the user.
  void _onLoadError(Object error) {
    _isLoading = false;
    _loadError = error is RepositoryException
        ? error.message
        : 'The calendar could not be loaded. Please try again.';
    notifyListeners();
  }

  /// The selected day moved by [steps] days, weeks or months. Moving by
  /// months keeps the day of the month where it exists and otherwise uses
  /// the month's last day, so that 31 January goes to 28 February.
  DateTime _shift(int steps) {
    switch (_mode) {
      case CalendarMode.day:
        return _addDays(_selectedDate, steps);
      case CalendarMode.week:
        return _addDays(_selectedDate, steps * 7);
      case CalendarMode.month:
        final DateTime lastOfTarget = DateTime(
          _selectedDate.year,
          _selectedDate.month + steps + 1,
          0,
        );
        return DateTime(
          lastOfTarget.year,
          lastOfTarget.month,
          _selectedDate.day.clamp(1, lastOfTarget.day),
        );
    }
  }

  static DateTime _addDays(DateTime date, int days) {
    return DateTime(date.year, date.month, date.day + days);
  }

  static DateTime _mondayOf(DateTime date) {
    return _addDays(date, DateTime.monday - date.weekday);
  }

  static List<DateTime> _daysFrom(DateTime start, int count) {
    return List<DateTime>.generate(count, (int i) => _addDays(start, i));
  }

  /// Formats a week such as "9 – 15 March 2026", naming both months when the
  /// week spans two, such as "30 March – 5 April 2026".
  static String _formatSpan(DateTime first, DateTime last) {
    final String lastPart =
        '${last.day} ${monthNames[last.month - 1]} ${last.year}';
    if (first.month == last.month) {
      return '${first.day} – $lastPart';
    }
    return '${first.day} ${monthNames[first.month - 1]} – $lastPart';
  }
}
