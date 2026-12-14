import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import 'home_screen.dart';

/// Replaces all open screens with the home screen of [user], so that going
/// back doesn't return to login or sign-up.
void openHomeScreen(BuildContext context, User user) {
  Navigator.of(context).pushAndRemoveUntil<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => HomeScreen(user: user),
    ),
    (Route<dynamic> route) => false,
  );
}
