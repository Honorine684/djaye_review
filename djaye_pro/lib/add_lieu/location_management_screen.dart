import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/add_lieu/add_lieu.dart';
import 'package:djaye_pro/add_lieu/edit_location.dart';
import 'package:djaye_pro/add_lieu/location_details.dart';
import 'package:djaye_pro/menu/menu_form.dart';
import 'package:djaye_pro/menu/menu_list.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  List<QueryDocumentSnapshot> _allLocations = [];
  List<QueryDocumentSnapshot> _filteredLocations = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Utilisateur non connecté';
        });
        return;
      }

      final snapshot = await _firestore
          .collection('lieux')
          .where('partenaireId', isEqualTo: userId)
          .get();

      setState(() {
        _allLocations = snapshot.docs;
        _filterLocations();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur de chargement: $e';
      });
    }
  }

  void _filterLocations() {
    if (_searchQuery.isEmpty) {
      _filteredLocations = List.from(_allLocations);
    } else {
      _filteredLocations = _allLocations.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Recherche dans plusieurs champs pour plus de flexibilité
        final nom = (data['nom'] ?? '').toString().toLowerCase();
        final adresse = (data['adresse'] ?? '').toString().toLowerCase();
        final ville = (data['ville'] ?? '').toString().toLowerCase();
        final categorieNom = (data['categorieNom'] ?? '').toString().toLowerCase();
        final description = (data['description'] ?? '').toString().toLowerCase();
        
        return nom.contains(_searchQuery.toLowerCase()) ||
            adresse.contains(_searchQuery.toLowerCase()) ||
            ville.contains(_searchQuery.toLowerCase()) ||
            categorieNom.contains(_searchQuery.toLowerCase()) ||
            description.contains(_searchQuery.toLowerCase());
      }).toList();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📍 Gestion des Lieux', 
            style: TextStyle(
              color: theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            )
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface),
            onPressed: _loadLocations,
            tooltip: 'Actualiser',
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface),
            onPressed: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => const Addlieu())
              ).then((_) => _loadLocations());
            },
            tooltip: 'Ajouter un lieu',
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
                prefixIcon: Icon(Icons.search, 
                  color: theme.colorScheme.onSurface.withOpacity(0.6)),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, 
                          color: theme.colorScheme.onSurface.withOpacity(0.6)),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                            _filterLocations();
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withOpacity(0.5),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                fillColor: isDarkMode 
                    ? theme.colorScheme.surfaceVariant.withOpacity(0.5)
                    : theme.colorScheme.surface,
                filled: true,
                hintStyle: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              style: TextStyle(color: theme.colorScheme.onSurface),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _filterLocations();
                });
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(child: Text(_errorMessage!))
                    : _filteredLocations.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchQuery.isEmpty
                                      ? 'Aucun lieu disponible'
                                      : 'Aucun résultat pour "$_searchQuery"',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                                  ),
                                ),
                                if (_searchQuery.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _searchController.clear();
                                        _searchQuery = '';
                                        _filterLocations();
                                      });
                                    },
                                    icon: const Icon(Icons.clear),
                                    label: const Text('Effacer la recherche'),
                                  ),
                                ],
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadLocations,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredLocations.length,
                              itemBuilder: (context, index) {
                                final doc = _filteredLocations[index];
                                final lieu = doc.data() as Map<String, dynamic>;
                                
                                return _buildLocationCard(
                                  name: lieu['nom'] ?? 'Nom inconnu',
                                  type: lieu['categorieNom'] ?? 'Type inconnu',
                                  address: lieu['adresse'] ?? 'Adresse inconnue',
                                  ville: lieu['ville'] ?? '',
                                  etatPartenaire: lieu['etat'] ?? 'etat inconnu',
                                  imageUrl: lieu['photoCouverture'] ?? '',
                                  disponibiliteMenu: lieu['disponibiliteMenu'] ?? '',
                                  id: doc.id,
                                  onEdit: () => _editLocation(doc.id),
                                  onDelete: () => _deleteLocation(doc.id),
                                  context: context,
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context, 
            MaterialPageRoute(builder: (context) => const Addlieu())
          ).then((_) => _loadLocations());
        },
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: const Icon(Icons.add),
        tooltip: 'Ajouter un lieu',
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
    required String disponibiliteMenu, 
    required String id,
    required BuildContext context,
  }) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    // Couleurs adaptées au thème clair/sombre
    final cardColor = isDarkMode 
        ? theme.colorScheme.surfaceVariant 
        : theme.colorScheme.surface;
    
    final textColor = theme.colorScheme.onSurface;
    final secondaryTextColor = theme.colorScheme.onSurface.withOpacity(0.7);
    
    return GestureDetector(
      onTap: () => _viewLocationDetails(id),
      child: Card(
        color: cardColor,
        elevation: 4,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image avec statut overlay
            Stack(
              children: [
                if (imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    child: Image.network(
                      imageUrl,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 180,
                          width: double.infinity,
                          color: theme.colorScheme.surfaceVariant,
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported,
                              size: 64,
                              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.4),
                            ),
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 180,
                          width: double.infinity,
                          color: theme.colorScheme.surfaceVariant,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / 
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.location_on,
                        size: 64,
                        color: theme.colorScheme.onSurfaceVariant.withOpacity(0.4),
                      ),
                    ),
                  ),
                
                // Badge de statut
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: etatPartenaire == 'approuvé' 
                          ? Colors.green.withOpacity(0.8)
                          : etatPartenaire == 'en attente'
                              ? Colors.orange.withOpacity(0.8)
                              : Colors.red.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      etatPartenaire.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            // Contenu
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          type,
                          style: TextStyle(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                    
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: secondaryTextColor),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '$address, $ville',
                          style: TextStyle(color: secondaryTextColor),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                    
                  const SizedBox(height: 16),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                     
                      _buildActionButton(
                        onPressed: onEdit,
                        icon: Icons.edit,
                        label: 'Modifier',
                        color: theme.colorScheme.tertiary,
                      ),
                      _buildActionButton(
                        onPressed: () {
                          if (disponibiliteMenu == 'disponible') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MenuListByLocationPage(
                                  lieuId: id,
                                  lieuName: name,
                                ),
                              ),
                            ).then((_) => _loadLocations());
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MenuEditorScreen(id), 
                              ),
                            ).then((_) => _loadLocations());
                          }
                        },
                        icon: disponibiliteMenu == 'disponible'
                            ? Icons.restaurant_menu
                            : Icons.add_circle_outline,
                        label: disponibiliteMenu == 'disponible'
                            ? 'Menu'
                            : 'Créer',
                        color: disponibiliteMenu == 'disponible'
                            ? Colors.green
                            : Colors.orange,
                      ),
                      _buildActionButton(
                        onPressed: onDelete,
                        icon: Icons.delete,
                        label: 'Supprimer',
                        color: Colors.red,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 20),
      label: Text(
        label,
        style: TextStyle(color: color, fontSize: 12),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  void _editLocation(String id) {
    Navigator.push(
      context, 
      MaterialPageRoute(
        builder: (_) => EditLocationScreen(locationId: id)
      )
    ).then((_) => _loadLocations());
  }

  void _viewLocationDetails(String id) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final locationData = await PlaceService().getLieuById(id);
      
      if (!mounted) return;
      Navigator.of(context).pop();

      if (locationData != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LocationDetailScreen(location: locationData),
          ),
        ).then((_) => _loadLocations());
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ce lieu n\'existe pas ou a été supprimé'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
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
                await PlaceService().deleteLocation(id);
                
                // Rafraîchir la liste après suppression
                _loadLocations();
                
                if (!mounted) return;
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