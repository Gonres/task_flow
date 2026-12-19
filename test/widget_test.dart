import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_flow/data/repositories/auth/fake_auth_repository.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/repository_exception.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/project.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/task_flow_app.dart';
import 'package:task_flow/ui/backlog/widgets/backlog_small_pane.dart';
import 'package:task_flow/ui/backlog/widgets/backlog_task_list.dart';
import 'package:task_flow/ui/calendar/calendar_days/calendar_week_strip_panel.dart';
import 'package:task_flow/ui/calendar/calendar_days/month_day_tile.dart';
import 'package:task_flow/ui/calendar/calendar_pane/calendar_header_panel.dart';
import 'package:task_flow/ui/core/widgets/name_dialog.dart';
import 'package:task_flow/ui/core/widgets/task_tile.dart';
import 'package:task_flow/ui/home/home_screen/add_task_button.dart';
import 'package:task_flow/ui/home/home_screen/home_screen.dart';
import 'package:task_flow/ui/home/status_filter/add_status_button.dart';
import 'package:task_flow/ui/home/status_filter/status_filter_tile.dart';
import 'package:task_flow/ui/login/login_form/login_form_panel.dart';
import 'package:task_flow/ui/login/login_screen/sign_up_prompt_panel.dart';
import 'package:task_flow/ui/profile/widgets/profile_button.dart';
import 'package:task_flow/ui/profile/widgets/profile_dialog.dart';
import 'package:task_flow/ui/sign_up/widgets/sign_up_form_panel.dart';
import 'package:task_flow/ui/task_detail/task_detail_screen/task_detail_screen.dart';
import 'package:task_flow/ui/task_filter/filter_bar/no_matching_tasks_placeholder.dart';
import 'package:task_flow/ui/task_filter/filter_bar/search_button.dart';
import 'package:task_flow/ui/task_filter/filter_bar/search_standalone_field.dart';
import 'package:task_flow/ui/task_filter/filter_dialog/filter_button.dart';
import 'package:task_flow/ui/task_form/task_dialog/task_form_header_panel.dart';
import 'package:task_flow/ui/task_form/task_fields/project_standalone_field.dart';
import 'package:task_flow/ui/task_form/task_fields/title_standalone_field.dart';
import 'package:task_flow/ui/task_form/task_fields/type_standalone_field.dart';
import 'package:task_flow/ui/team/team_pane/team_small_pane.dart';

