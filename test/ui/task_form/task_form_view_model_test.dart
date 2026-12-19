import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/repository_exception.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/project.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/task_type.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/task_form/view_model/task_form_view_model.dart';

const User _user = User(id: 'user-1', email: 'a@b.c', name: 'Aisha');

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);

/// Repository whose saves always fail with [message].
class _FailingTaskRepository extends FakeTaskRepository {
  new(this.message);

  final String message;

  @override
  Future<Task> createTask(TaskDraft draft) async {
    throw RepositoryException(message);
  }
}

void main() {
  late FakeTaskRepository repository;
  late FakeProjectRepository projects;
  late TaskFormViewModel viewModel;

  setUp(() {
    repository = FakeTaskRepository();
    projects = FakeProjectRepository(
      projects: const <Project>[
        Project(id: 'p-web', name: 'Web Client'),
        Project(id: 'p-old', name: 'Old site', isArchived: true),
      ],
    );
    viewModel = TaskFormViewModel(
      taskRepository: repository,
      projectRepository: projects,
      user: _user,
      startDate: DateTime(2026, 3, 12, 15, 30),
      today: _today,
    );
  });

  tearDown(() => viewModel.dispose());

  test('starts as a medium one-time task of 30 minutes on the given day', () {
    expect(viewModel.priority, Priority.medium);
    expect(viewModel.isRecurring, isFalse);
    expect(viewModel.estimatedMinutes, 30);
    expect(viewModel.startDate, _today);
    expect(viewModel.titleError, isNull);
    expect(viewModel.scheduleSummary, 'Once, on Thursday, 12 March');
  });

  test('saving without a title shows an error and stores nothing', () async {
    viewModel.onTitleChanged('   ');

    expect(await viewModel.submit(), isNull);
    expect(viewModel.titleError, 'Enter a title');
    expect(await repository.streamScheduledTasks(_today).first, isEmpty);
  });

  test('saves a one-time task assigned to the user on its day', () async {
    viewModel
      ..onTitleChanged('  Write tests  ')
      ..onDescriptionChanged('For the form')
      ..selectPriority(Priority.high)
      ..selectEstimate(90);

    final Task? task = await viewModel.submit();

    expect(task?.title, 'Write tests');
    expect(task?.description, 'For the form');
    expect(task?.priority, Priority.high);
    expect(task?.estimatedMinutes, 90);
    expect(task?.assigneeIds, <String>['user-1']);
    expect(task?.isRecurring, isFalse);
    final List<ScheduledTask> day = await repository
        .streamScheduledTasks(_today)
        .first;
    expect(day.single.task.title, 'Write tests');
  });

  test('saves a recurring task with the chosen frequency', () async {
    viewModel
      ..onTitleChanged('Standup')
      ..selectRecurrence(true)
      ..selectFrequency(RecurrenceFrequency.weekly);

    final Task? task = await viewModel.submit();

    expect(task?.recurrence, RecurrenceFrequency.weekly);
    final List<ScheduledTask> nextWeek = await repository
        .streamScheduledTasks(DateTime(2026, 3, 19))
        .first;
    expect(nextWeek.single.task.title, 'Standup');
  });

  test('switching back to one-time drops the recurrence', () async {
    viewModel
      ..onTitleChanged('Demo')
      ..selectRecurrence(true)
      ..selectRecurrence(false);

    expect((await viewModel.submit())?.recurrence, isNull);
  });

  test('summaries describe each schedule', () {
    viewModel.selectRecurrence(true);
    expect(viewModel.scheduleSummary, 'Every day from 12 March');

    viewModel.selectFrequency(RecurrenceFrequency.weekly);
    expect(viewModel.scheduleSummary, 'Every Thursday from 12 March');

    viewModel
      ..selectFrequency(RecurrenceFrequency.monthly)
      ..selectStartDate(DateTime(2026, 3, 31));
    expect(
      viewModel.scheduleSummary,
      'On day 31 of every month from 31 March, '
      'skipping months without that day',
    );
  });

  test('picker starts today, or earlier when opened on a past day', () {
    expect(viewModel.firstSelectableDate, _today);
    expect(viewModel.lastSelectableDate, DateTime(2028, 3, 12));

    viewModel.selectStartDate(DateTime(2026, 3, 9));
    expect(viewModel.firstSelectableDate, DateTime(2026, 3, 9));
  });

  test('offers active projects and saves the chosen one', () async {
    await pumpEventQueue();
    expect(viewModel.projectLabel, 'None');
    expect(viewModel.projectOptions.map((Project p) => p.name), <String>[
      'Web Client',
    ]);

    viewModel
      ..onTitleChanged('Fix Safari drag')
      ..selectProject('p-web');
    expect(viewModel.projectLabel, 'Web Client');

    expect((await viewModel.submit())?.projectId, 'p-web');
  });

  test('offers the task types and saves the chosen one', () async {
    await pumpEventQueue();
    expect(viewModel.typeLabel, 'None');
    expect(viewModel.typeOptions.map((TaskType t) => t.name), <String>[
      'Bug',
      'Feature',
      'Operations',
      'Research',
    ]);

    viewModel
      ..onTitleChanged('Fix Safari drag')
      ..selectType('bug');
    expect(viewModel.typeLabel, 'Bug');

    expect((await viewModel.submit())?.typeId, 'bug');
  });

  test('edits an existing task and keeps its schedule', () async {
    final Task original = await repository.createTask(
      TaskDraft(
        title: 'Draft',
        description: 'Old',
        priority: Priority.low,
        estimatedMinutes: 15,
        recurrence: RecurrenceFrequency.weekly,
        startDate: _today,
      ),
    );
    final TaskFormViewModel editing = TaskFormViewModel(
      taskRepository: repository,
      projectRepository: projects,
      user: _user,
      startDate: original.startDate,
      editedTask: original,
      today: _today,
    );
    await pumpEventQueue();

    expect(editing.isEditing, isTrue);
    expect(editing.initialTitle, 'Draft');
    expect(editing.priority, Priority.low);
    expect(editing.isRecurring, isTrue);
    expect(editing.editScheduleNote, contains('can’t be changed'));

    editing
      ..onTitleChanged('Final')
      ..selectPriority(Priority.high)
      ..selectType('feature')
      ..selectProject('p-web');
    final Task? saved = await editing.submit();

    expect(saved?.id, original.id);
    final ScheduledTask stored =
        (await repository.streamScheduledTasks(DateTime(2026, 3, 19)).first)
            .single;
    expect(stored.task.title, 'Final');
    expect(stored.task.description, 'Old');
    expect(stored.task.priority, Priority.high);
    expect(stored.task.typeId, 'feature');
    expect(stored.task.projectId, 'p-web');
    expect(stored.task.recurrence, RecurrenceFrequency.weekly);
    editing.dispose();
  });

  test('shows the repository error when saving fails', () async {
    final TaskFormViewModel failing = TaskFormViewModel(
      taskRepository: _FailingTaskRepository('Offline'),
      projectRepository: projects,
      user: _user,
      startDate: _today,
      today: _today,
    )..onTitleChanged('Demo');

    expect(await failing.submit(), isNull);
    expect(failing.errorMessage, 'Offline');
    expect(failing.isSaving, isFalse);

    failing.onTitleChanged('Demo 2');
    expect(failing.errorMessage, isNull);
    failing.dispose();
  });
}
