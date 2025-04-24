import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TicketSelectionWidget extends StatefulWidget {
  final String eventId;
  final Function(Map<String, dynamic>) onTicketSelected;

  const TicketSelectionWidget({
    Key? key,
    required this.eventId,
    required this.onTicketSelected,
  }) : super(key: key);

  @override
  State<TicketSelectionWidget> createState() => _TicketSelectionWidgetState();
}

class _TicketSelectionWidgetState extends State<TicketSelectionWidget> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _tickets = [];
  Map<String, dynamic>? _selectedTicket;

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('tickets')
          .where('eventId', isEqualTo: widget.eventId)
          .where('dateDebutVente', isLessThanOrEqualTo: Timestamp.now())
          .where('dateFinVente', isGreaterThanOrEqualTo: Timestamp.now())
          .orderBy('dateFinVente', descending: false)
          .orderBy('price', descending: false)
          .get();

      final tickets = querySnapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();

      setState(() {
        _tickets = tickets;
        _isLoading = false;
        
        // Sélectionner automatiquement le ticket le moins cher
        if (_tickets.isNotEmpty) {
          _selectedTicket = _tickets.first;
          widget.onTicketSelected(_selectedTicket!);
        }
      });
    } catch (e) {
      print('Erreur lors du chargement des tickets: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_tickets.isEmpty) {
      return const Center(
        child: Text('Aucun ticket disponible pour cet événement'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choisissez votre type de ticket',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(_tickets.length, (index) {
          final ticket = _tickets[index];
          final isSelected = _selectedTicket != null && _selectedTicket!['id'] == ticket['id'];
          
          return _buildTicketCard(ticket, isSelected);
        }),
      ],
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket, bool isSelected) {
    final availableQuantity = ticket['quantity'] ?? 0;
    final bool isAvailable = availableQuantity > 0;
    
    return GestureDetector(
      onTap: isAvailable ? () {
        setState(() {
          _selectedTicket = ticket;
          widget.onTicketSelected(ticket);
        });
      } : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected 
                ? Theme.of(context).primaryColor 
                : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          color: isSelected 
              ? Theme.of(context).primaryColor.withOpacity(0.1)
              : isAvailable 
                  ? Colors.white 
                  : Colors.grey.shade200,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              isSelected
                  ? Icon(
                      Icons.check_circle,
                      color: Theme.of(context).primaryColor,
                    )
                  : Icon(
                      isAvailable ? Icons.confirmation_number_outlined : Icons.do_not_disturb,
                      color: isAvailable ? Colors.grey : Colors.red.shade300,
                    ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket['nom'] ?? 'Standard',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isAvailable ? Colors.black : Colors.grey,
                      ),
                    ),
                    if (ticket['description'] != null && ticket['description'].toString().isNotEmpty)
                      Text(
                        ticket['description'],
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (!isAvailable)
                      Text(
                        'Non disponible',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                '${(ticket['price'] ?? 0).toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isAvailable 
                      ? Theme.of(context).primaryColor
                      : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}