import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/add_lieu/add_lieu.dart';
import 'package:djaye_pro/add_lieu/edit_location.dart';
import 'package:djaye_pro/add_lieu/location_details.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen({super.key});

  @override
  LocationManagementScreenState createState() => LocationManagementScreenState();
}

class LocationManagementScreenState extends State<LocationManagementScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📍 Gestion des Lieux', style: TextStyle(color: theme.appBarTheme.foregroundColor,fontSize: 15)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: theme.appBarTheme.foregroundColor),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context)=> const Addlieu()));
            }
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher un lieu...',
                prefixIcon: Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceVariant
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('lieux').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Erreur de chargement'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('Aucun lieu disponible'));
                }

                // Filtrer les lieux selon le terme de recherche
                final allLieux = snapshot.data!.docs;
                List<QueryDocumentSnapshot> filteredLieux = _searchQuery.isEmpty 
                    ? allLieux 
                    : allLieux.where((doc) {
                        final lieu = doc.data() as Map<String, dynamic>;
                        final nom = (lieu['nom'] ?? '').toString().toLowerCase();
                        final categorie = (lieu['categorieNom'] ?? '').toString().toLowerCase();
                        final adresse = (lieu['adresse'] ?? '').toString().toLowerCase();
                        final ville = (lieu['ville'] ?? '').toString().toLowerCase();
                        
                        return nom.contains(_searchQuery) || 
                               categorie.contains(_searchQuery) || 
                               adresse.contains(_searchQuery) ||
                               ville.contains(_searchQuery);
                      }).toList();

                if (filteredLieux.isEmpty) {
                  return Center(child: Text('Aucun résultat pour "$_searchQuery"'));
                }

                return ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: filteredLieux.length,
                  itemBuilder: (context, index) {
                    final lieu = filteredLieux[index].data() as Map<String, dynamic>;
                    return _buildLocationCard(
                      name: lieu['nom'] ?? 'Nom inconnu',
                      type: lieu['categorieNom'] ?? 'Type inconnu',
                      address: lieu['adresse'] ?? 'Adresse inconnue',
                      ville: lieu['ville'] ?? '',
                      etatPartenaire: lieu['etat'] ?? 'etat inconnu',
                      imageUrl: lieu['photoCouverture'] ?? '',
                      onEdit: () => _editLocation(filteredLieux[index].id),
                      onDelete: () => _deleteLocation(filteredLieux[index].id),
                      onView: () => _viewLocationDetails(filteredLieux[index].id),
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

  Widget _buildLocationCard({
    required String name,
    required String type,
    required String address,
    required String ville,
    required String etatPartenaire, 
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
                if (!isPartner)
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
            
            SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.visibility, color: Colors.blue),
                  onPressed: onView,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(color: Theme.of(context).colorScheme.primary),
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                SizedBox(width: 8),

                IconButton(
                  icon: Icon(Icons.edit, color: Colors.white),
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(color: Theme.of(context).colorScheme.primary),
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                SizedBox(width: 8),

                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: BorderSide(color: Colors.red),
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ]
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
        content: const Text("Êtes-vous sûr de vouloir supprimer ce lieu? Cette action est irréversible"),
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
                    content: Text("Lieu supprimé avec succès"),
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
}