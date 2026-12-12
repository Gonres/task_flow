/// Parts of the team tab, matching the mockup's Members, Projects and
/// Statuses tabs (M-06).
enum TeamSection {
  members('Members'),
  projects('Projects'),
  statuses('Statuses');

  const TeamSection(this.label);

  /// Name of the section as shown on the section switch.
  final String label;
}
