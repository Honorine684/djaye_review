import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PartnerWalletPage extends StatelessWidget {
  const PartnerWalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        
      ),
      body: Column(
        children: [
          // Section Solde
          _buildBalanceSection(),
          // Historique des tickets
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
          const Text(
            '124 750 FCFA',
            style: TextStyle(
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

  Widget _buildTicketHistory() {
    final tickets = [
      TicketPurchase(
        id: 'TKT-789',
        venueName: 'Plage Fidjrossè',
        ticketType: 'Pass journée',
        quantity: 2,
        totalAmount: 10000,
        purchaseDate: DateTime.now().subtract(const Duration(hours: 3)),
        status: TicketStatus.used,
      ),
      TicketPurchase(
        id: 'TKT-456',
        venueName: 'Club Nautique',
        ticketType: 'Entrée VIP',
        quantity: 1,
        totalAmount: 7500,
        purchaseDate: DateTime.now().subtract(const Duration(days: 1)),
        status: TicketStatus.active,
      ),
      TicketPurchase(
        id: 'TKT-123',
        venueName: 'Parc de la Pendjari',
        ticketType: 'Pass 2 jours',
        quantity: 3,
        totalAmount: 22500,
        purchaseDate: DateTime.now().subtract(const Duration(days: 3)),
        status: TicketStatus.cancelled,
      ),
      TicketPurchase(
        id: 'TKT-012',
        venueName: 'Hôtel du Lac',
        ticketType: 'Entrée standard',
        quantity: 4,
        totalAmount: 12000,
        purchaseDate: DateTime.now().subtract(const Duration(days: 5)),
        status: TicketStatus.used,
      ),
    ];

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
                  'Mes tickets achetés',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Voir tout l'historique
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
            child: ListView.separated(
              itemCount: tickets.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final ticket = tickets[index];
                return _buildTicketItem(ticket);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketItem(TicketPurchase ticket) {
    final statusColor = ticket.status == TicketStatus.active
        ? Colors.green
        : ticket.status == TicketStatus.used
            ? Colors.blue
            : Colors.red;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFD81B60).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.confirmation_number, color: Color(0xFFD81B60)),
      ),
      title: Text(
        ticket.venueName,
        style: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            '${ticket.ticketType} • ${ticket.quantity}x',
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
                  ticket.status.toString().split('.').last,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat('dd/MM/yyyy').format(ticket.purchaseDate),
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
            '-${ticket.totalAmount} FCFA',
            style: const TextStyle(
              color: Color(0xFFD81B60),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ticket.id,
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