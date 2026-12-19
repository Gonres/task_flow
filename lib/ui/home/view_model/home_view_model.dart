import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/default_task_statuses.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_occurrence.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/order_for_new_status.dart';
import '../../core/format/month_names.dart';
import '../../core/format/weekday_names.dart';
import '../../core/run_guarded.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';
import 'home_tab.dart';

/// Holds the home screen's state: the daily board of the selected day
/// (UC-07), its status columns and status changes (UC-04), and the bottom
/// navigation tab. Listens to the repository, so that changes made on other
/// devices show up right away.
class HomeViewModel extends ChangeNotifier {
  /// Starts on [today], which defaults to the current date and can be fixed
  /// in tests, and starts listening to its tasks and to the statuses. Also
  /// applies the end-of-day rule, so that overdue tasks are on today's board
  /// even when the server's hourly run hasn't happened yet. Shows only the
  /// tasks that match [filterViewModel], and updates when it changes.
  new({
    required this._taskRepository,
    required this.filterViewModel,
    required this.user,
    DateTime? today,
  }) : _today = dateOnly(today ?? DateTime.now()) {
    filterViewModel.addListener(notifyListeners);
    _statusSubscription = _taskRepository.streamStatuses().listen(
      _onStatuses,
      onError: _onStreamError,
    );
    _listenToDay();
    runGuarded(() => _taskRepository.processOverdueTasks(_today));
  }

  final TaskRepository _taskRepository;

  /// Search and filters shared with the calendar.
  final TaskFilterViewModel filterViewModel;

  /// The signed-in user shown in the header.
  final User user;

  final DateTime _today;
  late DateTime _selectedDate = _today;
  List<TaskStatus> _statuses = defaultTaskStatuses;
  String _selectedStatusId = defaultTaskStatuses.first.id;
  HomeTab _selectedTab = HomeTab.today;
  List<ScheduledTask> _tasks = <ScheduledTask>[];
  bool _isLoading = true;
  String? _loadError;
  late StreamSubscription<List<TaskStatus>> _statusSubscription;
  StreamSubscription<List<ScheduledTask>>? _taskSubscription;

  DateTime get today => _today;
  DateTime get selectedDate => _selectedDate;
  String get selectedStatusId => _selectedStatusId;
  HomeTab get selectedTab => _selectedTab;

  /// Statuses of the board in workflow order. The defaults until the team's
  /// own statuses have loaded.
  List<TaskStatus> get statuses => _statuses;

  /// Whether the selected day's tasks haven't arrived yet.
  bool get isLoading => _isLoading;

  /// Why the board couldn't be loaded, or null.
  String? get loadError => _loadError;

  /// Whether the selected day is today, so that the header can stress it.
  bool get isTodaySelected => _selectedDate == _today;

  /// Weekday and day of the month of the selected day, shown above the
  /// month, such as "Saturday, 19", led by "Today" when it is today.
  String get dayLabel {
    final String day =
        '${weekdayNames[_selectedDate.weekday - 1]}, ${_selectedDate.day}';
    return isTodaySelected ? 'Today · $day' : day;
  }

  /// Month of the selected day, e.g. "March", with the year only when it
  /// isn't the current one, e.g. "January 2027". The week strip shows the
  /// weekday and the day, so the month is all the header adds.
  String get monthLabel {
    final String month = monthNames[_selectedDate.month - 1];
    if (_selectedDate.year == _today.year) {
      return month;
    }
    return '$month ${_selectedDate.year}';
  }

  /// Today and the six days after it. Past days are left out, because the
  /// end-of-day rule moves unfinished one-time tasks to today, so a past day
  /// holds only history, which the calendar shows.
  List<DateTime> get week {
    return List<DateTime>.generate(7, (int index) {
      return DateTime(_today.year, _today.month, _today.day + index);
    });
  }

  /// Tasks of the selected day in the selected status column, highest
  /// priority first.
  List<ScheduledTask> get visibleTasks {
    return _matchingTasks.where((ScheduledTask scheduled) {
      return scheduled.occurrence.statusId == _selectedStatusId;
    }).toList();
  }

  /// Number of tasks on the selected day that the end-of-day rule moved
  /// there, for the banner above the board.
  int get movedTaskCount {
    return _matchingTasks.where((ScheduledTask scheduled) {
      return scheduled.task.escalation?.toDate == _selectedDate;
    }).length;
  }

