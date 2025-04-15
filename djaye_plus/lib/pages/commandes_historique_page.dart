import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CommandesHistoriquePage extends StatefulWidget {
  const CommandesHistoriquePage({super.key});

  @override
  State<CommandesHistoriquePage> createState() => _CommandesHistoriquePageState();
}

class _CommandesHistoriquePageState extends State<CommandesHistoriquePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // Données fictives pour les commandes
  final List<Map<String, dynamic>> _commandes = [
    {
      'id': '#12345',
      'client': 'Kokou Sabi',
      'date': DateTime.now().subtract(const Duration(hours: 3)),
      'amount': 45000,
      'status': 'En préparation',
    },
    {
      'id': '#12346',
      'client': 'Ayélé Adjavon',
      'date': DateTime.now().subtract(const Duration(hours: 5)),
      'amount': 75000,
      'status': 'En livraison',
    },
    {
      'id': '#12347',
      'client': 'Afiavi Tognon',
      'date': DateTime.now().subtract(const Duration(hours: 8)),
      'amount': 25000,
      'status': 'En préparation',
    },
    {
      'id': '#12348',
      'client': 'Koffi Agossou',
      'date': DateTime.now().subtract(const Duration(hours: 10)),
      'amount': 50000,
      'status': 'Prêt à expédier',
    },
    {
      'id': '#12349',
      'client': 'Abiba Zinsou',
      'date': DateTime.now().subtract(const Duration(hours: 24)),
      'amount': 92000,
      'status': 'En livraison',
    },
    {
      'id': '#12350',
      'client': 'Séraphin Dossou',
      'date': DateTime.now().subtract(const Duration(days: 2)),
      'amount': 35000,
      'status': 'Livré',
    },
    {
      'id': '#12351',
      'client': 'Odette Adjaho',
      'date': DateTime.now().subtract(const Duration(days: 3)),
      'amount': 80000,
      'status': 'Livré',
    },
    {
      'id': '#12352',
      'client': 'Mathias Gnonlonfin',
      'date': DateTime.now().subtract(const Duration(days: 5)),
      'amount': 42000,
      'status': 'Annulé',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des commandes'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Toutes'),
            Tab(text: 'En préparation'),
            Tab(text: 'Prêt à expédier'),
            Tab(text: 'En livraison'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCommandesList(_commandes),
          _buildCommandesList(_commandes.where((cmd) => cmd['status'] == 'En préparation').toList()),
          _buildCommandesList(_commandes.where((cmd) => cmd['status'] == 'Prêt à expédier').toList()),
          _buildCommandesList(_commandes.where((cmd) => cmd['status'] == 'En livraison').toList()),
        ],
      ),
    );
  }

  Widget _buildCommandesList(List<Map<String, dynamic>> commandes) {
    if (commandes.isEmpty) {
      return const Center(
        child: Text('Aucune commande trouvée'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: commandes.length,
      separatorBuilder: (context, index) => const Divider(),
      itemBuilder: (context, index) {
        final commande = commandes[index];
        
        // Déterminer la couleur et l'icône en fonction du statut
        IconData statusIcon;
        Color statusColor;
        
        switch (commande['status']) {
          case 'En préparation':
            statusIcon = Icons.pending;
            statusColor = Colors.orange;
            break;
          case 'Prêt à expédier':
            statusIcon = Icons.inventory;
            statusColor = Colors.blue;
            break;
          case 'En livraison':
            statusIcon = Icons.local_shipping;
            statusColor = Colors.green;
            break;
          case 'Livré':
            statusIcon = Icons.check_circle;
            statusColor = Colors.green.shade800;
            break;
          case 'Annulé':
            statusIcon = Icons.cancel;
            statusColor = Colors.red;
            break;
          default:
            statusIcon = Icons.help;
            statusColor = Colors.grey;
        }
        
        return Card(
          elevation: 2,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Row(
              children: [
                Text(
                  commande['id'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        commande['status'],
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text('Client: ${commande['client']}'),
                Text('Date: ${DateFormat('dd/MM/yyyy HH:mm').format(commande['date'])}'),
              ],
            ),
            trailing: Text(
              '${NumberFormat.currency(locale: 'fr', symbol: 'FCFA', decimalDigits: 0).format(commande['amount'])}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            onTap: () {
              _showCommandeDetails(context, commande);
            },
          ),
        );
      },
    );
  }

  void _showCommandeDetails(BuildContext context, Map<String, dynamic> commande) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Commande ${commande['id']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Client: ${commande['client']}'),
            const SizedBox(height: 8),
            Text('Statut: ${commande['status']}'),
            const SizedBox(height: 8),
            Text('Date: ${DateFormat('dd/MM/yyyy HH:mm').format(commande['date'])}'),
            const SizedBox(height: 8),
            Text('Montant: ${NumberFormat.currency(locale: 'fr', symbol: 'FCFA', decimalDigits: 0).format(commande['amount'])}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}