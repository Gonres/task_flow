import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/project_repository.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../domain/models/priority.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/recurrence_frequency.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/task_draft.dart';
import '../../../domain/models/task_type.dart';
import '../../../domain/models/user.dart';
import '../../../domain/services/date_only.dart';
import '../../core/format/format_long_date.dart';
import '../../core/format/month_names.dart';
import '../../core/format/weekday_names.dart';

/// Holds the task form's state. Saves a new task (UC-01), either once or on
/// a repeating schedule (UC-03), assigned to [user] until members are picked
/// on the task's details. With [editedTask] it changes that task instead;
/// its schedule then stays as it is, because one-time tasks move on the
/// calendar and changing a recurring pattern would rewrite its history.
class TaskFormViewModel extends ChangeNotifier {
  /// Starts a medium-priority, one-time task of 30 minutes on [startDate]
  /// without a type or project, or with the fields of [editedTask], and
  /// loads the types and projects to choose from. [today] defaults to the current date and can
  /// be fixed in tests.
  new({
    required this._taskRepository,
    required ProjectRepository projectRepository,
    required this.user,
    required DateTime startDate,
    this.editedTask,
    DateTime? today,
  }) : _today = dateOnly(today ?? DateTime.now()),
       _startDate = dateOnly(startDate) {
    final Task? task = editedTask;
    if (task != null) {
      _title = task.title;
      _description = task.description;
      _priority = task.priority;
      _isRecurring = task.isRecurring;
      _frequency = task.recurrence ?? RecurrenceFrequency.daily;
      _estimatedMinutes = task.estimatedMinutes;
      _typeId = task.typeId;
      _projectId = task.projectId;
    }
    _typeSubscription = _taskRepository.streamTypes().listen((
      List<TaskType> types,
    ) {
      _types = types;
      notifyListeners();
    }, onError: _ignoreChoiceError);
    _projectSubscription = projectRepository.streamProjects().listen((
      List<Project> projects,
    ) {
      _projects = projects;
      notifyListeners();
    }, onError: _ignoreChoiceError);
  }

  /// Estimates offered in the form, in minutes.
  static const List<int> estimateOptions = <int>[
    15,
    30,
    45,
    60,
    90,
    120,
    180,
    240,
    360,
    480,
  ];

  final TaskRepository _taskRepository;

  /// The signed-in user, who authors the task and is assigned to it.
  final User user;

  /// The task being changed, or null when recording a new one.
  final Task? editedTask;

  final DateTime _today;
  String _title = '';
  String _description = '';
  Priority _priority = Priority.medium;
  bool _isRecurring = false;
  RecurrenceFrequency _frequency = RecurrenceFrequency.daily;
  DateTime _startDate;
  int _estimatedMinutes = 30;
  String? _typeId;
  List<TaskType> _types = <TaskType>[];
  late StreamSubscription<List<TaskType>> _typeSubscription;
  String? _projectId;
  List<Project> _projects = <Project>[];
  late StreamSubscription<List<Project>> _projectSubscription;
  bool _isSaving = false;
  bool _submitted = false;
  String? _errorMessage;

  /// Whether the form changes [editedTask] instead of recording a task.
  bool get isEditing => editedTask != null;

  /// Title the form starts with, for the title field.
  String get initialTitle => editedTask?.title ?? '';

  /// Description the form starts with, for the description field.
  String get initialDescription => editedTask?.description ?? '';

  Priority get priority => _priority;
  bool get isRecurring => _isRecurring;
  RecurrenceFrequency get frequency => _frequency;
  DateTime get startDate => _startDate;
  int get estimatedMinutes => _estimatedMinutes;

  /// Types a task can have, sorted by name.
  List<TaskType> get typeOptions => _types;

  /// Name of the chosen type, or "None" while no type is chosen.
  String get typeLabel {
    for (final TaskType type in _types) {
      if (type.id == _typeId) {
        return type.name;
      }
    }
    return 'None';
  }

  /// Projects a task can belong to: the active ones, because archived
  /// projects are finished, plus the edited task's own project.
  List<Project> get projectOptions {
    return _projects.where((Project p) {
      return !p.isArchived || p.id == editedTask?.projectId;
    }).toList();
  }

  /// Name of the chosen project, or "None" for a standalone task.
  String get projectLabel {
    for (final Project project in _projects) {
      if (project.id == _projectId) {
        return project.name;
      }
    }
    return 'None';
  }

  bool get isSaving => _isSaving;

  /// Error from the last save attempt, such as being offline, or null.
  String? get errorMessage => _errorMessage;

  /// Validation error of the title. Null until the user has tried to save,
  /// so that an empty new form doesn't start with an error.
  String? get titleError {
    if (_submitted && _title.isEmpty) {
      return 'Enter a title';
    }
    return null;
  }

  /// Earliest day the date picker offers: today, or the start date when the
  /// form was opened on a past day, so that the picker can still show it.
  DateTime get firstSelectableDate {
    return _startDate.isBefore(_today) ? _startDate : _today;
  }

