import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/pages/historique_vente.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class PartnerWalletPage extends StatefulWidget {
  const PartnerWalletPage({super.key});

  @override
  State<PartnerWalletPage> createState() {
   return PartnerWalletPageState();
  }
}

class PartnerWalletPageState extends State<PartnerWalletPage> {
   String nom = '';
  String prenom = '';
  String email = '';
  String photoUrl = '';
  String phone = ''; 
  String website = ''; 
  String location = '';
  double solde = 0.0;
  
  Future<void> _loadUserData() async {
    await getUserData();
    if (mounted) setState(() {});
  }

Future<void> getUserData() async {
    try {
      final User? currentUser = Auth().currentUser;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .get();

      if (userDoc.exists) {
        setState(() {
          nom = userDoc.get('nom') ?? '';
          prenom = userDoc.get('prenom') ?? '';
          email = currentUser.email ?? '';
          photoUrl = userDoc.get('photo') ?? '';
          phone = userDoc.get('phone') ?? 'Non renseigné';
          website = userDoc.get('website') ?? 'Non renseigné';
          location = userDoc.get('location') ?? 'Non renseigné';
          
          dynamic soldeData = userDoc.get('solde');
          solde = (soldeData as num?)?.toDouble() ?? 0.0;
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération de l'user: $e");
    }
  }
 @override
  void initState() {
    _loadUserData();
    super.initState();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        
      ),
      body: Column(
        children: [
          _buildBalanceSection(),
          Expanded(
            child: _buildTicketHistory(),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD81B60), Color(0xFFEC407A)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Solde disponible',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              Icon(Icons.credit_card, color: Colors.white, size: 24),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            '${solde.toStringAsFixed(2)} FCFA', 
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildActionButton(
                icon: Icons.add,
                label: 'Recharger',
                onPressed: () {},
              ),
              _buildActionButton(
                icon: Icons.arrow_upward,
                label: 'Retirer',
                onPressed: () {},
              ),
              _buildActionButton(
                icon: Icons.swap_horiz,
                label: 'Transférer',
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(12),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }



int _parseAmount(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

Widget _buildTicketHistory() {
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tickets vendus',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context)=> const HistoriqueVentesPage()));
                },
                child: const Text(
                  'Voir tout',
                  style: TextStyle(
                    color: Color(0xFFD81B60),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection('evenements')
                .where('partenaireId', isEqualTo: currentUserId)
                .orderBy('createdAt', descending: true)
                .get(),
            builder: (context, eventsSnapshot) {
              if (eventsSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (eventsSnapshot.hasError) {
                return Center(child: Text('Erreur : ${eventsSnapshot.error}'));
              }

              final events = eventsSnapshot.data?.docs ?? [];

              return FutureBuilder<List<Map<String, dynamic>>>(
                future: _filterEventsWithTickets(events),
                builder: (context, filteredSnapshot) {
                  if (filteredSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final filteredEvents = filteredSnapshot.data ?? [];

                  if (filteredEvents.isEmpty) {
                    return const Center(child: Text('Aucun ticket vendu'));
                  }

                  return ListView.separated(
                    itemCount: filteredEvents.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final event = filteredEvents[index];
                      final eventData = event['eventData'];
                      final tickets = event['tickets'] as List<QueryDocumentSnapshot>;

                      return Column(
                        children: [
                          ListTile(
                            title: Text(
                              eventData['nom'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Text(
                              '${tickets.length} ticket(s) vendu(s)',
                              style: TextStyle(color: Colors.grey[600]),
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
                                : null,
                          ),
                          ...tickets.map((ticketDoc) {
                            final ticketData = ticketDoc.data() as Map<String, dynamic>;
                            return _buildTicketItem(
                              reference: ticketData['reference'] ?? 'Pas de référence',
                              eventName: eventData['nom'],
                              ticketType: 'Entrée standard',
                              amount: _parseAmount(ticketData['amount']),
                              date: _parseDate(ticketData['timestamp'] ?? ticketData['date'] ?? ticketData['createdAt']),
                              status: _parseStatus(ticketData['status'] ?? ''),
                              eventImage: eventData['photoCouverture'],
                            );
                          }),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
Future<List<Map<String, dynamic>>> _filterEventsWithTickets(List<QueryDocumentSnapshot> events) async {
  List<Map<String, dynamic>> filtered = [];

  for (var eventDoc in events) {
    final transactionsSnapshot = await FirebaseFirestore.instance
        .collection('transactions')
        .where('eventId', isEqualTo: eventDoc.id)
        .where('type', isEqualTo: 'Achat ticket')
        .get();

    if (transactionsSnapshot.docs.isNotEmpty) {
      filtered.add({
        'eventData': eventDoc.data() as Map<String, dynamic>,
        'tickets': transactionsSnapshot.docs,
      });
    }
  }

  return filtered;
}


DateTime _parseDate(dynamic rawDate) {
  if (rawDate == null) {
    return DateTime.now();
  }
  
  if (rawDate is Timestamp) {
    return rawDate.toDate();
  } else if (rawDate is String) {
    try {
      return DateTime.parse(rawDate);
    } catch (_) {
      return DateTime.now();
    }
  } else if (rawDate is int) {
    return DateTime.fromMillisecondsSinceEpoch(rawDate);
  } else if (rawDate is Map) {
    try {
      if (rawDate['seconds'] != null) {
        int seconds = rawDate['seconds'];
        int nanoseconds = rawDate['nanoseconds'] ?? 0;
        return DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000 + (nanoseconds / 1000000).round()
        );
      }
    } catch (_) {}
  }
  
  return DateTime.now();
}

TicketStatus _parseStatus(String status) {
  switch (status.toLowerCase()) {
    case 'réussi':
    case 'reussi':
    case 'success':
    case 'succès':
      return TicketStatus.active;
    case 'annulé':
    case 'annule':
    case 'cancelled':
    case 'canceled':
      return TicketStatus.cancelled;
    case 'utilisé':
    case 'utilise':
    case 'used':
      return TicketStatus.used;
    default:
      return TicketStatus.active; 
  }
}

Widget _buildTicketItem({
  required String reference,
  required String eventName,
  required String ticketType,
  required int amount,
  required DateTime date,
  required TicketStatus status,
  String? eventImage,
}) {
  final statusColor = status == TicketStatus.active
      ? Colors.green
      : status == TicketStatus.used
          ? Colors.blue
          : Colors.red;

  final statusText = status == TicketStatus.active
      ? 'Actif'
      : status == TicketStatus.used
          ? 'Utilisé'
          : 'Annulé';

  return ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 8),
    leading: eventImage != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              eventImage,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          )
        : Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFD81B60).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.confirmation_number, color: Color(0xFFD81B60)),
          ),
    title: Text(
      eventName,
      style: const TextStyle(
        fontWeight: FontWeight.w500,
      ),
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          '$ticketType • 1x', 
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              DateFormat('dd/MM/yyyy').format(date),
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    ),
    trailing: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '+${amount.toString()} FCFA',
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          reference,
          style: TextStyle(
            color: Colors.grey[500],
            fontSize: 10,
          ),
        ),
      ],
    ),
    onTap: () {
      // Détails du ticket
    },
  );
}


}

class TicketPurchase {
  final String id;
  final String venueName;
  final String ticketType;
  final int quantity;
  final int totalAmount;
  final DateTime purchaseDate;
  final TicketStatus status;

  TicketPurchase({
    required this.id,
    required this.venueName,
    required this.ticketType,
    required this.quantity,
    required this.totalAmount,
    required this.purchaseDate,
    required this.status,
  });
}

enum TicketStatus {
  active,
  used,
  cancelled,
}