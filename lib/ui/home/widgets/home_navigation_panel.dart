import 'package:material_ui/material_ui.dart';

import '../view_model/home_tab.dart';

/// Bottom navigation bar with one destination per [HomeTab].
class HomeNavigationPanel extends StatelessWidget {
  const new({
    super.key,
    required this.selectedTab,
    required this.onTabSelected,
  });

  final HomeTab selectedTab;
  final ValueChanged<HomeTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedTab.index,
      onDestinationSelected: (int index) {
        onTabSelected(HomeTab.values[index]);
      },
      destinations: <Widget>[
        for (final HomeTab tab in HomeTab.values)
          NavigationDestination(icon: Icon(_iconOf(tab)), label: tab.label),
      ],
    );
  }
}

/// Returns the navigation icon of [tab].
IconData _iconOf(HomeTab tab) {
  switch (tab) {
    case HomeTab.today:
      return Icons.view_week_outlined;
    case HomeTab.calendar:
      return Icons.calendar_month_outlined;
    case HomeTab.backlog:
      return Icons.checklist_rounded;
    case HomeTab.team:
      return Icons.people_outline_rounded;
  }
}
