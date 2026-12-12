import 'package:material_ui/material_ui.dart';

/// Outlined pill at the end of the status row that starts adding a custom
/// status through [onPressed].
class AddStatusButton extends StatelessWidget {
  const new({super.key, required this.onPressed});

  static const Key buttonKey = Key('addStatusButton');

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: buttonKey,
      onPressed: onPressed,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Add status'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
      ),
    );
  }
}
