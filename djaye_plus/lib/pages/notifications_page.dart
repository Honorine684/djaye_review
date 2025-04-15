import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  // Données fictives pour les notifications
  final List<Map<String, dynamic>> _notifications = [
    {
      'id': 1,
      'title': 'Nouvelle commande reçue',
      'message': 'Vous avez reçu une nouvelle commande #12345 de Kokou Sabi.',
      'date': DateTime.now().subtract(const Duration(minutes: 30)),
      'read': false,
      'type': 'commande',
    },
    {
      'id': 2,
      'title': 'Avis 5 étoiles',
      'message': 'Afiavi Tognon vous a donné une note de 5 étoiles !',
      'date': DateTime.now().subtract(const Duration(hours: 2)),
      'read': true,
      'type': 'avis',
    },
    {
      'id': 3,
      'title': 'Promotion terminée',
      'message': 'Votre promotion "Spécial Week-end" est terminée. 45 clients en ont profité !',
      'date': DateTime.now().subtract(const Duration(days: 1)),
      'read': false,
      'type': 'promo',
    },
    {
      'id': 4,
      'title': 'Commande livrée',
      'message': 'La commande #12339 a été livrée avec succès à Mathias Gnonlonfin.',
      'date': DateTime.now().subtract(const Duration(days: 1, hours: 6)),
      'read': true,
      'type': 'commande',
    },
    {
      'id': 5,
      'title': 'Nouvel avis',
      'message': 'Ayélé Adjavon a laissé un nouvel avis pour votre établissement.',
      'date': DateTime.now().subtract(const Duration(days: 2)),
      'read': true,
      'type': 'avis',
    },
    {
      'id': 6,
      'title': 'Modification de commande',
      'message': 'Koffi Agossou a modifié sa commande #12348.',
      'date': DateTime.now().subtract(const Duration(days: 3)),
      'read': true,
      'type': 'commande',
    },
  ];

  @override
  Widget build(BuildContext context) {
    int nonLues = _notifications.where((n) => !n['read']).length;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (nonLues > 0)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  for (var notification in _notifications) {
                    notification['read'] = true;
                  }
                });
              },
              icon: const Icon(Icons.done_all, color: Colors.white),
              label: const Text('tout marquer comme lu', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: _notifications.isEmpty
          ? const Center(child: Text('Aucune notification'))
          : ListView.builder(
              itemCount: _notifications.length,
              itemBuilder: (context, index) {
                final notification = _notifications[index];
                final bool isRead = notification['read'];
                
                // Déterminer l'icône en fonction du type
                IconData typeIcon;
                Color typeColor;
                
                switch (notification['type']) {
                  case 'commande':
                    typeIcon = Icons.shopping_bag;
                    typeColor = Colors.blue;
                    break;
                  case 'avis':
                    typeIcon = Icons.star;
                    typeColor = Colors.amber;
                    break;
                  case 'promo':
                    typeIcon = Icons.discount;
                    typeColor = Colors.purple;
                    break;
                  default:
                    typeIcon = Icons.notifications;
                    typeColor = Colors.grey;
                }
                
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  color: isRead ? null : Colors.blue.shade50,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: typeColor.withOpacity(0.2),
                      child: Icon(typeIcon, color: typeColor),
                    ),
                    title: Text(
                      notification['title'],
                      style: TextStyle(
                        fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(notification['message']),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('dd/MM/yyyy HH:mm').format(notification['date']),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    trailing: !isRead
                        ? Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        notification['read'] = true;
                      });
                      // Ici, vous pourriez ajouter une navigation vers les détails
                    },
                  ),
                );
              },
            ),
    );
  }
}