import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../domain/models/user.dart';
import '../../core/theme/theme_mode_scope.dart';
import '../../core/theme/theme_mode_view_model.dart';
import '../../core/widgets/user_avatar_icon.dart';
import '../../login/widgets/login_screen.dart';
import '../view_model/profile_view_model.dart';
import 'theme_mode_switch.dart';

/// Full-screen dialog with the signed-in user's details and open work, the
/// light or dark choice, and signing out. Owns its view model, so that it
/// stops listening when the dialog closes.
class ProfileDialog extends StatefulWidget {
  const new({
    super.key,
    required this.authRepository,
    required this.memberRepository,
    required this.taskRepository,
    required this.user,
  });

  static const Key signOutButtonKey = Key('profileSignOutButton');

  final AuthRepository authRepository;
  final MemberRepository memberRepository;
  final TaskRepository taskRepository;
  final User user;

  @override
  State<ProfileDialog> createState() => _ProfileDialogState();
}

/// Creates the view model when the dialog opens and disposes it on close.
class _ProfileDialogState extends State<ProfileDialog> {
  late final ProfileViewModel _viewModel = ProfileViewModel(
    authRepository: widget.authRepository,
    memberRepository: widget.memberRepository,
    taskRepository: widget.taskRepository,
    user: widget.user,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListenableBuilder(listenable: _viewModel, builder: _buildContent),
    );
  }

  /// Returns who is signed in, their week, the appearance and sign-out.
  Widget _buildContent(BuildContext context, Widget? child) {
    final ThemeData theme = Theme.of(context);
    final ThemeModeViewModel themeMode = ThemeModeScope.of(context);
    final String role = _viewModel.roleLabel;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: <Widget>[
        Center(child: UserAvatarIcon(name: _viewModel.name, radius: 40)),
        const SizedBox(height: 16),
        Text(
          _viewModel.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          role.isEmpty ? _viewModel.email : '${_viewModel.email} · $role',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 32),
        Text('Your week', style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.task_alt_rounded),
          title: Text(_viewModel.workloadLabel),
        ),
        const SizedBox(height: 16),
        Text('Appearance', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        ThemeModeSwitch(
          themeMode: themeMode.themeMode,
          onChanged: themeMode.selectThemeMode,
        ),
        const SizedBox(height: 40),
        OutlinedButton.icon(
          key: ProfileDialog.signOutButtonKey,
          onPressed: _viewModel.isSigningOut ? null : () => _signOut(context),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign out'),
        ),
      ],
    );
  }

  /// Signs out and returns to the login screen, closing everything else so
  /// that going back can't reopen the team's data. Shows the error instead
  /// when signing out failed.
  Future<void> _signOut(BuildContext context) async {
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await _viewModel.signOut();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    navigator.pushNamedAndRemoveUntil(
      LoginScreen.routeName,
      (Route<dynamic> route) => false,
    );
  }
}
