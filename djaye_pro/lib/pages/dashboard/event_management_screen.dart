import 'package:flutter/material.dart';

class EventManagementScreen extends StatefulWidget {
  const EventManagementScreen({super.key});

  @override
  _EventManagementScreenState createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📅 Gestion des Événements', style: TextStyle(color: theme.appBarTheme.foregroundColor)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: theme.appBarTheme.foregroundColor),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
            onPressed: () => _showAddEventDialog(),
          ),
        ],
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: 10, // Sample count
        itemBuilder: (context, index) {
          return _buildEventCard(
            title: "Événement #${index + 1}",
            type: index % 3 == 0 ? "Concert" : (index % 3 == 1 ? "Exposition" : "Spectacle"),
            date: "28-03-2025",
            location: "Lieu Example",
          );
        },
      ),
    );
  }

  Widget _buildEventCard({
    required String title,
    required String type,
    required String date,
    required String location,
  }) {
    final theme = Theme.of(context);
    
    return Card(
      color: theme.cardColor,
      margin: EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: theme.textTheme.titleLarge?.color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    type,
                    style: TextStyle(color: theme.colorScheme.primary, fontSize: 12),
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.calendar_today, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), size: 16),
                SizedBox(width: 4),
                Text(
                  date,
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                ),
                SizedBox(width: 8),
                Icon(Icons.location_on, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), size: 16),
                SizedBox(width: 4),
                Text(
                  location,
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.edit, color: theme.textTheme.bodyLarge?.color),
                  onPressed: () {},
                ),
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: () {},
                ),
                IconButton(
                  icon: Icon(Icons.visibility, color: theme.colorScheme.primary),
                  onPressed: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddEventDialog() {
    final theme = Theme.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text('Ajouter un événement', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: 'Titre',
                  labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: theme.colorScheme.secondary),
                  ),
                ),
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
              SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Type',
                  labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: theme.colorScheme.secondary),
                  ),
                ),
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
              SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Date',
                  labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: theme.colorScheme.secondary),
                  ),
                  suffixIcon: Icon(Icons.calendar_today, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                ),
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
              SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Lieu',
                  labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: theme.colorScheme.secondary),
                  ),
                ),
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: Text('Annuler', style: TextStyle(color: theme.colorScheme.secondary)),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
            ),
            child: Text('Ajouter', style: TextStyle(color: Colors.white)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}