import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/repository_exception.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/project.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/task_status.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/domain/models/user_role.dart';
import 'package:task_flow/ui/team/view_model/team_view_model.dart';

/// Team whose member list fails to load.
class _BrokenMembers extends FakeMemberRepository {
  @override
  Stream<List<User>> streamMembers() {
    return Stream<List<User>>.error(const RepositoryException('Offline'));
  }
}

/// Signs in as [userId]; in the fake team user-1 is the admin.
Future<TeamViewModel> _open({
  required String userId,
  FakeTaskRepository? tasks,
  FakeProjectRepository? projects,
}) async {
  final TeamViewModel viewModel = TeamViewModel(
    memberRepository: FakeMemberRepository(),
    projectRepository: projects ?? FakeProjectRepository(),
    taskRepository: tasks ?? FakeTaskRepository(),
    user: User(id: userId, email: '$userId@taskflow.app', name: userId),
  );
  await pumpEventQueue();
  return viewModel;
}

void main() {
  test('knows the admin from the member list', () async {
    final TeamViewModel admin = await _open(userId: 'user-1');
    final TeamViewModel member = await _open(userId: 'user-2');

    expect(admin.isAdmin, isTrue);
    expect(member.isAdmin, isFalse);
    expect(admin.members.map((User m) => m.name), <String>[
      'Aisha Khan',
      'Elena Petrou',
      'Marco Rossi',
    ]);
    admin.dispose();
    member.dispose();
  });

  test('members can change nothing', () async {
    final TeamViewModel member = await _open(userId: 'user-2');

    const String refused = 'Only admins can change this.';
    expect(await member.createProject('Mobile App'), refused);
    expect(
      await member.changeRole(member.members.last, UserRole.admin),
      refused,
    );
    expect(await member.deleteStatus(member.statuses.first), refused);
    member.dispose();
  });

  test('admins change roles but never remove the last admin', () async {
    final TeamViewModel admin = await _open(userId: 'user-1');
    final User aisha = admin.members.first;

    expect(
      await admin.changeRole(aisha, UserRole.member),
      'The team needs at least one admin.',
    );

    expect(await admin.changeRole(admin.members[1], UserRole.admin), isNull);
    await pumpEventQueue();
    expect(admin.members[1].isAdmin, isTrue);
    admin.dispose();
  });

  test('admins create, rename and archive projects', () async {
    final TeamViewModel admin = await _open(userId: 'user-1');

    expect(await admin.createProject('  Web Client '), isNull);
    expect(await admin.createProject('Backend'), isNull);
    expect(
      await admin.createProject('web client'),
      'That name is already taken.',
    );
    expect(await admin.createProject('  '), 'Enter a name');
    await pumpEventQueue();

    await admin.toggleArchived(admin.projects.first);
    await pumpEventQueue();
    expect(
      admin.projects.map((Project p) => '${p.name} ${p.isArchived}'),
      <String>['Web Client false', 'Backend true'],
    );

    await admin.renameProject(admin.projects.first, 'Web App');
    await pumpEventQueue();
    expect(admin.projects.first.name, 'Web App');
    admin.dispose();
  });

  test('admins choose who is in a project; members can’t', () async {
    final FakeProjectRepository projects = FakeProjectRepository(
      projects: const <Project>[Project(id: 'project-1', name: 'Web')],
    );
    final TeamViewModel admin = await _open(
      userId: 'user-1',
      projects: projects,
    );
    final TeamViewModel member = await _open(
      userId: 'user-2',
      projects: projects,
    );
    final Project web = admin.projects.single;

    expect(admin.memberCountLabel(web), '0 members');
    expect(
      await admin.updateProjectMembers(web, <String>['user-2', 'user-3']),
      isNull,
    );
    expect(await admin.updateProjectMembers(web, <String>['user-3']), isNull);
    await pumpEventQueue();

    expect(admin.memberIdsOf(web), <String>['user-3']);
    expect(admin.memberCountLabel(web), '1 member');
    expect(
      await member.updateProjectMembers(web, <String>['user-2']),
      'Only admins can change this.',
    );
    admin.dispose();
    member.dispose();
  });

  test('deleting a custom status moves its tasks to the first', () async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    final TaskStatus review = await tasks.createStatus(
      name: 'In Review',
      order: 25,
    );
    final DateTime today = DateTime(2026, 3, 12);
    final String taskId = (await tasks.createTask(
      TaskDraft(
        title: 'Demo',
        priority: Priority.low,
        estimatedMinutes: 30,
        startDate: today,
      ),
    )).id;
    await tasks.updateOccurrenceStatus(
      taskId: taskId,
      date: today,
      statusId: review.id,
    );
    final TeamViewModel admin = await _open(userId: 'user-1', tasks: tasks);

    expect(await admin.deleteStatus(admin.statuses.first), isNotNull);
    expect(
      await admin.renameStatus(review, 'to do'),
      'A status named "to do" already exists',
    );
    expect(await admin.deleteStatus(review), isNull);
    await pumpEventQueue();

    expect(admin.statuses.map((TaskStatus s) => s.name), <String>[
      'To Do',
      'In Progress',
      'Completed',
    ]);
    final ScheduledTask demo =
        (await tasks.streamScheduledTasks(today).first).single;
    expect(demo.occurrence.statusId, 'to-do');
    admin.dispose();
  });

  test('shows load errors instead of crashing', () async {
    final TeamViewModel viewModel = TeamViewModel(
      memberRepository: _BrokenMembers(),
      projectRepository: FakeProjectRepository(),
      taskRepository: FakeTaskRepository(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
    );
    await pumpEventQueue();

    expect(viewModel.loadError, 'Offline');
    expect(viewModel.isAdmin, isFalse);
    viewModel.dispose();
  });

  test('shows each member’s open work this week', () async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    final DateTime today = DateTime(2026, 3, 12);
    for (final int minutes in <int>[30, 90]) {
      await tasks.createTask(
        TaskDraft(
          title: 'Task $minutes',
          priority: Priority.low,
          estimatedMinutes: minutes,
          assigneeIds: const <String>['user-2'],
          startDate: today,
        ),
      );
    }
    final TeamViewModel viewModel = TeamViewModel(
      memberRepository: FakeMemberRepository(),
      projectRepository: FakeProjectRepository(),
      taskRepository: tasks,
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: today,
    );
    await pumpEventQueue();

    final User elena = viewModel.members[1];
    expect(viewModel.workloadLabel(elena), '2 open tasks · 2h this week');
    expect(
      viewModel.workloadLabel(viewModel.members.first),
      'No open tasks this week',
    );
    viewModel.dispose();
  });

  test('admins remove and restore members, but not themselves', () async {
    final TeamViewModel admin = await _open(userId: 'user-1');
    final User elena = admin.members[1];

    expect(
      await admin.removeMember(admin.members.first),
      'You can’t remove yourself from the team.',
    );
    expect(await admin.removeMember(elena), isNull);
    await pumpEventQueue();

    expect(admin.members.map((User m) => m.name), <String>[
      'Aisha Khan',
      'Marco Rossi',
    ]);
    expect(admin.removedMembers.single.name, 'Elena Petrou');

    expect(await admin.restoreMember(admin.removedMembers.single), isNull);
    await pumpEventQueue();
    expect(admin.members, hasLength(3));
    expect(admin.removedMembers, isEmpty);
    admin.dispose();
  });

  test('members can’t remove anyone', () async {
    final TeamViewModel member = await _open(userId: 'user-2');

    expect(
      await member.removeMember(member.members.last),
      'Only admins can change this.',
    );
    member.dispose();
  });

  test('counts this week’s progress from Monday to Sunday', () async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    // Thursday; the week runs from Monday 9 to Sunday 15 March.
    final DateTime today = DateTime(2026, 3, 12);
    for (final int day in <int>[10, 11, 12, 15, 16]) {
      await tasks.createTask(
        TaskDraft(
          title: 'Task on $day',
          priority: Priority.low,
          estimatedMinutes: 30,
          assigneeIds: const <String>['user-2'],
          startDate: DateTime(2026, 3, day),
        ),
      );
    }
    final ScheduledTask tuesday =
        (await tasks.streamScheduledTasks(DateTime(2026, 3, 10)).first).single;
    await tasks.updateOccurrenceStatus(
      taskId: tuesday.task.id,
      date: DateTime(2026, 3, 10),
      statusId: 'completed',
    );
    final TeamViewModel viewModel = TeamViewModel(
      memberRepository: FakeMemberRepository(),
      projectRepository: FakeProjectRepository(),
      taskRepository: tasks,
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: today,
    );
    await pumpEventQueue();

    expect(viewModel.weekProgress.done, 1);
    expect(viewModel.weekProgress.total, 4);
    expect(viewModel.progressLabel, '1 of 4 tasks done this week');
    // Workload looks ahead from today, so Tuesday and Wednesday are left
    // out and next Monday counts.
    expect(
      viewModel.workloadLabel(viewModel.members[1]),
      '3 open tasks · 1h 30m this week',
    );
    viewModel.dispose();
  });

  test('says when the week has no tasks', () async {
    final TeamViewModel viewModel = await _open(userId: 'user-1');

    expect(viewModel.progressLabel, 'No tasks this week');
    expect(viewModel.weekProgress.fraction, 0);
    viewModel.dispose();
  });
}
