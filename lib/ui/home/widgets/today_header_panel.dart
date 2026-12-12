import 'package:material_ui/material_ui.dart';

import '../../core/widgets/user_avatar_icon.dart';
import '../view_model/home_view_model.dart';
import 'search_button.dart';

/// Header of the today tab: the selected date and title on the left, search
/// and the user's avatar on the right.
class TodayHeaderPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                viewModel.dateLabel,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(viewModel.title, style: theme.textTheme.headlineLarge),
            ],
          ),
        ),
        const SearchButton(),
        const SizedBox(width: 12),
        UserAvatarIcon(name: viewModel.user.name),
      ],
    );
  }
}
