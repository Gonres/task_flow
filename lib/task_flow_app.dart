import 'package:material_ui/material_ui.dart';

import 'data/repositories/auth/auth_repository.dart';
import 'data/repositories/member/member_repository.dart';
import 'data/repositories/project/project_repository.dart';
import 'data/repositories/task/task_repository.dart';
import 'data/repositories/theme_mode/fake_theme_mode_repository.dart';
import 'data/repositories/theme_mode/theme_mode_repository.dart';
import 'domain/models/user.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/theme/theme_mode_scope.dart';
import 'ui/core/theme/theme_mode_view_model.dart';
import 'ui/core/widgets/repository_scope.dart';
import 'ui/home/home_screen/home_screen.dart';
import 'ui/login/login_screen/login_screen.dart';
import 'ui/login/view_model/login_view_model.dart';
import 'ui/sign_up/widgets/sign_up_screen.dart';

/// Root of the app. Applies the light and dark theme and opens the home
/// screen of [initialUser], or the login screen when nobody is signed in.
/// Login and sign-up both go through [authRepository]; every screen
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
    this.initialUser,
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

  /// The user still signed in from an earlier start, loaded before the first
  /// frame. The app opens on their home screen instead of the login screen.
  final User? initialUser;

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

  /// Returns the app in the chosen light or dark mode, starting on the home
  /// screen of a user still signed in, otherwise on the login screen, which
  /// signing out returns to.
  Widget _buildApp(BuildContext context, Widget? child) {
    final User? user = widget.initialUser;
    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.instance.light,
      darkTheme: AppTheme.instance.dark,
      themeMode: _themeModeViewModel.themeMode,
      home: user == null
          ? LoginScreen(viewModel: _loginViewModel)
          : HomeScreen(user: user),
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
