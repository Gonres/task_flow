/// Sections reachable from the home screen's bottom navigation.
enum HomeTab {
  today('Today'),
  calendar('Calendar'),
  backlog('Backlog'),
  team('Team');

  const HomeTab(this.label);

  /// Name of the section as shown in the navigation bar.
  final String label;
}
