import 'package:material_ui/material_ui.dart';

/// Floating "+" button that opens the new task form through [onPressed].
class AddTaskButton extends StatelessWidget {
  const new({super.key, required this.onPressed});

  static const Key buttonKey = Key('addTaskButton');

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      key: buttonKey,
      onPressed: onPressed,
      tooltip: 'Add task',
      child: const Icon(Icons.add_rounded),
    );
  }
}
