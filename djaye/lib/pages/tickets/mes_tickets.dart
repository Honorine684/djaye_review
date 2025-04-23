import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/pages/tickets/ticket_detail.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MesTicketsScreen extends StatelessWidget {
  const MesTicketsScreen({Key? key}) : super(key: key);

// Récupérer les tickets d'un utilisateur
  Stream<List<Map<String, dynamic>>> getUserTickets(String userId) {
    return FirebaseFirestore.instance
        .collection('reservations')
        .where('userId', isEqualTo: userId)
        .orderBy('dateReservation', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return {
                'id': doc.id,
                ...data,
              };
            }).toList());
  }

// Envoyer le ticket par email
/*Future<void> envoyerTicketParEmail(String reservationId) async {
  // 1. Générer le PDF du ticket
  final pdfFile = await genererTicketPDF(reservationId);
  
  // 2. Récupérer les détails de la réservation
  final reservationDoc = await FirebaseFirestore.instance
      .collection('reservations')
      .doc(reservationId)
      .get();
      
  if (!reservationDoc.exists) {
    throw Exception('Réservation non trouvée');
  }
  
  final reservationData = reservationDoc.data()!;
  final email = reservationData['personneInfo']['email'];
  
  // 3. Récupérer les détails de l'événement
  final eventDoc = await FirebaseFirestore.instance
      .collection('evenements')
      .doc(reservationData['eventId'])
      .get();
      
  final eventData = eventDoc.data()!;
  
  // 4. Envoyer l'email avec le PDF en pièce jointe
  // Utiliser Firebase Cloud Functions ou un service d'emails comme SendGrid
  
  // Exemple avec Cloud Functions (il faudra implémenter cette fonction côté serveur)
  await FirebaseFunctions.instance.httpsCallable('sendTicketEmail').call({
    'email': email,
    'eventName': eventData['nom'],
    'ticketType': reservationData['ticketData']['nom'],
    'reservationId': reservationId,
    'pdfBase64': base64Encode(await pdfFile.readAsBytes()),
  });
}*/
  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Mes Tickets')),
        body: Center(
          child: Text('Vous devez être connecté pour voir vos tickets'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Mes Tickets')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: getUserTickets(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur: ${snapshot.error}'),
            );
          }

          final tickets = snapshot.data ?? [];

          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Vous n\'avez pas encore de tickets',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Vos tickets s\'afficheront ici après réservation',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              final isUsed = ticket['status'] == 'used';
              final eventId = ticket['eventId'];

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('evenements')
                    .doc(eventId)
                    .get(),
                builder: (context, eventSnapshot) {
                  if (!eventSnapshot.hasData) {
                    return Card(
                      margin: EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    );
                  }

                  final eventData =
                      eventSnapshot.data!.data() as Map<String, dynamic>?;
                  if (eventData == null) return SizedBox();

                  final dateEvent =
                      (eventData['dateDebut'] as Timestamp).toDate();
                  final bool isExpired = dateEvent
                      .isBefore(DateTime.now().subtract(Duration(hours: 6)));

                  return Card(
                    margin: EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isUsed
                            ? Colors.grey
                            : isExpired
                                ? Colors.red.withOpacity(0.5)
                                : Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.5),
                        width: 2,
                      ),
                    ),
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TicketDetailScreen(
                              reservationId: ticket['id'],
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        children: [
                          // Section image et statut
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                child: Image.network(
                                  eventData['photoCouverture'] ?? '',
                                  height: 120,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                    height: 120,
                                    color: Colors.grey[200],
                                    child: Center(
                                      child: Icon(Icons.image_not_supported,
                                          color: Colors.grey[400]),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isUsed
                                        ? Colors.grey
                                        : isExpired
                                            ? Colors.red
                                            : Colors.green,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isUsed
                                        ? 'Utilisé'
                                        : isExpired
                                            ? 'Expiré'
                                            : ticket['status'] == 'paid'
                                                ? 'Valide'
                                                : 'En attente',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Informations du ticket
                          Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  eventData['nom'] ?? 'Événement',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isUsed || isExpired
                                        ? Colors.grey
                                        : null,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 8),

                                // Date et lieu
                                Row(
                                  children: [
                                    Icon(Icons.event,
                                        size: 16,
                                        color: isUsed || isExpired
                                            ? Colors.grey
                                            : Colors.blue),
                                    SizedBox(width: 6),
                                    Text(
                                      DateFormat('dd MMM yyyy - HH:mm')
                                          .format(dateEvent),
                                      style: TextStyle(
                                        color: isUsed || isExpired
                                            ? Colors.grey
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 4),

                                Row(
                                  children: [
                                    Icon(Icons.location_on,
                                        size: 16,
                                        color: isUsed || isExpired
                                            ? Colors.grey
                                            : Colors.red),
                                    SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        eventData['lieuNom'] ?? 'Lieu',
                                        style: TextStyle(
                                          color: isUsed || isExpired
                                              ? Colors.grey
                                              : null,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),

                                // Type de ticket et prix
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      ticket['ticketData']['nom'] ?? 'Standard',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isUsed || isExpired
                                            ? Colors.grey
                                            : Theme.of(context).primaryColor,
                                      ),
                                    ),
                                    Text(
                                      (ticket['ticketData']['prix'] > 0)
                                          ? '${ticket['ticketData']['prix']} FCFA'
                                          : 'Gratuit',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isUsed || isExpired
                                            ? Colors.grey
                                            : ticket['ticketData']['prix'] > 0
                                                ? Colors.green
                                                : Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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
