import 'package:material_ui/material_ui.dart';

import '../../core/format/weekday_names.dart';

/// Short weekday name above the day of the month. The selected day is
/// highlighted with the primary color, and today's number uses it when
/// another day is selected.
class DayTile extends StatelessWidget {
  const new({
    super.key,
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  static const BorderRadius _radius = BorderRadius.all(Radius.circular(16));

  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color numberColor = isSelected
        ? theme.colorScheme.onPrimary
        : (isToday ? theme.colorScheme.primary : theme.colorScheme.onSurface);

    return Material(
      color: isSelected ? theme.colorScheme.primary : Colors.transparent,
      borderRadius: _radius,
      child: InkWell(
        borderRadius: _radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: <Widget>[
              Text(
                weekdayNames[date.weekday - 1].substring(0, 3),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isSelected
                      ? theme.colorScheme.onPrimary.withValues(alpha: 0.85)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: numberColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
