import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../core/theme/priority_color.dart';

/// One day in the month grid: its number and up to three dots in the
/// priority colors of its tasks, so that busy and urgent days stand out.
/// Days of neighbouring months are dimmed.
class MonthDayTile extends StatelessWidget {
  const new({
    super.key,
    required this.date,
    required this.priorities,
    required this.isSelected,
    required this.isToday,
    required this.isInMonth,
    required this.onTap,
  });

  static const int _maxDots = 3;

  final DateTime date;

  /// Priorities of the day's tasks, highest first.
  final List<Priority> priorities;
  final bool isSelected;
  final bool isToday;
  final bool isInMonth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color numberColor = isSelected
        ? scheme.onPrimary
        : isToday
        ? scheme.primary
        : isInMonth
        ? scheme.onSurface
        : scheme.outline;

    return Semantics(
      label: '${date.day}, ${priorities.length} tasks',
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircleAvatar(
                radius: 16,
                backgroundColor: isSelected
                    ? scheme.primary
                    : Colors.transparent,
                child: Text(
                  '${date.day}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: numberColor,
                    fontWeight: isToday || isSelected
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (final Priority priority in priorities.take(_maxDots))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: CircleAvatar(
                          radius: 3,
                          backgroundColor: priorityColor(
                            priority,
                            theme.brightness,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
