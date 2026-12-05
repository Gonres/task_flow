import 'package:material_ui/material_ui.dart';

import '../../sign_up/widgets/sign_up_screen.dart';

/// "New to TaskFlow?" prompt with a button that leads to account creation.
class SignUpPromptPanel extends StatelessWidget {
  const new({super.key});

  static const Key createAccountButtonKey = Key('loginCreateAccountButton');

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          'New to TaskFlow?',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton(
          key: createAccountButtonKey,
          onPressed: () {
            Navigator.of(context).pushNamed(SignUpScreen.routeName);
          },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: const Text('Create account'),
        ),
      ],
    );
  }
}
