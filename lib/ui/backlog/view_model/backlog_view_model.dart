import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/services/date_only.dart';
import '../../core/format/format_day_label.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';

/// Holds the backlog tab's state (UC-01, UC-08): every task of the team
/// once, split into one-time tasks still to do, recurring tasks and finished
/// one-time tasks, narrowed by the shared search and filters. Listens to the
/// repository, so that changes from other devices show up right away.
class BacklogViewModel extends ChangeNotifier {
  /// Starts listening to the tasks and statuses. [today], which defaults to
  /// the current date and can be fixed in tests, decides the next day shown
  /// for recurring tasks.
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
    _taskSubscription = _taskRepository
        .streamBacklog(_today)
        .listen(_onTasks, onError: _onLoadError);
  }

  final TaskRepository _taskRepository;

  /// Search and filters shared with the board and the calendar.
  final TaskFilterViewModel filterViewModel;

  /// The signed-in user, who opens task details from the backlog.
  final User user;

  final DateTime _today;
  List<ScheduledTask> _tasks = <ScheduledTask>[];
  List<TaskStatus> _statuses = <TaskStatus>[];
  bool _isLoading = true;
  String? _loadError;
  bool _showsCompleted = false;
  late StreamSubscription<List<TaskStatus>> _statusSubscription;
  late StreamSubscription<List<ScheduledTask>> _taskSubscription;

  DateTime get today => _today;

  /// Whether the tasks haven't arrived yet.
  bool get isLoading => _isLoading;

  /// Why the tasks couldn't be loaded, or null.
  String? get loadError => _loadError;

  /// Whether the team has any task at all, to tell an empty backlog apart
  /// from one whose tasks are all hidden by the filters.
  bool get hasTasks => _tasks.isNotEmpty;

  /// Whether any task matches the search and filters.
  bool get hasMatchingTasks => _matching.isNotEmpty;

  /// Whether the finished tasks are listed, rather than only counted.
  bool get showsCompleted => _showsCompleted;

  /// Unfinished one-time tasks, earliest day first and the most urgent first
  /// within a day, because they are what the team still has to do.
  List<ScheduledTask> get scheduledTasks {
    return _matching.where((ScheduledTask scheduled) {
      return !scheduled.task.isRecurring &&
          !isDone(scheduled.occurrence.statusId);
    }).toList()..sort(_compareByDateThenPriority);
  }

  /// Recurring tasks, most urgent first, then by title. Each repeats, so
  /// none of them is ever finished as a whole.
  List<ScheduledTask> get recurringTasks {
    return _matching
        .where((ScheduledTask scheduled) => scheduled.task.isRecurring)
        .toList()
      ..sort(_compareByPriorityThenTitle);
  }

  /// Finished one-time tasks, most recent day first.
  List<ScheduledTask> get completedTasks {
    return _matching.where((ScheduledTask scheduled) {
      return !scheduled.task.isRecurring &&
          isDone(scheduled.occurrence.statusId);
    }).toList()..sort((ScheduledTask a, ScheduledTask b) {
      return b.occurrence.date.compareTo(a.occurrence.date);
    });
  }

  /// Whether the status with [statusId] counts as finished.
  bool isDone(String statusId) {
    return _statusWithId(statusId)?.isDone ?? false;
  }

  /// Name of the status with [statusId], or an empty string while the
  /// statuses are loading.
  String statusName(String statusId) => _statusWithId(statusId)?.name ?? '';

  /// When [scheduled] happens, for its card: the day of a one-time task,
  /// followed by its status once work has started, such as "Tomorrow · In
  /// Progress", or the next day of a recurring one, such as "Next: Today".
  String scheduleNote(ScheduledTask scheduled) {
    final String day = formatDayLabel(scheduled.occurrence.date, _today);
    if (scheduled.task.isRecurring) {
      return 'Next: $day';
    }
    final String statusId = scheduled.occurrence.statusId;
    final bool isStarted =
        _statuses.isNotEmpty &&
        statusId != _statuses.first.id &&
        !isDone(statusId);
    return isStarted ? '$day · ${statusName(statusId)}' : day;
  }

  /// Lists the finished tasks when they are hidden, and hides them again
  /// otherwise.
  void toggleCompleted() {
    _showsCompleted = !_showsCompleted;
    notifyListeners();
  }

  @override
  void dispose() {
    filterViewModel.removeListener(notifyListeners);
    _statusSubscription.cancel();
    _taskSubscription.cancel();
    super.dispose();
  }

  /// The tasks that match the shared search and filters.
  Iterable<ScheduledTask> get _matching {
    return _tasks.where((ScheduledTask scheduled) {
      return filterViewModel.filter.matches(scheduled.task);
    });
  }

  TaskStatus? _statusWithId(String statusId) {
    for (final TaskStatus status in _statuses) {
      if (status.id == statusId) {
        return status;
      }
    }
    return null;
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
        : 'The tasks could not be loaded. Please try again.';
    notifyListeners();
  }
}

/// Orders earlier days first, then higher priorities, then titles.
int _compareByDateThenPriority(ScheduledTask a, ScheduledTask b) {
  final int byDate = a.occurrence.date.compareTo(b.occurrence.date);
  if (byDate != 0) {
    return byDate;
  }
  return _compareByPriorityThenTitle(a, b);
}

/// Orders higher priorities first, then titles alphabetically.
int _compareByPriorityThenTitle(ScheduledTask a, ScheduledTask b) {
  final int byPriority = b.task.priority.index - a.task.priority.index;
  if (byPriority != 0) {
    return byPriority;
  }
  return a.task.title.compareTo(b.task.title);
}
