import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task/task_repository.dart';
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

  /// Whether the visible days' tasks are known, so that an empty day can be
  /// called empty rather than not loaded yet.
  bool get hasLoadedTasks => !_isLoading && _loadError == null;

  /// Why the tasks couldn't be loaded, or null.
  String? get loadError => _loadError;

  /// What the calendar shows, such as "March", "9 – 15 March" or "Thursday,
  /// 12 March". The year is added only outside the current one, such as
  /// "January 2027", because it rarely needs saying.
  String get title {
    switch (_mode) {
      case CalendarMode.day:
        return _withYear(formatLongDate(_selectedDate), _selectedDate);
      case CalendarMode.week:
        final List<DateTime> days = visibleDays;
        return _formatSpan(days.first, days.last);
      case CalendarMode.month:
        return _withYear(monthNames[_selectedDate.month - 1], _selectedDate);
    }
  }

  /// Days the calendar lists: the selected day, its week from Monday to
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

  /// Monday to Sunday of the selected day's week, for the strip above the
  /// day view.
  List<DateTime> get selectedWeek => _daysFrom(_mondayOf(_selectedDate), 7);

  /// Whether today is among the shown days, so that the header offers a way
  /// back only when it isn't.
  bool get isShowingToday => visibleDays.contains(_today);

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

  /// Subscribes to the tasks of the days to load, unless that range is
  /// already loaded, so that selecting a day within the shown week or month
  /// doesn't reload anything.
  void _listenToVisibleDays() {
    final List<DateTime> days = _daysToLoad;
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

  /// The shown days, or the whole week in the day view, so that the strip
  /// above it can mark which days have tasks.
  List<DateTime> get _daysToLoad {
    return _mode == CalendarMode.day ? selectedWeek : visibleDays;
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

  /// Formats a week such as "9 – 15 March", naming both months when the
  /// week spans two, such as "30 March – 5 April", and both years when it
  /// spans two.
  String _formatSpan(DateTime first, DateTime last) {
    final String firstPart = '${first.day} ${monthNames[first.month - 1]}';
    final String lastPart = '${last.day} ${monthNames[last.month - 1]}';
    if (first.year != last.year) {
      return '$firstPart ${first.year} – $lastPart ${last.year}';
    }
    if (first.month == last.month) {
      return _withYear('${first.day} – $lastPart', last);
    }
    return _withYear('$firstPart – $lastPart', last);
  }

  /// Returns [label] with the year of [date] added when that isn't the
  /// current year.
  String _withYear(String label, DateTime date) {
    return date.year == _today.year ? label : '$label ${date.year}';
  }
}