void main() {
  testWidgets('login screen shows validation errors on empty submit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );

    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pump();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('create account opens sign-up and back returns to login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );

    await tester.ensureVisible(
      find.byKey(SignUpPromptPanel.createAccountButtonKey),
    );
    await tester.tap(find.byKey(SignUpPromptPanel.createAccountButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(SignUpFormPanel.createAccountButtonKey),
    );
    await tester.tap(find.byKey(SignUpFormPanel.createAccountButtonKey));
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('signing in opens the home screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );

    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Today'), findsWidgets);
    expect(find.text('No tasks here'), findsOneWidget);

    await tester.tap(find.text('Backlog'));
    await tester.pumpAndSettle();

    expect(find.byType(BacklogSmallPane), findsOneWidget);
    expect(find.text('No tasks here'), findsOneWidget);
  });

  testWidgets('a user still signed in starts on the home screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
        initialUser: const User(
          id: 'user-1',
          email: 'aisha@taskflow.app',
          name: 'aisha',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('the backlog lists every task by section', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    final DateTime today = DateTime.now();
    await tasks.createTask(
      TaskDraft(
        title: 'Prepare demo',
        priority: Priority.high,
        estimatedMinutes: 60,
        startDate: DateTime(today.year, today.month, today.day + 3),
      ),
    );
    await tasks.createTask(
      TaskDraft(
        title: 'Standup',
        priority: Priority.low,
        estimatedMinutes: 15,
        recurrence: RecurrenceFrequency.daily,
        startDate: DateTime(today.year, today.month, today.day),
      ),
    );
    final Task done = await tasks.createTask(
      TaskDraft(
        title: 'Fix login',
        priority: Priority.medium,
        estimatedMinutes: 30,
        startDate: DateTime(today.year, today.month, today.day),
      ),
    );
    await tasks.updateOccurrenceStatus(
      taskId: done.id,
      date: DateTime(today.year, today.month, today.day),
      statusId: 'completed',
    );
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Backlog'));
    await tester.pumpAndSettle();

    expect(find.text('Scheduled · 1'), findsOneWidget);
    expect(find.text('Prepare demo'), findsOneWidget);
    expect(find.text('Recurring · 1'), findsOneWidget);
    expect(find.text('Next: Today'), findsOneWidget);
    expect(find.text('Fix login'), findsNothing);

    await tester.tap(find.byKey(BacklogTaskList.completedButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Fix login'), findsOneWidget);
  });

  testWidgets('the profile switches to dark mode and signs out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ProfileButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.text('Aisha Khan'), findsOneWidget);
    expect(find.text('aisha@taskflow.app · Admin'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Appearance'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(ProfileDialog.signOutButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('the + button creates a task on the new task screen', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AddTaskButton.buttonKey));
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);

    await tester.tap(find.byKey(TaskFormHeaderPanel.saveButtonKey));
    await tester.pump();
    expect(find.text('Enter a title'), findsOneWidget);

    await tester.enterText(
      find.byKey(TitleStandaloneField.fieldKey),
      'Prepare demo',
    );
    await tester.tap(find.byKey(TaskFormHeaderPanel.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('New task'), findsNothing);
    expect(find.text('Created "Prepare demo"'), findsOneWidget);
    expect(find.byType(TaskTile), findsOneWidget);

    await tester.longPress(find.byType(TaskTile));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'In Progress'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskTile), findsNothing);
    await tester.tap(find.text('In Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Prepare demo'), findsOneWidget);
  });

  testWidgets('adding a custom status shows its column', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(AddStatusButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AddStatusButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(NameDialog.fieldKey), 'Review');
    await tester.pump();
    await tester.tap(find.byKey(NameDialog.confirmButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Added "Review"'), findsOneWidget);
    expect(find.widgetWithText(StatusFilterTile, 'Review'), findsOneWidget);
  });

  testWidgets('tapping a card opens its details for subtasks and comments', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    await tasks.createTask(
      TaskDraft(
        title: 'Design onboarding',
        priority: Priority.high,
        estimatedMinutes: 180,
        assigneeIds: const <String>['user-1'],
        startDate: DateTime.now(),
      ),
    );
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TaskTile));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailScreen), findsOneWidget);
    expect(find.text('Aisha Khan'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Add subtask'),
      'Wireframes',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('Wireframes'), findsOneWidget);
    expect(find.text('0 of 1'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Write a comment'),
      'Looks good',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Looks good'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Comments 1'), findsOneWidget);
    expect(find.text('Looks good'), findsOneWidget);
  });

  testWidgets('the calendar shows the week and the month', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    await tasks.createTask(
      TaskDraft(
        title: 'Plan sprint',
        priority: Priority.medium,
        estimatedMinutes: 60,
        startDate: DateTime.now(),
      ),
    );
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Plan sprint'), findsOneWidget);
    expect(find.textContaining('Today · '), findsOneWidget);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.byType(MonthDayTile), findsWidgets);
    expect(find.text('Plan sprint'), findsOneWidget);

    // The day view shows the week above the day's tasks.
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarWeekStripPanel), findsOneWidget);
    expect(find.byKey(CalendarHeaderPanel.todayButtonKey), findsNothing);
    await tester.tap(find.byKey(CalendarHeaderPanel.nextButtonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(CalendarHeaderPanel.todayButtonKey), findsOneWidget);
    await tester.tap(find.byKey(CalendarHeaderPanel.todayButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();

    // Tapping the title jumps to a month picked from the date picker.
    final int nextYear = DateTime.now().year + 1;
    await tester.tap(find.byKey(CalendarHeaderPanel.titleButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Go to month'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '01/15/$nextYear');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('January $nextYear'), findsOneWidget);
  });

  testWidgets('the calendar still shows its days when tasks fail to load', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: _OfflineCalendarRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();

    expect(find.text('Can’t reach the server.'), findsOneWidget);
    expect(find.textContaining('Today · '), findsOneWidget);
    expect(find.text('No tasks'), findsNothing);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.byType(MonthDayTile), findsWidgets);
  });

  testWidgets('search and filters narrow the board and can be cleared', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    for (final (String title, Priority priority) in <(String, Priority)>[
      ('Fix login bug', Priority.high),
      ('Write release notes', Priority.low),
    ]) {
      await tasks.createTask(
        TaskDraft(
          title: title,
          priority: priority,
          estimatedMinutes: 30,
          assigneeIds: const <String>['user-1'],
          startDate: DateTime.now(),
        ),
      );
    }
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();
    expect(find.byType(TaskTile), findsNWidgets(2));

    await tester.tap(find.byKey(SearchButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(SearchStandaloneField.fieldKey), 'login');
    await tester.pumpAndSettle();
    expect(find.byType(TaskTile), findsOneWidget);
    expect(find.text('Fix login bug'), findsOneWidget);

    await tester.enterText(find.byKey(SearchStandaloneField.fieldKey), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks'), findsOneWidget);
    await tester.tap(find.byKey(NoMatchingTasksPlaceholder.clearButtonKey));
    await tester.pumpAndSettle();
    expect(find.byType(TaskTile), findsNWidgets(2));

    await tester.tap(find.byKey(FilterButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Low'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Write release notes'), findsOneWidget);
    expect(find.text('Fix login bug'), findsNothing);
    expect(find.widgetWithText(InputChip, 'Low'), findsOneWidget);
  });

  testWidgets('an admin manages the team on the Team tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Team').last);
    await tester.pumpAndSettle();
    expect(find.text('Aisha Khan (you)'), findsOneWidget);
    expect(find.textContaining('You’re an admin'), findsOneWidget);
    expect(find.text('No tasks this week'), findsOneWidget);

    await tester.tap(find.byTooltip('Manage Elena Petrou'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from team'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Removed · 1'), findsOneWidget);

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Removed · 1'), findsNothing);
    expect(find.text('Elena Petrou'), findsOneWidget);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TeamSmallPane.newProjectButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(NameDialog.fieldKey), 'Mobile App');
    await tester.pump();
    await tester.tap(find.byKey(NameDialog.confirmButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Mobile App'), findsOneWidget);

    await tester.tap(find.text('Statuses'));
    await tester.pumpAndSettle();
    expect(find.text('Built in · counts as finished'), findsOneWidget);
  });

  testWidgets('a task can be put in a project and filtered by it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(
          projects: const <Project>[Project(id: 'p-web', name: 'Web Client')],
        ),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AddTaskButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(TitleStandaloneField.fieldKey),
      'Fix Safari drag',
    );
    await tester.ensureVisible(find.byKey(ProjectStandaloneField.fieldKey));
    await tester.tap(find.byKey(ProjectStandaloneField.fieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Web Client').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TaskFormHeaderPanel.saveButtonKey));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(TaskTile),
        matching: find.text('Web Client'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(FilterButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Web Client'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Web Client'), findsOneWidget);
    expect(find.byType(TaskTile), findsOneWidget);
  });

  testWidgets('a task gets a type, shown on its card and filterable', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AddTaskButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(TitleStandaloneField.fieldKey),
      'Fix Safari drag',
    );
    await tester.ensureVisible(find.byKey(TypeStandaloneField.fieldKey));
    await tester.tap(find.byKey(TypeStandaloneField.fieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bug').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TaskFormHeaderPanel.saveButtonKey));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(TaskTile), matching: find.text('Bug')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(FilterButton.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Feature'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Feature'), findsOneWidget);
    expect(find.byType(TaskTile), findsNothing);
    expect(find.text('No matching tasks'), findsOneWidget);
  });

  testWidgets('the task menu edits and deletes a task', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    await tasks.createTask(
      TaskDraft(
        title: 'Draft notes',
        priority: Priority.low,
        estimatedMinutes: 30,
        assigneeIds: const <String>['user-1'],
        startDate: DateTime.now(),
      ),
    );
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
        memberRepository: FakeMemberRepository(),
        projectRepository: FakeProjectRepository(),
      ),
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.emailFieldKey),
      'aisha@taskflow.app',
    );
    await tester.enterText(
      find.byKey(LoginFormPanel.passwordFieldKey),
      'password123',
    );
    await tester.tap(find.byKey(LoginFormPanel.signInButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TaskTile));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(TaskDetailScreen.menuKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
    await tester.enterText(
      find.byKey(TitleStandaloneField.fieldKey),
      'Release notes',
    );
    await tester.tap(find.byKey(TaskFormHeaderPanel.saveButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Release notes'), findsOneWidget);

    await tester.tap(find.byKey(TaskDetailScreen.menuKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskDetailScreen), findsNothing);
    expect(find.byType(TaskTile), findsNothing);
  });
}

/// Repository whose calendar tasks fail to load, like Supabase offline.
class _OfflineCalendarRepository extends FakeTaskRepository {
  @override
  Stream<List<ScheduledTask>> streamScheduledTasksBetween({
    required DateTime first,
    required DateTime last,
  }) {
    return Stream<List<ScheduledTask>>.error(
      const RepositoryException('Can’t reach the server.'),
    );
  }
}
