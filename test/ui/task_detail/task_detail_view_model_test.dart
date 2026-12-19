import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/project.dart';
import 'package:task_flow/domain/models/project_membership.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/subtask.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/task_detail/view_model/task_detail_view_model.dart';

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);
const User _user = User(id: 'user-1', email: 'a@b.c', name: 'Aisha Khan');

void main() {
  late FakeTaskRepository repository;
  late Task task;
  late TaskDetailViewModel viewModel;

  Future<TaskDetailViewModel> open(Task task, {DateTime? date}) async {
    final TaskDetailViewModel result = TaskDetailViewModel(
      taskRepository: repository,
      memberRepository: FakeMemberRepository(),
      projectRepository: FakeProjectRepository(),
      user: _user,
      taskId: task.id,
      date: date ?? _today,
      now: () => DateTime(2026, 3, 12, 14),
    );
    await pumpEventQueue();
    return result;
  }

  setUp(() async {
    repository = FakeTaskRepository();
    task = await repository.createTask(
      TaskDraft(
        title: 'Design onboarding',
        priority: Priority.high,
        estimatedMinutes: 180,
        assigneeIds: const <String>['user-1'],
        startDate: _today,
      ),
    );
    viewModel = await open(task);
  });

  tearDown(() => viewModel.dispose());

  test('loads the task with its status, schedule and assignees', () {
    expect(viewModel.isLoading, isFalse);
    expect(viewModel.task?.title, 'Design onboarding');
    expect(viewModel.status?.name, 'To Do');
    expect(viewModel.scheduleLabel, 'Thursday, 12 March · one-time');
    expect(viewModel.assigneeNames, <String>['Aisha Khan']);
  });

  test('reports a task that is not scheduled on the day', () async {
    final TaskDetailViewModel otherDay = await open(
      task,
      date: DateTime(2026, 3, 13),
    );

    expect(otherDay.isMissing, isTrue);
    expect(otherDay.task, isNull);
    otherDay.dispose();
  });

  test('changes the status on the shown day', () async {
    expect(await viewModel.changeStatus(viewModel.statuses[1]), isNull);
    await pumpEventQueue();

    expect(viewModel.status?.name, 'In Progress');
  });

  test('adds and checks off subtasks', () async {
    expect(await viewModel.addSubtask('  Wireframes '), isNull);
    expect(await viewModel.addSubtask('Hand-off'), isNull);
    await pumpEventQueue();

    expect(viewModel.subtasks.map((Subtask s) => s.title), <String>[
      'Wireframes',
      'Hand-off',
    ]);
    expect(viewModel.doneSubtaskCount, 0);

    await viewModel.toggleSubtask(viewModel.subtasks.first);
    await pumpEventQueue();
    expect(viewModel.doneSubtaskCount, 1);
    expect(viewModel.subtasks.first.isDone, isTrue);
  });

  test('refuses empty subtasks and comments', () async {
    expect(await viewModel.addSubtask('  '), 'Enter a name for the step');
    expect(await viewModel.addComment(''), 'Write a comment first');
  });

  test('posts comments by the user with their age', () async {
    expect(await viewModel.addComment('Illustrations are ready'), isNull);
    await pumpEventQueue();

    expect(viewModel.comments.single.text, 'Illustrations are ready');
    expect(
      viewModel.memberName(viewModel.comments.single.authorId),
      'Aisha Khan',
    );
  });

  test('replaces assignees but never with nobody', () async {
    expect(
      await viewModel.updateAssignees(const <String>[]),
      'Choose at least one member',
    );
    expect(
      await viewModel.updateAssignees(const <String>['user-2', 'user-3']),
      isNull,
    );
    await pumpEventQueue();

    expect(viewModel.assigneeNames, <String>['Elena Petrou', 'Marco Rossi']);
  });

  test('only admins assign, and only members of the task’s project', () async {
    final Task projectTask = await repository.createTask(
      TaskDraft(
        title: 'Ship release',
        priority: Priority.medium,
        estimatedMinutes: 60,
        projectId: 'project-1',
        assigneeIds: const <String>['user-2'],
        startDate: _today,
      ),
    );
    final FakeProjectRepository projects = FakeProjectRepository(
      projects: const <Project>[Project(id: 'project-1', name: 'Web')],
      memberships: const <ProjectMembership>[
        ProjectMembership(projectId: 'project-1', userId: 'user-2'),
      ],
    );
    TaskDetailViewModel openAs(String userId) {
      return TaskDetailViewModel(
        taskRepository: repository,
        memberRepository: FakeMemberRepository(),
        projectRepository: projects,
        user: User(id: userId, email: '$userId@b.c', name: userId),
        taskId: projectTask.id,
        date: _today,
      );
    }

    final TaskDetailViewModel admin = openAs('user-1');
    final TaskDetailViewModel assignee = openAs('user-2');
    await pumpEventQueue();

    expect(admin.canAssign, isTrue);
    expect(admin.assignableMembers.map((User m) => m.name), <String>[
      'Aisha Khan',
      'Elena Petrou',
    ]);
    expect(assignee.canEdit, isTrue);
    expect(assignee.canAssign, isFalse);
    expect(
      await assignee.updateAssignees(<String>['user-2', 'user-3']),
      'Only admins can choose who is assigned to a task.',
    );
    admin.dispose();
    assignee.dispose();
  });

  test('lets assignees edit but not delete', () {
    expect(viewModel.canEdit, isTrue);
    expect(viewModel.canDelete, isTrue, reason: 'user-1 created it');
  });

  test('outsiders may only comment', () async {
    final Task other = await repository.createTask(
      TaskDraft(
        title: 'Elena’s task',
        priority: Priority.low,
        estimatedMinutes: 15,
        assigneeIds: const <String>['user-2'],
        startDate: _today,
      ),
    );
    final TaskDetailViewModel marco = TaskDetailViewModel(
      taskRepository: repository,
      memberRepository: FakeMemberRepository(),
      projectRepository: FakeProjectRepository(),
      user: const User(id: 'user-3', email: 'm@x.io', name: 'Marco Rossi'),
      taskId: other.id,
      date: _today,
    );
    await pumpEventQueue();

    expect(marco.canEdit, isFalse);
    expect(marco.canDelete, isFalse);
    expect(await marco.addSubtask('Sneaky'), contains('Only the task’s'));
    expect(await marco.deleteTask(), contains('Only admins'));
    expect(await marco.addComment('Can I help?'), isNull);
    marco.dispose();
  });

  test('deleting removes the task from its day', () async {
    expect(await viewModel.deleteTask(), isNull);
    await pumpEventQueue();

    expect(viewModel.isMissing, isTrue);
  });

  test('describes recurring schedules', () async {
    final Task standup = await repository.createTask(
      TaskDraft(
        title: 'Standup',
        priority: Priority.low,
        estimatedMinutes: 15,
        recurrence: RecurrenceFrequency.weekly,
        startDate: _today,
      ),
    );
    final TaskDetailViewModel recurring = await open(standup);

    expect(recurring.scheduleLabel, 'Thursday, 12 March · repeats weekly');
    recurring.dispose();
  });
}
