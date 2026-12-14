import 'package:material_ui/material_ui.dart';

import '../login_form/login_form_panel.dart';
import '../view_model/login_view_model.dart';
import 'logo_panel.dart';
import 'sign_up_prompt_panel.dart';

/// Login body for phones: logo, greeting, the email form and a link to
/// create an account at the bottom. Must be placed in a parent with
/// bounded height, because it uses a `Spacer` to push the footer down.
class LoginSmallPane extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final LoginViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 48),
          const LogoPanel(),
          const SizedBox(height: 40),
          Text('Welcome back', style: theme.textTheme.headlineLarge),
          const SizedBox(height: 8),
          Text(
            "Sign in to see your team's tasks for today.",
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          LoginFormPanel(viewModel: viewModel),
          const Spacer(),
          const SizedBox(height: 24),
          const SignUpPromptPanel(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