  /// Number of tasks of the selected day in the [status] column.
  int taskCount(TaskStatus status) {
    return _matchingTasks.where((ScheduledTask scheduled) {
      return scheduled.occurrence.statusId == status.id;
    }).length;
  }

  /// Whether tasks in the status with [statusId] count as finished, so that
  /// their cards can be drawn as done.
  bool isDone(String statusId) {
    for (final TaskStatus status in _statuses) {
      if (status.id == statusId) {
        return status.isDone;
      }
    }
    return false;
  }

  /// Shows the tasks of [date], ignoring its time of day.
  void selectDate(DateTime date) {
    final DateTime day = dateOnly(date);
    if (day == _selectedDate) {
      return;
    }
    _selectedDate = day;
    _listenToDay();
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

  /// Moves [scheduled] to [status] on the selected day only. Moves the card
  /// right away, before the server confirms, so that the board responds
  /// instantly (REQ-NF03), and moves it back when saving fails. Returns the
  /// error to show, or null on success.
  Future<String?> changeStatus(
    ScheduledTask scheduled,
    TaskStatus status,
  ) async {
    final List<ScheduledTask> previous = _tasks;
    _tasks = _tasks.map((ScheduledTask item) {
      return identical(item, scheduled) ? _withStatus(item, status) : item;
    }).toList();
    notifyListeners();
    final String? error = await runGuarded(() {
      return _taskRepository.updateOccurrenceStatus(
        taskId: scheduled.task.id,
        date: scheduled.occurrence.date,
        statusId: status.id,
      );
    });
    if (error != null) {
      _tasks = previous;
      notifyListeners();
    }
    return error;
  }

  /// Adds a custom status named [name] before the finished ones and shows
  /// its column. Returns the error to show, or null on success.
  Future<String?> addStatus(String name) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 'Enter a name for the status';
    }
    final bool exists = _statuses.any((TaskStatus status) {
      return status.name.toLowerCase() == trimmed.toLowerCase();
    });
    if (exists) {
      return 'A status named "$trimmed" already exists';
    }
    TaskStatus? created;
    final String? error = await runGuarded(() async {
      created = await _taskRepository.createStatus(
        name: trimmed,
        order: orderForNewStatus(_statuses),
      );
    });
    if (created != null) {
      _selectedStatusId = created!.id;
      notifyListeners();
    }
    return error;
  }

  @override
  void dispose() {
    filterViewModel.removeListener(notifyListeners);
    _statusSubscription.cancel();
    _taskSubscription?.cancel();
    super.dispose();
  }

  /// The selected day's tasks that match the shared filter.
  Iterable<ScheduledTask> get _matchingTasks {
    return _tasks.where((ScheduledTask scheduled) {
      return filterViewModel.filter.matches(scheduled.task);
    });
  }

  /// Replaces the task subscription with one for the selected day and shows
  /// the loading state until its first tasks arrive.
  void _listenToDay() {
    _taskSubscription?.cancel();
    _isLoading = true;
    _loadError = null;
    _taskSubscription = _taskRepository
        .streamScheduledTasks(_selectedDate)
        .listen(_onTasks, onError: _onStreamError);
  }

  void _onTasks(List<ScheduledTask> tasks) {
    _tasks = tasks;
    _isLoading = false;
    _loadError = null;
    notifyListeners();
  }

  /// Takes the loaded statuses and falls back to the first column when the
  /// selected one no longer exists, such as after an admin deleted it.
  void _onStatuses(List<TaskStatus> statuses) {
    if (statuses.isEmpty) {
      return;
    }
    _statuses = statuses;
    final bool selectedExists = statuses.any((TaskStatus status) {
      return status.id == _selectedStatusId;
    });
    if (!selectedExists) {
      _selectedStatusId = statuses.first.id;
    }
    notifyListeners();
  }

  /// Shows the message of a `RepositoryException`, or a generic one for other
  /// errors, so that internals aren't shown to the user.
  void _onStreamError(Object error) {
    _isLoading = false;
    _loadError = error is RepositoryException
        ? error.message
        : 'The tasks could not be loaded. Please try again.';
    notifyListeners();
  }

  static ScheduledTask _withStatus(ScheduledTask item, TaskStatus status) {
    return ScheduledTask(
      task: item.task,
      occurrence: TaskOccurrence(
        taskId: item.occurrence.taskId,
        date: item.occurrence.date,
        statusId: status.id,
      ),
    );
  }
}
