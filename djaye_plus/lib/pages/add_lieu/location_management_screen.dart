import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/menu/menu_form.dart';
import 'package:djaye_plus/menu/menu_list.dart';
import 'package:djaye_plus/pages/add_lieu/add_lieu.dart';
import 'package:djaye_plus/pages/add_lieu/edit_location.dart';
import 'package:djaye_plus/pages/dashboard/location_details.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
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
  final PlaceService _placeService = PlaceService();
  late AnimationController _animController;
  bool _isAdmin = false; 
  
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
    _checkAdminStatus();
  }

  // Vérifier si l'utilisateur est admin
  Future<void> _checkAdminStatus() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      try {
        // Vérifiez dans votre collection d'utilisateurs si ce user a le rôle admin
        final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          setState(() {
            // Assurez-vous d'ajuster cette logique selon votre structure de données
            _isAdmin = userDoc.data()?['role'] == 'admin';
          });
        }
      } catch (e) {
        print('Erreur lors de la vérification du statut admin: $e');
      }
    }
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
    final isDarkMode = theme.brightness == Brightness.dark;
    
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
              Navigator.push(context, MaterialPageRoute(builder: (context) => const Addlieu())).then((_) {
                setState(() {});
              });
            }
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Tous les lieux', 'all'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Mes lieux', 'myLieux'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Partenaires', 'partners'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Sans partenaires', 'nonPartners'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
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
                      final locationId = filteredLieux[index].id;
                      final createdBy = lieu['createdBy'] as String?;
                      final currentUser = FirebaseAuth.instance.currentUser;
                      
                      final canEdit = _isAdmin || (currentUser != null && createdBy == currentUser.uid);
                      
                      return _buildLocationCard(
                        locationId: locationId,
                        name: lieu['nom'] ?? 'Nom inconnu',
                        type: lieu['categorieNom'] ?? 'Type inconnu',
                        address: lieu['adresse'] ?? 'Adresse inconnue',
                        ville: lieu['ville'] ?? '',
                        isPartner: isPartner,
                        imageUrl: lieu['photoCouverture'] ?? '',
                        disponibiliteMenu: lieu['disponibiliteMenu'] ?? '',
                        onEdit: canEdit ? () => _editLocation(locationId) : null,
                        onDelete: canEdit ? () => _deleteLocation(locationId,lieu['nom']) : null,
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
          Navigator.push(context, MaterialPageRoute(builder: (context) => const Addlieu())).then((_) {
            setState(() {});
          });
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterBy == value;
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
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
      case 'nonPartners':
        displayText = 'Sans partenaires';
        iconData = Icons.star_border;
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
      backgroundColor: isDarkMode 
          ? theme.colorScheme.surface 
          : theme.colorScheme.surface,
      selectedColor: theme.colorScheme.primary.withOpacity(0.2),
      checkmarkColor: theme.colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }
  
  void _showFilterOptions() {
    final theme = Theme.of(context);
    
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
              leading: Icon(Icons.all_inclusive, color: _filterBy == 'all' ? theme.colorScheme.primary : null),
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
              leading: Icon(Icons.person, color: _filterBy == 'myLieux' ? theme.colorScheme.primary : null),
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
              leading: Icon(Icons.star, color: _filterBy == 'partners' ? theme.colorScheme.primary : null),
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
            ListTile(
              leading: Icon(Icons.star_border, color: _filterBy == 'nonPartners' ? theme.colorScheme.primary : null),
              title: const Text('Sans partenaires'),
              selected: _filterBy == 'nonPartners',
              onTap: () {
                setState(() {
                  _filterBy = 'nonPartners';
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
      return const Stream.empty();
    }

    Query query = _firestore.collection('lieux');
    
    switch (_filterBy) {
      case 'myLieux':
        return query.where('adminId', isEqualTo: currentUser.uid).snapshots();
      case 'partners':
        return query.where('etat', isEqualTo: 'partenaire')
                  .where('visibilite', isEqualTo: true)
                  .snapshots();
      case 'nonPartners':
        return query.where('etat', isNotEqualTo: 'sans partenaire')
                  .where('visibilite', isEqualTo: true)
                  .snapshots();
      case 'all':
      default:
        if (_isAdmin) {
          return query.snapshots();
        } else {
          return query.where('visibilite', isEqualTo: true).snapshots();
        }
    }
  }
  
  Widget _buildLocationCard({
    required String locationId,
    required String name,
    required String type,
    required String address,
    required String ville,
    required bool isPartner,
    required String imageUrl,
    required String disponibiliteMenu, 
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _viewLocationDetails(locationId),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Center(
                        child: Icon(
                          Icons.image_not_supported, 
                          size: 50, 
                          color: isDarkMode ? Colors.grey[600] : Colors.grey[400]
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 150,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Center(
                      child: Icon(
                        Icons.place, 
                        size: 50, 
                        color: isDarkMode ? Colors.grey[600] : Colors.grey[400]
                      ),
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
                      color: theme.colorScheme.primary.withOpacity(0.9),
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
                      Icon(
                        Icons.location_on, 
                        size: 16, 
                        color: isDarkMode ? Colors.grey[400] : Colors.grey
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$address, $ville',
                          style: TextStyle(
                            color: isDarkMode ? Colors.grey[400] : Colors.grey
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  
                  if (onEdit != null || onDelete != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildMenuIcon(disponibiliteMenu, locationId),
                      const SizedBox(width: 8),
                      if (onEdit != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit, size: 20),
                        label: const Text(''),
                        onPressed: onEdit,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.primary,
                          side: BorderSide(color: theme.colorScheme.primary),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                      if (onEdit != null && onDelete != null)
                      const SizedBox(width: 8),
                      if (onDelete != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete, size: 20),
                        label: const Text(''),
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
      ),
    );
  }
  
  Widget _buildEmptyView() {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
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
        case 'nonPartners':
          message = 'Aucun lieu sans partenaire n\'est disponible';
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
          Icon(
            iconData, 
            size: 80, 
            color: isDarkMode ? Colors.grey[600] : Colors.grey[400]
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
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
                ).then((_) {
                  setState(() {});
                });
              }
            },
            icon: Icon(
              _searchQuery.isNotEmpty ? Icons.clear : 
              _filterBy != 'all' ? Icons.filter_alt_off : Icons.add,
            ),
            label: Text(buttonText),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildErrorView(String message) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline, 
            size: 80, 
            color: isDarkMode ? Colors.red[400] : Colors.red[300]
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: isDarkMode ? Colors.red[400] : Colors.red[600],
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
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
  
  void _editLocation(String id) async {
    try {
    
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final doc = await _firestore.collection('lieux').doc(id).get();
      Navigator.of(context).pop(); 

      if (doc.exists) {
        if (_isAdmin || doc.data()?['createdBy'] == currentUser.uid) {
          Navigator.push(
            context, 
            MaterialPageRoute(builder: (_) => EditLocationScreen(locationId: id))
          ).then((_) {
            setState(() {});
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vous ne pouvez modifier que vos propres lieux'),
              backgroundColor: Colors.red,
            ),
          );
        }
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
  
void _deleteLocation(String id, String nom) {
  User? currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null) {
    print("Aucun utilisateur connecté");
    return;
  }

  final parentContext = context;

  showDialog(
    context: parentContext,
    builder: (context) => AlertDialog(
      title: const Text("Confirmer la suppression"),
      content: const Text("Êtes-vous sûr de vouloir supprimer ce lieu ? Cette action est irréversible"),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Annuler"),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);

            BuildContext? loadingContext;

            try {
              showDialog(
                context: parentContext,
                barrierDismissible: false,
                builder: (context) {
                  loadingContext = context;
                  return const Center(child: CircularProgressIndicator());
                },
              );

              await _firestore.collection('lieux').doc(id).delete();

              if (loadingContext != null && Navigator.canPop(loadingContext!)) {
                Navigator.pop(loadingContext!);
              }

              await ActivityService().addActivity(
                elementId: id,
                elementName: nom,
                actionType: 'delete',
                elementType: 'lieu',
                userId: currentUser.uid,
              );

              ScaffoldMessenger.of(parentContext).showSnackBar(
                const SnackBar(
                  content: Text('Lieu supprimé avec succès'),
                  backgroundColor: Colors.green,
                ),
              );

              setState(() {});
            } catch (e) {
              if (loadingContext != null && Navigator.canPop(loadingContext!)) {
                Navigator.pop(loadingContext!);
              }

              ScaffoldMessenger.of(parentContext).showSnackBar(
                SnackBar(
                  content: Text('Erreur lors de la suppression: ${e.toString()}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: const Text("Supprimer", style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
}

  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkAdminStatus();
  }
  
Widget _buildMenuIcon(String disponibiliteMenu, String locationId) {
  return OutlinedButton.icon(
    icon: Icon(
      disponibiliteMenu == 'disponible' 
          ? Icons.restaurant_menu 
          : Icons.add_box,
      size: 20,
      color: disponibiliteMenu == 'disponible'
          ? Colors.blue.shade700  
          : Theme.of(context).colorScheme.primary,
    ),
    label: Text(
      disponibiliteMenu == 'disponible' 
          ? 'Voir menu' 
          : 'Créer menu',
      style: TextStyle(
        fontSize: 14,
        color: disponibiliteMenu == 'disponible'
            ? Colors.blue.shade700
            : Theme.of(context).colorScheme.primary,
      ),
    ),
    style: OutlinedButton.styleFrom(
      side: BorderSide(
        color: disponibiliteMenu == 'disponible'
            ? Colors.blue.shade300
            : Theme.of(context).colorScheme.primary.withOpacity(0.5),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      backgroundColor: disponibiliteMenu == 'disponible'
          ? Colors.blue.shade50
          : Colors.transparent,
    ),
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => disponibiliteMenu == 'disponible'
              ? MenuListByLocationPage(lieuId: locationId)
              : MenuEditorScreen(locationId),
        ),
      );
    },
  );
}
}