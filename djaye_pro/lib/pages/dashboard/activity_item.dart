import 'package:flutter/material.dart';

class ActivityItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String name;
  final String date;
  final String action;

  const ActivityItem({
    super.key, 
    required this.icon,
    required this.color,
    required this.name,
    required this.date,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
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
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            ),
          ),
          Expanded(
            child: Text(
              date,
              style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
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