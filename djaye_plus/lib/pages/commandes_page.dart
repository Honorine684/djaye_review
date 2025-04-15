import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CommandesPage extends StatefulWidget {
  const CommandesPage({super.key});

  @override
  State<CommandesPage> createState() => _CommandesPageState();
}

class _CommandesPageState extends State<CommandesPage> {
  bool _afficherEnCours = true;
  
  // Exemple de données de commandes
  final List<Map<String, dynamic>> _commandes = [
    {
      'id': 1,
      'date': DateTime.now().subtract(const Duration(hours: 2)),
      'client': 'Sophie Martin',
      'contenu': '1x Plat du jour, 1x Dessert',
      'montant': 22.50,
      'termine': false,
    },
    {
      'id': 2,
      'date': DateTime.now().subtract(const Duration(hours: 5)),
      'client': 'Thomas Dubois',
      'contenu': '2x Menu complet',
      'montant': 45.00,
      'termine': false,
    },
    {
      'id': 3,
      'date': DateTime.now().subtract(const Duration(days: 1)),
      'client': 'Emma Leroy',
      'contenu': '1x Salade, 1x Sandwich',
      'montant': 18.90,
      'termine': true,
    },
    {
      'id': 4,
      'date': DateTime.now().subtract(const Duration(days: 2)),
      'client': 'Lucas Petit',
      'contenu': '1x Pizza, 2x Boissons',
      'montant': 24.50,
      'termine': true,
    },
    {
      'id': 5,
      'date': DateTime.now().subtract(const Duration(hours: 1)),
      'client': 'Léa Dupont',
      'contenu': '3x Café, 3x Croissant',
      'montant': 15.00,
      'termine': false,
    },
  ];

  List<Map<String, dynamic>> get _commandesFiltrees {
    return _commandes.where((commande) => commande['termine'] != _afficherEnCours).toList();
  }

  void _toggleCommandeStatus(int id) {
    setState(() {
      final index = _commandes.indexWhere((commande) => commande['id'] == id);
      if (index != -1) {
        _commandes[index]['termine'] = !_commandes[index]['termine'];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Commandes'),
        actions: [
          // Bouton de filtre
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _afficherEnCours = !_afficherEnCours;
                });
              },
              icon: Icon(
                _afficherEnCours ? Icons.timer : Icons.check_circle,
                color: _afficherEnCours ? Colors.orange : Colors.green,
              ),
              label: Text(
                _afficherEnCours ? 'En cours' : 'Terminées',
                style: TextStyle(
                  color: _afficherEnCours ? Colors.orange : Colors.green,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _commandesFiltrees.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _afficherEnCours ? Icons.timer_off : Icons.check_circle_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _afficherEnCours 
                        ? 'Aucune commande en cours'
                        : 'Aucune commande terminée',
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _commandesFiltrees.length,
              itemBuilder: (context, index) {
                final commande = _commandesFiltrees[index];
                final dateFormatter = DateFormat('dd/MM/yyyy - HH:mm');
                
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              dateFormatter.format(commande['date']),
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              '${commande['montant'].toStringAsFixed(2)} €',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          commande['client'],
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          commande['contenu'],
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (_afficherEnCours)
                              ElevatedButton.icon(
                                onPressed: () => _toggleCommandeStatus(commande['id']),
                                icon: Icon(
                                  commande['termine'] ? Icons.refresh : Icons.check,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  commande['termine'] ? 'Marquer comme en cours' : 'Marquer comme prêt',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: commande['termine'] ? Colors.orange : Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            if (!_afficherEnCours)
                              TextButton.icon(
                                onPressed: () => _toggleCommandeStatus(commande['id']),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Remettre en cours'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}