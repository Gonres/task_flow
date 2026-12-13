import 'package:material_ui/material_ui.dart';

import 'data/repositories/auth_repository.dart';
import 'data/repositories/fake_theme_mode_repository.dart';
import 'data/repositories/member_repository.dart';
import 'data/repositories/project_repository.dart';
import 'data/repositories/task_repository.dart';
import 'data/repositories/theme_mode_repository.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/theme/theme_mode_scope.dart';
import 'ui/core/theme/theme_mode_view_model.dart';
import 'ui/core/widgets/repository_scope.dart';
import 'ui/login/view_model/login_view_model.dart';
import 'ui/login/widgets/login_screen.dart';
import 'ui/sign_up/widgets/sign_up_screen.dart';

/// Root of the app. Applies the light and dark theme and opens the login
/// screen. Login and sign-up both go through [authRepository]; every screen
/// below reaches the task, member and project repositories through
/// `RepositoryScope`.
class TaskFlowApp extends StatefulWidget {
  new({
    super.key,
    required this.authRepository,
    required this.taskRepository,
    required this.memberRepository,
    required this.projectRepository,
    ThemeModeRepository? themeModeRepository,
    this.initialThemeMode = ThemeMode.system,
  }) : themeModeRepository = themeModeRepository ?? FakeThemeModeRepository();

  final AuthRepository authRepository;
  final TaskRepository taskRepository;
  final MemberRepository memberRepository;
  final ProjectRepository projectRepository;

  /// Remembers the light or dark choice. Defaults to one that forgets it,
  /// for tests.
  final ThemeModeRepository themeModeRepository;

  /// The remembered light or dark choice, loaded before the first frame.
  final ThemeMode initialThemeMode;

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

/// Owns the login view model and the light or dark choice, so that they
/// live as long as the app and are disposed with it.
class _TaskFlowAppState extends State<TaskFlowApp> {
  late final LoginViewModel _loginViewModel = LoginViewModel(
    authRepository: widget.authRepository,
  );
  late final ThemeModeViewModel _themeModeViewModel = ThemeModeViewModel(
    repository: widget.themeModeRepository,
    initialThemeMode: widget.initialThemeMode,
  );

  @override
  void dispose() {
    _loginViewModel.dispose();
    _themeModeViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryScope(
      authRepository: widget.authRepository,
      taskRepository: widget.taskRepository,
      memberRepository: widget.memberRepository,
      projectRepository: widget.projectRepository,
      child: ThemeModeScope(
        notifier: _themeModeViewModel,
        child: ListenableBuilder(
          listenable: _themeModeViewModel,
          builder: _buildApp,
        ),
      ),
    );
  }

  /// Returns the app in the chosen light or dark mode, starting on the
  /// login screen, which signing out returns to.
  Widget _buildApp(BuildContext context, Widget? child) {
    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeModeViewModel.themeMode,
      home: LoginScreen(viewModel: _loginViewModel),
      routes: <String, WidgetBuilder>{
        LoginScreen.routeName: (BuildContext context) {
          return LoginScreen(viewModel: _loginViewModel);
        },
        SignUpScreen.routeName: (BuildContext context) {
          return SignUpScreen(authRepository: widget.authRepository);
        },
      },
    );
  }
}
