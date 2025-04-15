import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:djaye_plus/pages/ma_fiche_page.dart';
import 'package:djaye_plus/pages/commandes_historique_page.dart';
import 'package:djaye_plus/pages/notifications_page.dart';
import 'package:djaye_plus/pages/parametres_page.dart';
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final String _userName = "Jean Dupont";
  final int _totalViews = 1420;
  final int _totalOrders = 86;
  final double _averageRating = 4.7;
  
  // Données fictives pour les commandes en cours
 
final List<Map<String, dynamic>> _currentOrders = [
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
];



  void _showAddPromoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter une promotion'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Titre de la promotion',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: 'Réduction (%)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Type',
                        border: OutlineInputBorder(),
                      ),
                      value: 'Pourcentage',
                      items: const [
                        DropdownMenuItem(
                          value: 'Pourcentage',
                          child: Text('Pourcentage'),
                        ),
                        DropdownMenuItem(
                          value: 'Montant fixe',
                          child: Text('Montant fixe'),
                        ),
                      ],
                      onChanged: (value) {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Date de début',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      readOnly: true,
                      initialValue: DateFormat('dd/MM/yyyy').format(DateTime.now()),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Date de fin',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      readOnly: true,
                      initialValue: DateFormat('dd/MM/yyyy').format(
                        DateTime.now().add(const Duration(days: 7)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Obtenir le moment de la journée pour personnaliser la salutation
    final hour = DateTime.now().hour;
    String greeting;
    
    if (hour < 12) {
      greeting = 'Bonjour';
    } else if (hour < 18) {
      greeting = 'Bon après-midi';
    } else {
      greeting = 'Bonsoir';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
        IconButton(
  icon: const Icon(Icons.notifications),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationsPage()),
    );
  },
),
        IconButton(
  icon: const Icon(Icons.settings),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ParametresPage()),
    );
  },
),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Simuler un rafraîchissement des données
          await Future.delayed(const Duration(seconds: 1));
          // Dans une vraie application, vous rechargeriez les données ici
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section de bienvenue
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Theme.of(context).primaryColor.withOpacity(0.7),
                      child: Text(
                        _userName.split(' ').map((word) => word[0]).join(),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$greeting, $_userName',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Voici un résumé de votre activité',
                            style: TextStyle(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MaFichePage()),
    );
  },
  icon: const Icon(Icons.edit),
  label: const Text('Modifier fiche'),
),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Cartes d'information
              Row(
                children: [
                  Expanded(
                    child: _buildInfoCard(
                      title: 'Vues',
                      value: _totalViews.toString(),
                      icon: Icons.visibility,
                      color: Colors.blue,
                      trend: '+12%',
                      trendPositive: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoCard(
                      title: 'Commandes',
                      value: _totalOrders.toString(),
                      icon: Icons.shopping_bag,
                      color: Colors.orange,
                      trend: '+5%',
                      trendPositive: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoCard(
                      title: 'Note',
                      value: _averageRating.toString(),
                      icon: Icons.star,
                      color: Colors.amber,
                      trend: '0.2',
                      trendPositive: true,
                      suffix: '/5',
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Section commandes en cours
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Commandes en cours',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                TextButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CommandesHistoriquePage()),
    );
  },
  child: const Text('Voir tout'),
),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Liste des commandes
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: _currentOrders.length,
                  separatorBuilder: (context, index) => Divider(
                    height: 1,
                    color: Colors.grey.shade300,
                  ),
                  itemBuilder: (context, index) {
                    final order = _currentOrders[index];
                    
                    // Déterminer la couleur et l'icône en fonction du statut
                    IconData statusIcon;
                    Color statusColor;
                    
                    switch (order['status']) {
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
                      default:
                        statusIcon = Icons.help;
                        statusColor = Colors.grey;
                    }
                    
                    return ListTile(
                      title: Row(
                        children: [
                          Text(
                            order['id'],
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
                                  order['status'],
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
                      subtitle: Text(
                        '${order['client']} • ${DateFormat.Hm().format(order['date'])}',
                      ),
                      trailing: Text(
                        '${NumberFormat.currency(locale: 'fr', symbol: 'FCFA', decimalDigits: 0).format(order['amount'])}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      onTap: () {
                        // Afficher les détails de la commande
                      },
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Section promotion
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade300, Colors.purple.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Boostez vos ventes !',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Créez une promotion pour attirer de nouveaux clients et augmenter votre chiffre d\'affaires.',
                            style: TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      onPressed: _showAddPromoDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter promo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.purple,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String trend,
    required bool trendPositive,
    String suffix = '',
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: trendPositive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        trendPositive ? Icons.arrow_upward : Icons.arrow_downward,
                        color: trendPositive ? Colors.green : Colors.red,
                        size: 12,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        trend,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: trendPositive ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  suffix,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}