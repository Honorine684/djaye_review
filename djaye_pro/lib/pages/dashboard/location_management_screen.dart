import 'package:flutter/material.dart';

class LocationManagementScreen extends StatefulWidget {
  @override
  _LocationManagementScreenState createState() => _LocationManagementScreenState();
}

class _LocationManagementScreenState extends State<LocationManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📍 Gestion des Lieux', style: TextStyle(color: theme.appBarTheme.foregroundColor)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: theme.appBarTheme.foregroundColor),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
            onPressed: () => _showAddLocationDialog(),
          ),
        ],
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: 10, // Sample count
        itemBuilder: (context, index) {
          return _buildLocationCard(
            name: "Lieu #${index + 1}",
            type: index % 3 == 0 ? "Restaurant" : (index % 3 == 1 ? "Bar" : "Café"),
            address: "123 Rue Example, Ville",
            isPartner: index % 4 == 0,
          );
        },
      ),
    );
  }

  Widget _buildLocationCard({
    required String name,
    required String type,
    required String address,
    required bool isPartner,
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      color: theme.textTheme.titleLarge?.color,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                if (isPartner)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 16),
                        SizedBox(width: 4),
                        Text(
                          'Partenaire',
                          style: TextStyle(color: Colors.amber, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              type,
              style: TextStyle(color: theme.colorScheme.primary),
            ),
            SizedBox(height: 4),
            Text(
              address,
              style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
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

  void _showAddLocationDialog() {
    final theme = Theme.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text('Ajouter un lieu', style: TextStyle(color: theme.textTheme.titleLarge?.color)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: 'Nom du lieu',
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
                  labelText: 'Adresse',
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