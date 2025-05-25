import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/pages/dashboard/gestion_lieu_abonnement_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class GestionLieuxAdmin extends StatefulWidget {
  const GestionLieuxAdmin({Key? key}) : super(key: key);

  @override
  _GestionLieuxAdminState createState() => _GestionLieuxAdminState();
}

class _GestionLieuxAdminState extends State<GestionLieuxAdmin> {
  final LieuService _lieuService = LieuService();
  List<QueryDocumentSnapshot> _lieux = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _chargerLieux();
  }

  Future<void> _chargerLieux() async {
    final snapshot = await _lieuService.getLieuxAdmin();
    setState(() {
      _lieux = snapshot.docs;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Lieux'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _chargerLieux,
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: _lieux.length,
        itemBuilder: (context, index) {
          final lieu = _lieux[index].data() as Map<String, dynamic>;
          final dateActivation = (lieu['createdAt'] as Timestamp).toDate();
          final finPeriodeGratuite = DateTime(
            dateActivation.year,
            dateActivation.month + 5,
            dateActivation.day,
          );

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: lieu['visibilite'] ? Colors.green : Colors.red,
                child: Icon(
                  lieu['visibilite'] ? Icons.check : Icons.block,
                  color: Colors.white,
                ),
              ),
              title: Text(lieu['nom']),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ajouté le ${DateFormat('dd/MM/yyyy').format(dateActivation)}'),
                  Text(
                    lieu['periodeGratuiteFinie'] 
                        ? 'Période gratuite terminée'
                        : 'Période gratuite jusqu\'au ${DateFormat('dd/MM/yyyy').format(finPeriodeGratuite)}',
                    style: TextStyle(
                      color: lieu['periodeGratuiteFinie'] ? Colors.red : Colors.green,
                    ),
                  ),
                ],
              ),
              trailing: Switch(
                value: lieu['visibilite'],
                onChanged: (value) async {
                  await _lieuService.toggleVisibiliteLieu(_lieux[index].id, value);
                  _chargerLieux();
                },
              ),
            ),
          );
        },
      ),
    );
  }
}