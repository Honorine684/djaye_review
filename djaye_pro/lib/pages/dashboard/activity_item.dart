import 'package:flutter/material.dart';

class ActivityItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String name;
  final String date;
  final String action;

  const ActivityItem({
    required this.icon,
    required this.color,
    required this.name,
    required this.date,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    // Get the current theme and its colors
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color ?? theme.colorScheme.onSurface;
    final secondaryTextColor = theme.textTheme.bodyMedium?.color?.withOpacity(0.7) ?? theme.colorScheme.onSurface.withOpacity(0.7);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color),
          ),
          SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              name,
              style: TextStyle(color: textColor),
            ),
          ),
          Expanded(
            child: Text(
              date,
              style: TextStyle(color: secondaryTextColor),
            ),
          ),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                action,
                textAlign: TextAlign.center,
                style: TextStyle(color: color, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}