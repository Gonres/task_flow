import 'package:material_ui/material_ui.dart';

/// Floating "+" button that will open the new task form.
class AddTaskButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      // TODO: open the new task form.
      onPressed: () {},
      tooltip: 'Add task',
      child: const Icon(Icons.add_rounded),
    );
  }
}
