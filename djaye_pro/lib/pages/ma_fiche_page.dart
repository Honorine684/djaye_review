import 'package:djaye_pro/add_event/event_management_screen.dart';
import 'package:djaye_pro/add_lieu/location_management_screen.dart';
import 'package:flutter/material.dart';

class MaFichePage extends StatelessWidget {
  const MaFichePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Espace Pro'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bienvenue dans votre espace professionnel',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Gérez facilement vos lieux et événements. Modifiez les informations, ajoutez des photos ou supprimez des éléments directement depuis cette page.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    const Divider(),
                    Text(
                      '2 lieux actifs • 3 événements à venir',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Section d'accès rapide
            Text(
              'Accès rapide',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 15),
            
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              children: [
                _buildQuickAccessCard(
                  context,
                  icon: Icons.place,
                  title: 'Mes Lieux',
                  color: Colors.blue,
                  onTap: (){
                    Navigator.push(context, MaterialPageRoute(builder: (context)=> const LocationManagementScreen() ));
                  }
                ),
                _buildQuickAccessCard(
                  context,
                  icon: Icons.event,
                  title: 'Événements',
                  color: Colors.green,
                  onTap: (){
                    Navigator.push(context, MaterialPageRoute(builder: (context)=> const EventManagementScreen() ));
                  }
                ),
              ],
            ),
            
            const SizedBox(height: 30),
            
            Text(
              'Dernières modifications',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 15),
            
            Expanded(
              child: ListView(
                children: [
                  _buildModificationItem(
                    context,
                    title: 'Plage de Fidjrossè',
                    date: 'Aujourd\'hui, 10:45',
                    type: 'Lieu',
                    action: 'Mis à jour',
                  ),
                  _buildModificationItem(
                    context,
                    title: 'Festival Vodoun',
                    date: 'Hier, 16:30',
                    type: 'Événement',
                    action: 'Créé',
                  ),
                  _buildModificationItem(
                    context,
                    title: 'Jardin des Plantes',
                    date: '12/06/2023',
                    type: 'Lieu',
                    action: 'Photo ajoutée',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAccessCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 5),
              Text(
                'Gérer >',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: color,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModificationItem(
    BuildContext context, {
    required String title,
    required String date,
    required String type,
    required String action,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: type == 'Lieu' 
                ? Colors.blue.withOpacity(0.2) 
                : Colors.green.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            type == 'Lieu' ? Icons.place : Icons.event,
            color: type == 'Lieu' ? Colors.blue : Colors.green,
          ),
        ),
        title: Text(title),
        subtitle: Text(date),
        trailing: Chip(
          label: Text(action),
          backgroundColor: Colors.grey[200],
          labelStyle: const TextStyle(fontSize: 12),
        ),
        onTap: () {
          // Navigation vers le détail de l'élément
        },
      ),
    );
  }
}