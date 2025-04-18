import 'package:djaye_pro/pages/add_event/edit_event.dart';
import 'package:djaye_pro/pages/add_event/event_details.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/pages/add_event/add_event.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EventManagementScreen extends StatefulWidget {
  const EventManagementScreen({super.key});

  @override
  _EventManagementScreenState createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen> with SingleTickerProviderStateMixin {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  final List<String> _filterOptions = ['Tous', 'À venir', 'Passés', 'Aujourd\'hui', 'Mes événements', 'Partenaires'];
  final EventService _eventService = EventService();
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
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

  Query<Map<String, dynamic>> _getEventsQuery() {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection('evenements');
    
    // Filtres temporels
    switch (_selectedFilter) {
      case 'À venir':
        query = query.where('dateDebut', isGreaterThan: Timestamp.fromDate(DateTime.now()));
        break;
      case 'Passés':
        query = query.where('dateFin', isLessThan: Timestamp.fromDate(DateTime.now()));
        break;
      case 'Aujourd\'hui':
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);
        query = query.where('dateDebut', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
                     .where('dateDebut', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
        break;
      case 'Mes événements':
        query = query.where('createdBy', isEqualTo: FirebaseAuth.instance.currentUser?.uid);
        break;
      case 'Partenaires':
        query = query.where('etat', isEqualTo: 'partenaire')
                     .where('visibilite', isEqualTo: true);
        break;
    }
    
    // Toujours trier par date de début
    query = query.orderBy('dateDebut', descending: false);
    
    return query;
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
                'Filtrer les événements',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.all_inclusive, color: _selectedFilter == 'Tous' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Tous les événements'),
              selected: _selectedFilter == 'Tous',
              onTap: () {
                setState(() {
                  _selectedFilter = 'Tous';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.upcoming, color: _selectedFilter == 'À venir' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('À venir'),
              selected: _selectedFilter == 'À venir',
              onTap: () {
                setState(() {
                  _selectedFilter = 'À venir';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.history, color: _selectedFilter == 'Passés' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Passés'),
              selected: _selectedFilter == 'Passés',
              onTap: () {
                setState(() {
                  _selectedFilter = 'Passés';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.today, color: _selectedFilter == 'Aujourd\'hui' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Aujourd\'hui'),
              selected: _selectedFilter == 'Aujourd\'hui',
              onTap: () {
                setState(() {
                  _selectedFilter = 'Aujourd\'hui';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.person, color: _selectedFilter == 'Mes événements' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Mes événements'),
              selected: _selectedFilter == 'Mes événements',
              onTap: () {
                setState(() {
                  _selectedFilter = 'Mes événements';
                  _animController.reset();
                  _animController.forward();
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.star, color: _selectedFilter == 'Partenaires' ? Theme.of(context).colorScheme.primary : null),
              title: const Text('Partenaires'),
              selected: _selectedFilter == 'Partenaires',
              onTap: () {
                setState(() {
                  _selectedFilter = 'Partenaires';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📍 Gestion des évenements', style: TextStyle(color: theme.appBarTheme.foregroundColor, fontSize: 15)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: theme.appBarTheme.foregroundColor),
            onPressed: _showFilterOptions,
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AddEvent()));
            }
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceVariant,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Rechercher un événement...',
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
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 0),
                    fillColor: Theme.of(context).inputDecorationTheme.fillColor ?? theme.cardColor,
                    filled: true,
                  ),
                ),
                SizedBox(height: 12),
                
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _buildFilterChips(),
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getEventsQuery().snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return _buildErrorView('Erreur: ${snapshot.error}');
                }
                
                final events = snapshot.data?.docs ?? [];
                
                // Filtrage par recherche texte
                final filteredEvents = events.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (_searchQuery.isEmpty) return true;
                  
                  final nom = (data['nom'] ?? '').toLowerCase();
                  final description = (data['description'] ?? '').toLowerCase();
                  final lieuNom = (data['lieuNom'] ?? '').toLowerCase();
                  final ville = (data['ville'] ?? '').toLowerCase();
                  final searchLower = _searchQuery.toLowerCase();
                  
                  return nom.contains(searchLower) ||
                         description.contains(searchLower) ||
                         lieuNom.contains(searchLower) ||
                         ville.contains(searchLower);
                }).toList();
                
                if (filteredEvents.isEmpty) {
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
                    padding: EdgeInsets.all(8),
                    itemCount: filteredEvents.length,
                    itemBuilder: (context, index) {
                      final doc = filteredEvents[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final id = doc.id;
                      
                      final dateDebut = (data['dateDebut'] as Timestamp).toDate();
                      final dateFin = (data['dateFin'] as Timestamp).toDate();
                      final isUpcoming = dateDebut.isAfter(DateTime.now());
                      final isPast = dateFin.isBefore(DateTime.now());
                      final isPartner = data['etat'] == 'partenaire' && data['visibilite'] == true;
                      
                      return _buildEventCard(id, data, isUpcoming, isPast, isPartner);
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
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AddEvent()),
          );
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  List<Widget> _buildFilterChips() {
    return _filterOptions.map((filter) {
      final isSelected = _selectedFilter == filter;
      
      IconData iconData;
      switch (filter) {
        case 'Tous':
          iconData = Icons.all_inclusive;
          break;
        case 'À venir':
          iconData = Icons.upcoming;
          break;
        case 'Passés':
          iconData = Icons.history;
          break;
        case 'Aujourd\'hui':
          iconData = Icons.today;
          break;
        case 'Mes événements':
          iconData = Icons.person;
          break;
        case 'Partenaires':
          iconData = Icons.star;
          break;
        default:
          iconData = Icons.event;
      }
      
      return Padding(
        padding: const EdgeInsets.only(right: 8.0),
        child: FilterChip(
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
              Text(filter),
            ],
          ),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                _selectedFilter = filter;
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
        ),
      );
    }).toList();
  }

  Widget _buildEventCard(String id, Map<String, dynamic> data, bool isUpcoming, bool isPast, bool isPartner) {
    final theme = Theme.of(context);

    final nom = data['nom'] ?? 'Sans nom';
    final lieu = data['lieuNom'] ?? 'Lieu inconnu';
    final ville = data['ville'] ?? '';
    final categorie = data['categorieNom'] ?? 'Non catégorisé';
    final dateDebut = (data['dateDebut'] as Timestamp).toDate();
    final dateFin = (data['dateFin'] as Timestamp).toDate();
    final prix = data['prixEntree'] ?? 0.0;
    final image = data['photoCouverture'] ?? '';
    
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final formattedDateDebut = dateFormat.format(dateDebut);
    final formattedDateFin = dateFormat.format(dateFin);
    
    Color statusColor;
    String statusText;
    
    if (isUpcoming) {
      statusColor = Colors.green;
      statusText = 'À venir';
    } else if (isPast) {
      statusColor = Colors.grey;
      statusText = 'Terminé';
    } else {
      statusColor = Colors.orange;
      statusText = 'En cours';
    }
    
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            child: Stack(
              children: [
                image.isNotEmpty
                    ? Image.network(
                        image,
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
                    : Container(
                        height: 150,
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        child: Center(
                          child: Icon(Icons.event, size: 50, color: Colors.grey[400]),
                        ),
                      ),
                      
                // Status badge (À venir, Terminé, En cours)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.9),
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
                      statusText,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                
                // Catégorie badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                      categorie,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                
                // Badge partenaire si applicable
                if (isPartner)
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                          Icon(Icons.star, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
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
              ],
            ),
          ),
          
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nom,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$lieu, $ville',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Du $formattedDateDebut',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Au $formattedDateFin',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.monetization_on, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text(
                      prix > 0 ? '$prix FCFA' : 'Gratuit',
                      style: TextStyle(
                        color: prix > 0 ? Colors.black87 : Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      icon: Icon(Icons.visibility, size: 18),
                      label: Text('Voir'),
                      onPressed: () => _viewEventDetails(id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        side: BorderSide(color: Theme.of(context).colorScheme.primary),
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: Icon(Icons.edit, size: 18),
                      label: Text('Modifier'),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => EditEvent(eventId: id)));
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        side: BorderSide(color: Theme.of(context).colorScheme.primary),
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: Icon(Icons.delete, size: 18),
                      label: Text('Supprimer'),
                      onPressed: () {
                        _showDeleteConfirmationDialog(id);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: BorderSide(color: Colors.red),
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
      message = 'Aucun événement trouvé pour "$_searchQuery"';
      iconData = Icons.search_off;
      buttonText = 'Effacer la recherche';
    } else {
      switch (_selectedFilter) {
        case 'À venir':
          message = 'Aucun événement à venir';
          iconData = Icons.event_available;
          buttonText = 'Voir tous les événements';
          break;
        case 'Passés':
          message = 'Aucun événement passé';
          iconData = Icons.history;
          buttonText = 'Voir tous les événements';
          break;
        case 'Aujourd\'hui':
          message = 'Aucun événement aujourd\'hui';
          iconData = Icons.today;
          buttonText = 'Voir tous les événements';
          break;
        case 'Mes événements':
          message = 'Vous n\'avez pas encore créé d\'événements';
          iconData = Icons.person_add;
          buttonText = 'Créer un événement';
          break;
        case 'Partenaires':
          message = 'Aucun événement partenaire disponible';
          iconData = Icons.star_border;
          buttonText = 'Voir tous les événements';
          break;
        default:
          message = 'Aucun événement trouvé';
          iconData = Icons.event_busy;
          buttonText = 'Créer un événement';
      }
    }
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(iconData, size: 80, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              if (_searchQuery.isNotEmpty) {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                });
              } else if (_selectedFilter != 'Tous') {
                setState(() {
                  _selectedFilter = 'Tous';
                  _animController.reset();
                  _animController.forward();
                });
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AddEvent()),
                );
              }
            },
            icon: Icon(
              _searchQuery.isNotEmpty ? Icons.clear : 
              _selectedFilter != 'Tous' ? Icons.filter_alt_off : Icons.add,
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
          SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.red[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {});
            },
            icon: Icon(Icons.refresh),
            label: Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

 void _viewEventDetails(String id) async {
  try {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final eventData = await _eventService.getEventById(id);
    
    if (context.mounted) {
      Navigator.of(context).pop();
    }

    if (eventData != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventDetailsPage(event: eventData),
        ),
      );
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cet événement n\'existe pas ou a été supprimé'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

  void _showDeleteConfirmationDialog(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer cet événement ? Cette action est irréversible.'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Annuler'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey[600],
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteEvent(id);
            },
            child: Text('Supprimer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteEvent(String id) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );

      await _eventService.deleteEvent(id);
      
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Événement supprimé avec succès'),
          backgroundColor: Colors.green,
        ),
      );
      
      setState(() {
        // Refresh the UI
        _animController.reset();
        _animController.forward();
      });
    } catch (e) {
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la suppression: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showEventOptions(String id, Map<String, dynamic> data) {
    final theme = Theme.of(context);
    final nom = data['nom'] ?? 'Sans nom';
    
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
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Options pour "$nom"',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.visibility, color: theme.colorScheme.primary),
              title: const Text('Voir les détails'),
              onTap: () {
                Navigator.pop(context);
                _viewEventDetails(id);
              },
            ),
            ListTile(
              leading: Icon(Icons.edit, color: theme.colorScheme.primary),
              title: const Text('Modifier l\'événement'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => EditEvent(eventId: id)));
              },
            ),
            ListTile(
              leading: Icon(Icons.share, color: theme.colorScheme.primary),
              title: const Text('Partager l\'événement'),
              onTap: () {
                Navigator.pop(context);
                _shareEvent(id, data);
              },
            ),
            ListTile(
              leading: Icon(Icons.content_copy, color: theme.colorScheme.primary),
              title: const Text('Dupliquer l\'événement'),
              onTap: () {
                Navigator.pop(context);
                _duplicateEvent(id);
              },
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title: const Text('Supprimer l\'événement', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmationDialog(id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareEvent(String id, Map<String, dynamic> data) async {
    try {
      final nom = data['nom'] ?? 'Événement';
      final lieu = data['lieuNom'] ?? 'Lieu inconnu';
      final ville = data['ville'] ?? '';
      final dateDebut = (data['dateDebut'] as Timestamp).toDate();
      
      final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
      final formattedDate = dateFormat.format(dateDebut);
      
      final message = 'Découvrez "$nom" à $lieu, $ville le $formattedDate. Plus d\'informations sur DJaye!';
      
      // Partagez le message ici avec la plateforme native
      // Ceci est un exemple simplifié, dans une application réelle nous utiliserions 
      // un plugin comme share_plus pour partager le contenu
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fonctionnalité de partage en cours de développement'),
          backgroundColor: Colors.orange,
        ),
      );
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du partage: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _duplicateEvent(String id) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );

      final eventData = await _eventService.getEventById(id);
      
      Navigator.of(context).pop();

      if (eventData != null) {
        // Créer une copie avec certaines modifications
        final duplicatedData = Map<String, dynamic>.from(eventData);
        
        // Modifier les champs nécessaires pour la duplication
        duplicatedData['nom'] = '${duplicatedData['nom']} (copie)';
        duplicatedData['createdAt'] = Timestamp.now();
        duplicatedData['updatedAt'] = Timestamp.now();
        
        // Rediriger vers le formulaire d'ajout avec les données pré-remplies
        //Navigator.push(
         // context,
        //  MaterialPageRoute(
        //    builder: (_) => AddEvent(prefillData: duplicatedData),
        //  ),
        //);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cet événement n\'existe pas ou a été supprimé'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la duplication: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Cette méthode permet d'exporter la liste d'événements au format CSV
  Future<void> _exportEvents() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );

      // Obtenir les événements selon le filtre actuel
      final querySnapshot = await _getEventsQuery().get();
      final events = querySnapshot.docs;
      
      // Formater les données pour l'exportation CSV
      final headers = [
        'Nom', 'Lieu', 'Ville', 'Catégorie', 'Date début', 
        'Date fin', 'Prix', 'État', 'Visibilité'
      ];
      
      final rows = events.map((doc) {
        final data = doc.data();
        final dateDebut = (data['dateDebut'] as Timestamp).toDate();
        final dateFin = (data['dateFin'] as Timestamp).toDate();
        
        return [
          data['nom'] ?? '',
          data['lieuNom'] ?? '',
          data['ville'] ?? '',
          data['categorieNom'] ?? '',
          DateFormat('dd/MM/yyyy HH:mm').format(dateDebut),
          DateFormat('dd/MM/yyyy HH:mm').format(dateFin),
          data['prixEntree']?.toString() ?? '0',
          data['etat'] ?? '',
          data['visibilite'] == true ? 'Visible' : 'Non visible',
        ];
      }).toList();
      
      // Dans une application réelle, nous utiliserions un plugin pour exporter le CSV
      // et permettre à l'utilisateur de le télécharger ou de le partager
      
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fonctionnalité d\'exportation en cours de développement'),
          backgroundColor: Colors.orange,
        ),
      );
      
    } catch (e) {
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'exportation: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Cette méthode pourrait être ajoutée à la barre d'actions de l'AppBar 
  // pour permettre aux utilisateurs d'exporter la liste d'événements
  Widget _buildExportButton() {
    return IconButton(
      icon: Icon(Icons.download, color: Theme.of(context).appBarTheme.foregroundColor),
      onPressed: _exportEvents,
      tooltip: 'Exporter les événements',
    );
  }
}