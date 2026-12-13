import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../core/widgets/repository_scope.dart';
import 'profile_dialog.dart';

/// Opens the profile of [user] over the whole screen.
Future<void> showProfileDialog(BuildContext context, {required User user}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (BuildContext dialogContext) {
        return ProfileDialog(
          authRepository: RepositoryScope.authOf(context),
          memberRepository: RepositoryScope.membersOf(context),
          taskRepository: RepositoryScope.tasksOf(context),
          user: user,
        );
      },
    ),
  );
}
