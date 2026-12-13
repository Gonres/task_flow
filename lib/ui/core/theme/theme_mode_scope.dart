import 'package:material_ui/material_ui.dart';

import 'theme_mode_view_model.dart';

/// Makes the app's light or dark choice available to every screen, so that
/// the profile can change it without passing it through each route, and
/// rebuilds the screens that read it when it changes.
class ThemeModeScope extends InheritedNotifier<ThemeModeViewModel> {
  const new({
    super.key,
    required ThemeModeViewModel super.notifier,
    required super.child,
  });

  /// Returns the choice of the nearest scope above [context] and rebuilds
  /// [context] when it changes. Fails when there is none, because the app
  /// always provides one.
  static ThemeModeViewModel of(BuildContext context) {
    final ThemeModeScope? scope = context
        .dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'No ThemeModeScope above this widget.');
    return scope!.notifier!;
  }
}
