import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../core/widgets/user_avatar_icon.dart';
import 'show_profile_dialog.dart';

/// The signed-in user's avatar, which opens their profile.
class ProfileButton extends StatelessWidget {
  const new({super.key, required this.user, this.radius = 22});

  static const Key buttonKey = Key('profileButton');

  final User user;

  /// Half the avatar's width.
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Profile',
      child: InkWell(
        key: buttonKey,
        customBorder: const CircleBorder(),
        onTap: () => showProfileDialog(context, user: user),
        child: UserAvatarIcon(name: user.name, radius: radius),
      ),
    );
  }
}
