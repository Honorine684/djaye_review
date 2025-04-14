import 'package:flutter/material.dart';

class FunctionCard extends StatelessWidget {
  final Color color;
  final String title;
  final String description;
  final String count;
  final VoidCallback onTap;
  
  const FunctionCard({super.key, 
    required this.color,
    required this.title,
    required this.description,
    required this.count,
    required this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: onTap,
      child: Container(
        width: MediaQuery.of(context).size.width*0.3,
        height: 120, // Ajout d'une hauteur fixe
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              spreadRadius: 1,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: theme.textTheme.titleLarge?.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.2
                  ),
                ),
                Icon(Icons.arrow_forward, color: color),
              ],
            ),
            SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), 
                fontSize: 10
              ),
              maxLines: 2, // Limiter le nombre de lignes
              overflow: TextOverflow.ellipsis, // Ajouter des points de suspension si trop long
            ),
            SizedBox(height: 10), // Remplacer Spacer() par une hauteur fixe
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count,
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}