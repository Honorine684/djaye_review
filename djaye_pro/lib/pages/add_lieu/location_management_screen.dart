import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/pages/add_lieu/add_lieu.dart';
import 'package:djaye_pro/pages/add_lieu/edit_location.dart';
import 'package:djaye_pro/pages/dashboard/location_details.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen({super.key});

  @override
  LocationManagementScreenState createState() => LocationManagementScreenState();
}

class LocationManagementScreenState extends State<LocationManagementScreen> with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _filterBy = 'all';
  final List<String> _filterOptions = ['all', 'myLieux', 'partners'];
  final PlaceService _placeService = PlaceService();
  late AnimationController _animController;
  
  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📍 Gestion des Lieux', style: TextStyle(color: theme.appBarTheme.foregroundColor, fontSize: 15)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: theme.appBarTheme.foregroundColor),
            onPressed: _showFilterOptions,
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const Addlieu()));
            }
          ),
        ],
      ),
      body: Column(
        children: [
          // Section de recherche et de filtres
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceVariant,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Rechercher un lieu...',
                    prefixIcon: Icon(Icons.search, color: theme.iconTheme.color),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: theme.iconTheme.color),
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
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? theme.cardColor,
                    filled: true,
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Chips pour filtrer
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Tous les lieux', 'all'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Mes lieux', 'myLieux'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Partenaires', 'partners'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Liste des lieux
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getLocationsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _buildErrorView('Erreur de chargement');
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final lieux = snapshot.data?.docs ?? [];
                
                // Filtrer les résultats basés sur la recherche
                final filteredLieux = _searchQuery.isEmpty 
                    ? lieux 
                    : lieux.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final nom = (data['nom'] ?? '').toLowerCase();
                        final adresse = (data['adresse'] ?? '').toLowerCase();
                        final ville = (data['ville'] ?? '').toLowerCase();
                        final categorie = (data['categorieNom'] ?? '').toLowerCase();
                        
                        return nom.contains(_searchQuery) || 
                               adresse.contains(_searchQuery) ||
                               ville.contains(_searchQuery) ||
                               categorie.contains(_searchQuery);
                      }).toList();

                if (filteredLieux.isEmpty) {
                  return _buildEmptyView();
                }

                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.1),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: _animController,
                    curve: Curves.easeOut,
                  )),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredLieux.length,
                    itemBuilder: (context, index) {
                      final lieu = filteredLieux[index].data() as Map<String, dynamic>;
                      final isPartner = lieu['etat'] == 'partenaire' && lieu['visibilite'] == true;
                      
                      return _buildLocationCard(
                        name: lieu['nom'] ?? 'Nom inconnu',
                        type: lieu['categorieNom'] ?? 'Type inconnu',
                        address: lieu['adresse'] ?? 'Adresse inconnue',
                        ville: lieu['ville'] ?? '',
                        isPartner: isPartner,
                        imageUrl: lieu['photoCouverture'] ?? '',
                        onEdit: () => _editLocation(filteredLieux[index].id),
                        onDelete: () => _deleteLocation(filteredLieux[index].id),
                        onView: () => _viewLocationDetails(filteredLieux[index].id),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const Addlieu()));
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterBy == value;
    String displayText;
    IconData iconData;
    
    switch (value) {
      case 'all':
        displayText = 'Tous les lieux';
        iconData = Icons.all_inclusive;
        break;
      case 'myLieux':
        displayText = 'Mes lieux';
        iconData = Icons.person;
        break;
      case 'partners':
        displayText = 'Partenaires';
        iconData = Icons.star;
        break;
      default:
        displayText = label;
        iconData = Icons.place;
    }
    
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            iconData,
            size: 16,
            color: isSelected 
                ? Theme.of(context).colorScheme.primary 
                : Theme.of(context).colorScheme.onSurface,
          ),
          const SizedBox(width: 4),
          Text(displayText),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _filterBy = value;
            _animController.reset();
            _animController.forward();
          });
        }
      },
      backgroundColor: Theme.of(context).colorScheme.surface,
      selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
      checkmarkColor: Theme.of(context).colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }
  
  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
              child: Text(
                'Filtrer les lieux',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.all_inclusive, color: _filterBy == 'all' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Tous les lieux'),
              selected: _filterBy == 'all',
              onTap: () {
                setState(() {
                  _filterBy = 'all';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.person, color: _filterBy == 'myLieux' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Mes lieux'),
              selected: _filterBy == 'myLieux',
              onTap: () {
                setState(() {
                  _filterBy = 'myLieux';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.star, color: _filterBy == 'partners' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Partenaires'),
              selected: _filterBy == 'partners',
              onTap: () {
                setState(() {
                  _filterBy = 'partners';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

Stream<QuerySnapshot> _getLocationsStream() {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null) {
    // Si l'utilisateur n'est pas connecté, retourner un stream vide
    return const Stream.empty();
  }

  Query query = _firestore.collection('lieux');
  
  // Appliquer le filtre selon la sélection
  switch (_filterBy) {
    case 'myLieux':
      // Seulement les lieux créés par l'utilisateur actuel
      query = query.where('createdBy', isEqualTo: currentUser.uid);
      break;
    case 'partners':
      // Uniquement les lieux partenaires visibles
      query = query.where('etat', isEqualTo: 'partenaire')
                  .where('visibilite', isEqualTo: true);
      break;
    case 'all':
    default:
      // Tous les lieux visibles (ou créés par l'utilisateur)
      // Vous pouvez choisir d'afficher tous les lieux ou seulement ceux visibles
      query = query.where('visibilite', isEqualTo: true);
      break;
  }
  
  return query.snapshots();
}
  Widget _buildLocationCard({
    required String name,
    required String type,
    required String address,
    required String ville,
    required bool isPartner,
    required String imageUrl,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
    required VoidCallback onView,
  }) {
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image avec badge
          Stack(
            children: [
              if (imageUrl.isNotEmpty)
                Image.network(
                  imageUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 150,
                    color: Theme.of(context).colorScheme.surfaceVariant,
                    child: Center(
                      child: Icon(Icons.image_not_supported, size: 50, color: Colors.grey[400]),
                    ),
                  ),
                )
              else
                Container(
                  height: 150,
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  child: Center(
                    child: Icon(Icons.place, size: 50, color: Colors.grey[400]),
                  ),
                ),
              
              if (isPartner)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        const Text(
                          'Partenaire',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    type,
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
          
          // Informations
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 8),
                
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$address, $ville',
                        style: TextStyle(color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.visibility, size: 18),
                      label: const Text('Voir'),
                      onPressed: onView,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        side: BorderSide(color: Theme.of(context).colorScheme.primary),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Modifier'),
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        side: BorderSide(color: Theme.of(context).colorScheme.primary),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete, size: 18),
                      label: const Text('Supprimer'),
                      onPressed: onDelete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildEmptyView() {
    String message;
    IconData iconData;
    String buttonText;
    
    if (_searchQuery.isNotEmpty) {
      message = 'Aucun lieu trouvé pour "$_searchQuery"';
      iconData = Icons.search_off;
      buttonText = 'Effacer la recherche';
    } else {
      switch (_filterBy) {
        case 'myLieux':
          message = 'Vous n\'avez pas encore ajouté de lieux';
          iconData = Icons.add_location_alt;
          buttonText = 'Ajouter un lieu';
          break;
        case 'partners':
          message = 'Aucun partenaire disponible';
          iconData = Icons.star_border;
          buttonText = 'Voir tous les lieux';
          break;
        default:
          message = 'Aucun lieu disponible';
          iconData = Icons.location_off;
          buttonText = 'Ajouter un lieu';
      }
    }
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(iconData, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              if (_searchQuery.isNotEmpty) {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                });
              } else if (_filterBy != 'all') {
                setState(() {
                  _filterBy = 'all';
                });
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Addlieu()),
                );
              }
            },
            icon: Icon(
              _searchQuery.isNotEmpty ? Icons.clear : 
              _filterBy != 'all' ? Icons.filter_alt_off : Icons.add,
            ),
            label: Text(buttonText),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildErrorView(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.red[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {});
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
  
void _editLocation(String id) async {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null) return;

  final doc = await _firestore.collection('lieux').doc(id).get();
  if (doc.exists && doc.data()?['createdBy'] == currentUser.uid) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => EditLocationScreen(locationId: id)
    ));
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vous ne pouvez modifier que vos propres lieux'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  
  void _viewLocationDetails(String id) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final locationData = await _placeService.getLieuById(id);
      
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
                await _placeService.deleteLocation(id);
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