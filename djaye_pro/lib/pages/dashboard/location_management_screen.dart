import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/pages/dashboard/edit_location.dart';
import 'package:djaye_pro/pages/dashboard/location_details.dart';
import 'package:djaye_pro/service/place_service.dart';
import 'package:flutter/material.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen({super.key});

  @override
  LocationManagementScreenState createState() => LocationManagementScreenState();
}

class LocationManagementScreenState extends State<LocationManagementScreen> {
   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('📍 Gestion des Lieux', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.add, color: Colors.white),
            onPressed: () => _showAddLocationDialog(),
          ),
        ],
      ),
        body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('lieux').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erreur de chargement'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          final lieux = snapshot.data!.docs;

          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: lieux.length,
            itemBuilder: (context, index) {
              final lieu = lieux[index].data() as Map<String, dynamic>;
              return _buildLocationCard(
                name: lieu['nom'] ?? 'Nom inconnu',
                type: lieu['categorieNom'] ?? 'Type inconnu',
                address: lieu['adresse'] ?? 'Adresse inconnue',
                ville: lieu['ville'] ?? '',
                etatPartenaire: lieu['etat'] ?? 'etat inconnu',
                prixEntree: lieu['prixEntree']?.toDouble() ?? 0.0,
                imageUrl: lieu['photoCouverture'] ?? '',
                onEdit: () => _editLocation(lieux[index].id),
                onDelete: () => _deleteLocation(lieux[index].id),
                onView: () => _viewLocationDetails(lieux[index].id),
              );
            },
          );
        },
      ),
    );
  }

Widget _buildLocationCard({
  required String name,
  required String type,
  required String address,
  required String ville,
  required String etatPartenaire, 
  required double prixEntree,
  required String imageUrl,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
  required VoidCallback onView,
}) {
  final isPartner = etatPartenaire == 'partenaire'; 
  
  return Card(
    color: Colors.grey[900],
    margin: EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                imageUrl,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              if (isPartner)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Partenaire',
                        style: TextStyle(color: Colors.amber, fontSize: 12),
                      ),
                    ],
                  ),
                ),
            
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_off, color: Colors.grey, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Sans partenaire',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
          ),
            
            SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.category, size: 16, color: Colors.blue),
                SizedBox(width: 4),
                Text(type, style: TextStyle(color: Colors.blue)),
              ],
            ),
            
            SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey),
                SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '$address, $ville',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.attach_money, size: 16, color: Colors.green),
                SizedBox(width: 4),
                Text(
                  'Entrée: ${prixEntree > 0 ? '$prixEntree fcfa' : 'Gratuit'}',
                  style: TextStyle(color: Colors.green),
                ),
              ],
            ),
            
            
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.visibility, color: Colors.blue),
                  onPressed: onView,
                ),
                IconButton(
                  icon: Icon(Icons.edit, color: Colors.white),
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
void _editLocation(String id) {
   Navigator.push(context, MaterialPageRoute(
      builder: (_) => EditLocationScreen(locationId: id)
    ));
  }
void _viewLocationDetails(String id) async {
  try {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final locationData = await PlaceService().getLieuById(id);
    
    Navigator.of(context).pop();

    if (locationData != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LocationDetailScreen(location: locationData),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce lieu n\'existe pas ou a été supprimé'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    Navigator.of(context).pop();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  void _deleteLocation(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmer la suppression"),
        content: const Text("Êtes-vous sûr de vouloir supprimer ce lieu ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                PlaceService().deleteLocation(id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Logement supprimé avec succès"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Erreur lors de la suppression: $e"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              "Supprimer",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddLocationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text('Ajouter un lieu', style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: 'Nom du lieu',
                  labelStyle: TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                ),
                style: TextStyle(color: Colors.white),
              ),
              SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Type',
                  labelStyle: TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                ),
                style: TextStyle(color: Colors.white),
              ),
              SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Adresse',
                  labelStyle: TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                ),
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: Text('Annuler', style: TextStyle(color: Colors.grey)),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: Text('Ajouter', style: TextStyle(color: Colors.white)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}