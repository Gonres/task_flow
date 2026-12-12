import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:task_flow/data/repositories/fake_auth_repository.dart';
import 'package:task_flow/data/repositories/fake_task_repository.dart';
import 'package:task_flow/task_flow_app.dart';
import 'package:task_flow/ui/home/widgets/add_status_button.dart';
import 'package:task_flow/ui/home/widgets/add_status_dialog.dart';
import 'package:task_flow/ui/home/widgets/add_task_button.dart';
import 'package:task_flow/ui/home/widgets/home_screen.dart';
import 'package:task_flow/ui/home/widgets/status_filter_tile.dart';
import 'package:task_flow/ui/home/widgets/task_tile.dart';
import 'package:task_flow/ui/login/widgets/login_form_panel.dart';
import 'package:task_flow/ui/login/widgets/sign_up_prompt_panel.dart';
import 'package:task_flow/ui/sign_up/widgets/sign_up_form_panel.dart';
import 'package:task_flow/ui/task_form/widgets/new_task_dialog.dart';
import 'package:task_flow/ui/task_form/widgets/new_task_header_panel.dart';

void main() {
  testWidgets('login screen shows validation errors on empty submit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: FakeTaskRepository(),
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

    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();

    expect(find.text('Team is coming soon'), findsOneWidget);
  });

  testWidgets('the + button creates a task through the new task sheet', (
    WidgetTester tester,
  ) async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    await tester.pumpWidget(
      TaskFlowApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        taskRepository: tasks,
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

    await tester.tap(find.byKey(NewTaskHeaderPanel.saveButtonKey));
    await tester.pump();
    expect(find.text('Enter a title'), findsOneWidget);

    await tester.enterText(
      find.byKey(NewTaskDialog.titleFieldKey),
      'Prepare demo',
    );
    await tester.tap(find.byKey(NewTaskHeaderPanel.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('New task'), findsNothing);
    expect(find.text('Created "Prepare demo"'), findsOneWidget);
    expect(find.byType(TaskTile), findsOneWidget);

    await tester.tap(find.byType(TaskTile));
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
    await tester.enterText(find.byKey(AddStatusDialog.nameFieldKey), 'Review');
    await tester.pump();
    await tester.tap(find.byKey(AddStatusDialog.addButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Added "Review"'), findsOneWidget);
    expect(find.widgetWithText(StatusFilterTile, 'Review'), findsOneWidget);
  });
}
