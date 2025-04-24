import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HistoriqueVentesPage extends StatelessWidget {
  const HistoriqueVentesPage({super.key});

  String _parseDate(dynamic timestamp) {
    if (timestamp == null) {
      return 'Date inconnue';
    }
    
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
    
    if (timestamp is String) {
      try {
        final date = DateTime.parse(timestamp);
        return '${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }
    
    if (timestamp is int) {
      final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
      return '${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }
    
    if (timestamp is Map) {
      try {
        if (timestamp['seconds'] != null) {
          int seconds = timestamp['seconds'];
          int nanoseconds = timestamp['nanoseconds'] ?? 0;
          final date = DateTime.fromMillisecondsSinceEpoch(
            seconds * 1000 + (nanoseconds / 1000000).round()
          );
          return '${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
        }
      } catch (_) {}
    }
    
    return 'Date inconnue';
  }

  String _parseStatus(dynamic status) {
    if (status == null) return 'Statut inconnu';
    String statusStr = status.toString().toLowerCase();
    
    if (statusStr == 'success' || statusStr == 'réussi' || statusStr == 'reussi' || statusStr == 'succès') {
      return 'Succès';
    } else if (statusStr == 'annulé' || statusStr == 'annule' || statusStr == 'cancelled' || statusStr == 'canceled') {
      return 'Annulé';
    } else if (statusStr == 'utilisé' || statusStr == 'utilise' || statusStr == 'used') {
      return 'Utilisé';
    }
    
    return 'Statut inconnu';
  }

  Color _getStatusColor(dynamic status) {
    if (status == null) return Colors.grey;
    String statusStr = status.toString().toLowerCase();
    
    if (statusStr == 'success' || statusStr == 'réussi' || statusStr == 'reussi' || statusStr == 'succès') {
      return Colors.green;
    } else if (statusStr == 'annulé' || statusStr == 'annule' || statusStr == 'cancelled' || statusStr == 'canceled') {
      return Colors.red;
    } else if (statusStr == 'utilisé' || statusStr == 'utilise' || statusStr == 'used') {
      return Colors.blue;
    }
    
    return Colors.grey;
  }

  String _parseAmount(dynamic amount) {
    if (amount is int || amount is double) {
      return '${amount.toString()} FCFA';
    }
    return 'Montant inconnu';
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Historique des ventes"),
        backgroundColor: Colors.pink[600],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('evenements')
            .where('partenaireId', isEqualTo: currentUserId)
            .snapshots(),
        builder: (context, eventsSnapshot) {
          if (eventsSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (eventsSnapshot.hasError || (eventsSnapshot.data?.docs.isEmpty ?? true)) {
            return const Center(child: Text('Aucun événement trouvé.'));
          }

          final events = eventsSnapshot.data!.docs;

          return ListView.builder(
            itemCount: events.length,
            itemBuilder: (context, index) {
              final eventDoc = events[index];
              final eventData = eventDoc.data() as Map<String, dynamic>;

              return FutureBuilder<QuerySnapshot>(
                future: FirebaseFirestore.instance
                    .collection('transactions')
                    .where('eventId', isEqualTo: eventDoc.id)
                    .where('type', isEqualTo: 'Achat ticket')
                    .get(),
                builder: (context, ticketsSnapshot) {
                  if (ticketsSnapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox();
                  }

                  if (ticketsSnapshot.data?.docs.isEmpty ?? true) {
                    return const SizedBox(); 
                  }

                  final tickets = ticketsSnapshot.data!.docs;

                  return ExpansionTile(
                    title: Text(
                      eventData['nom'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    leading: eventData['photoCouverture'] != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              eventData['photoCouverture'],
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(Icons.event),
                    subtitle: Text('${tickets.length} ticket(s) vendu(s)'),
                    children: tickets.map((ticketDoc) {
                      final ticketData = ticketDoc.data() as Map<String, dynamic>;

                      return ListTile(
                        title: Text(ticketData['reference'] ?? 'Réf inconnue'),
                        subtitle: Text(_parseDate(
                          ticketData['timestamp'] ?? ticketData['date'] ?? ticketData['createdAt']
                        )),
                        trailing: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _parseAmount(ticketData['amount']),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _parseStatus(ticketData['status']),
                              style: TextStyle(
                                color: _getStatusColor(ticketData['status']),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}