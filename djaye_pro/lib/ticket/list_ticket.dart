import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/ticket/ticket_form.dart';
import 'package:flutter/material.dart';

class TicketsListScreen extends StatefulWidget {
  final String eventId;

  const TicketsListScreen({super.key,required this.eventId});
  @override
  State<TicketsListScreen> createState() {
    return TicketsListScreenState();
  }}

class TicketsListScreenState extends State<TicketsListScreen>{
 Future<void> _deleteTicket(String ticketId) async {
  try {
    await FirebaseFirestore.instance
        .collection('tickets')
        .doc(ticketId)
        .delete();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ticket supprimé avec succès'),
      backgroundColor: Colors.green,),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur lors de la suppression: $e')),
    );
  }
}

void _navigateToEditTicket(String ticketId, Map<String, dynamic> ticketData) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => CreateTicketScreen(
        eventId: widget.eventId,
        ticketId: ticketId,
        initialData: ticketData,
      ),
    ),
  );
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tickets de l\'événement'),
      ),
      body: StreamBuilder<QuerySnapshot>(
  stream: FirebaseFirestore.instance
      .collection('tickets')
      .where('eventId', isEqualTo: widget.eventId)
      .snapshots(),
  builder: (context, snapshot) {
    if (snapshot.hasError) {
      return Center(child: Text('Erreur: ${snapshot.error}'));
    }

    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }

    final tickets = snapshot.data!.docs;

    if (tickets.isEmpty) {
      return const Center(child: Text('Aucun ticket disponible'));
    }

    


          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index].data() as Map<String, dynamic>;
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket['nom'] ?? 'Sans nom',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${ticket['price']?.toStringAsFixed(2) ?? '0.00'} cfa',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(ticket['description'] ?? ''),
                      if (ticket['avantages'] != null && (ticket['avantages'] as List).isNotEmpty)
                        ...[
                          const SizedBox(height: 8),
                          Text(
                            'Avantages:',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Column(
                            children: (ticket['avantages'] as List)
                                .map<Widget>((avantage) => Text('• $avantage'))
                                .toList(),
                          ),
PopupMenuButton(
  itemBuilder: (context) => [
    const PopupMenuItem(
      value: 'edit',
      child: Text('Modifier'),
    ),
    const PopupMenuItem(
      value: 'delete',
      child: Text('Supprimer'),
    ),
  ],
  onSelected: (value) async {
    final ticketId = tickets[index].id;
    final ticketData = tickets[index].data() as Map<String, dynamic>;
    
    if (value == 'edit') {
      _navigateToEditTicket(ticketId, ticketData);
    } else if (value == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: const Text('Voulez-vous vraiment supprimer ce ticket ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      
      if (confirmed == true) {
        await _deleteTicket(ticketId);
      }
    }
  },
)
                        ],
                    ],
                  ),
                ),
                
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateTicketScreen(eventId: widget.eventId),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
    
  }

  
}