  /// Latest day the date picker offers, two years ahead.
  DateTime get lastSelectableDate {
    return DateTime(_today.year + 2, _today.month, _today.day);
  }

  /// One sentence saying when the task will appear, such as "Every Thursday
  /// from 12 March", so that the user can check the schedule before saving.
  String get scheduleSummary {
    if (!_isRecurring) {
      return 'Once, on ${formatLongDate(_startDate)}';
    }
    final String from = '${_startDate.day} ${monthNames[_startDate.month - 1]}';
    return switch (_frequency) {
      RecurrenceFrequency.daily => 'Every day from $from',
      RecurrenceFrequency.weekly =>
        'Every ${weekdayNames[_startDate.weekday - 1]} from $from',
      RecurrenceFrequency.monthly => _monthlySummary(from),
    };
  }

  /// Explains how the edited task's schedule can change, because the form
  /// doesn't offer it: a recurring pattern stays, and one-time tasks move on
  /// the calendar.
  String get editScheduleNote {
    if (_isRecurring) {
      return '$scheduleSummary. A recurring schedule can’t be changed.';
    }
    return 'To move this task to another day, long-press it on the calendar.';
  }

  /// Stores the trimmed title and clears the last save error, because it no
  /// longer applies to the edited input.
  void onTitleChanged(String value) {
    _title = value.trim();
    _errorMessage = null;
    notifyListeners();
  }

  /// Stores the trimmed description. Notifies nobody, because nothing on
  /// screen depends on it.
  void onDescriptionChanged(String value) {
    _description = value.trim();
  }

  void selectPriority(Priority priority) {
    _priority = priority;
    notifyListeners();
  }

  /// Makes the task happen once, on the start date.
  void selectOneTime() {
    _isRecurring = false;
    notifyListeners();
  }

  /// Makes the task repeat with the last chosen frequency, daily at first.
  void selectRecurring() {
    _isRecurring = true;
    notifyListeners();
  }

  void selectFrequency(RecurrenceFrequency frequency) {
    _frequency = frequency;
    notifyListeners();
  }

  /// Sets the day of a one-time task, or the first day of a recurring one,
  /// ignoring the time of day.
  void selectStartDate(DateTime date) {
    _startDate = dateOnly(date);
    notifyListeners();
  }

  /// Gives the task the type with [typeId], or none when null.
  void selectType(String? typeId) {
    _typeId = typeId;
    notifyListeners();
  }

  /// Puts the task in the project with [projectId], or in none when null.
  void selectProject(String? projectId) {
    _projectId = projectId;
    notifyListeners();
  }

  void selectEstimate(int minutes) {
    _estimatedMinutes = minutes;
    notifyListeners();
  }

  /// Validates the form and stores the new task, or the changes to
  /// [editedTask]. Returns the stored task, or
  /// null when validation or saving failed, in which case [titleError] or
  /// [errorMessage] say why. Returns null without doing anything while
  /// another save is in progress.
  Future<Task?> submit() async {
    if (_isSaving) {
      return null;
    }
    _submitted = true;
    if (titleError != null) {
      notifyListeners();
      return null;
    }
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final Task? task = editedTask;
      if (task != null) {
        return await _saveChanges(task);
      }
      return await _taskRepository.createTask(_draft());
    } on RepositoryException catch (exception) {
      _errorMessage = exception.message;
      return null;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Stores the edited fields of [task] and returns it as it now is.
  Future<Task> _saveChanges(Task task) async {
    await _taskRepository.updateTask(
      taskId: task.id,
      title: _title,
      description: _description,
      priority: _priority,
      estimatedMinutes: _estimatedMinutes,
      typeId: _typeId,
      projectId: _projectId,
    );
    return Task(
      id: task.id,
      title: _title,
      description: _description,
      priority: _priority,
      estimatedMinutes: _estimatedMinutes,
      typeId: _typeId,
      projectId: _projectId,
      assigneeIds: task.assigneeIds,
      recurrence: task.recurrence,
      startDate: task.startDate,
      createdById: task.createdById,
      createdAt: task.createdAt,
      escalation: task.escalation,
    );
  }

  TaskDraft _draft() {
    return TaskDraft(
      title: _title,
      description: _description,
      priority: _priority,
      estimatedMinutes: _estimatedMinutes,
      typeId: _typeId,
      projectId: _projectId,
      assigneeIds: <String>[user.id],
      recurrence: _isRecurring ? _frequency : null,
      startDate: _startDate,
    );
  }

  /// Offers no types or projects when they can't be loaded; a task without
  /// them can still be saved, and saving reports any connection problem.
  static void _ignoreChoiceError(Object error) {}

  @override
  void dispose() {
    _typeSubscription.cancel();
    _projectSubscription.cancel();
    super.dispose();
  }

  /// Summary of a monthly schedule starting [from]. Mentions skipped months
  /// for days after the 28th, because those don't exist in every month.
  String _monthlySummary(String from) {
    final String summary = 'On day ${_startDate.day} of every month from $from';
    if (_startDate.day > 28) {
      return '$summary, skipping months without that day';
    }
    return summary;
  }
}
