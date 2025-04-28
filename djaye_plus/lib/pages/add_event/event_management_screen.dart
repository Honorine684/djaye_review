import 'package:djaye_plus/pages/add_event/add_event.dart';
import 'package:djaye_plus/pages/add_event/edit_event.dart';
import 'package:djaye_plus/pages/add_event/event_details.dart'
    show EventDetailsPage;
import 'package:djaye_plus/ticket/list_ticket.dart';
import 'package:djaye_plus/ticket/ticket_form.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye_plus/pages/add_event/event_details.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class EventManagementScreen extends StatefulWidget {
  const EventManagementScreen({super.key});

  @override
  _EventManagementScreenState createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen>
    with SingleTickerProviderStateMixin {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  final List<String> _filterOptions = [
    'Tous',
    'À venir',
    'Passés',
    'Aujourd\'hui',
    'Mes événements',
    'Partenaires',
    'Sans partenaire'
  ];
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
    Query<Map<String, dynamic>> query =
        FirebaseFirestore.instance.collection('evenements');

    // Filtres temporels
    switch (_selectedFilter) {
      case 'À venir':
        query = query.where('dateDebut',
            isGreaterThan: Timestamp.fromDate(DateTime.now()));
        break;
      case 'Passés':
        query = query.where('dateFin',
            isLessThan: Timestamp.fromDate(DateTime.now()));
        break;
      case 'Aujourd\'hui':
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        final endOfDay =
            DateTime(today.year, today.month, today.day, 23, 59, 59);
        query = query
            .where('dateDebut',
                isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .where('dateDebut',
                isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
        break;
      case 'Mes événements':
        query = query.where('createdBy',
            isEqualTo: FirebaseAuth.instance.currentUser?.uid);
        break;
      case 'Partenaires':
        query = query
            .where('etat', isEqualTo: 'partenaire')
            .where('visibilite', isEqualTo: true);
        break;
      case 'Sans partenaire':
        query = query.where('etat', isEqualTo: 'admin');
        break;
    }

    query = query.orderBy('dateDebut', descending: false);

    return query;
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      isScrollControlled:
          true, // Ajout de cette propriété pour éviter l'overflow
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SingleChildScrollView(
        // Wrap avec SingleChildScrollView
        child: Container(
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
                leading: Icon(Icons.all_inclusive,
                    color: _selectedFilter == 'Tous'
                        ? Theme.of(context).colorScheme.primary
                        : null),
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
                leading: Icon(Icons.upcoming,
                    color: _selectedFilter == 'À venir'
                        ? Theme.of(context).colorScheme.primary
                        : null),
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
                leading: Icon(Icons.history,
                    color: _selectedFilter == 'Passés'
                        ? Theme.of(context).colorScheme.primary
                        : null),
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
                leading: Icon(Icons.today,
                    color: _selectedFilter == 'Aujourd\'hui'
                        ? Theme.of(context).colorScheme.primary
                        : null),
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
                leading: Icon(Icons.person,
                    color: _selectedFilter == 'Mes événements'
                        ? Theme.of(context).colorScheme.primary
                        : null),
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
                leading: Icon(Icons.star,
                    color: _selectedFilter == 'Partenaires'
                        ? Theme.of(context).colorScheme.primary
                        : null),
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
              ListTile(
                leading: Icon(Icons.admin_panel_settings,
                    color: _selectedFilter == 'Sans partenaire'
                        ? Theme.of(context).colorScheme.primary
                        : null),
                title: const Text('Sans partenaire'),
                selected: _selectedFilter == 'Sans partenaire',
                onTap: () {
                  setState(() {
                    _selectedFilter = 'Sans partenaire';
                    _animController.reset();
                    _animController.forward();
                  });
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📍 Gestion des évenements',
            style: TextStyle(
                color: theme.appBarTheme.foregroundColor, fontSize: 15)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list,
                color: theme.appBarTheme.foregroundColor),
            onPressed: _showFilterOptions,
          ),
          IconButton(
              icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
              onPressed: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (context) => const AddEvent()));
              }),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                      borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2),
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 0),
                    fillColor:
                        Theme.of(context).inputDecorationTheme.fillColor ??
                            theme.cardColor,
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

                      final dateDebut =
                          (data['dateDebut'] as Timestamp).toDate();
                      final dateFin = (data['dateFin'] as Timestamp).toDate();
                      final isUpcoming = dateDebut.isAfter(DateTime.now());
                      final isPast = dateFin.isBefore(DateTime.now());

                      // Corriger la condition pour les partenaires
                      final isPartner = data['etat'] == 'partenaire' &&
                          data['visibilite'] == true;

                      return _buildEventCard(
                          id, data, isUpcoming, isPast, isPartner);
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
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
        case 'Sans partenaire':
          iconData = Icons.admin_panel_settings;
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

  Widget _buildEventCard(String id, Map<String, dynamic> data, bool isUpcoming,
      bool isPast, bool isPartner) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    final nom = data['nom'] ?? 'Sans nom';
    final lieu = data['lieuNom'] ?? 'Lieu inconnu';
    final ville = data['ville'] ?? '';
    final categorie = data['categorieNom'] ?? 'Non catégorisé';
    final dateDebut = (data['dateDebut'] as Timestamp).toDate();
    final dateFin = (data['dateFin'] as Timestamp).toDate();
    final prix = data['prixEntree'] ?? 0.0;
    final image = data['photoCouverture'] ?? '';
    var disponibiliteTicket = data['disponibiliteTicket'] ?? 'non disponible';

    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final formattedDateDebut = dateFormat.format(dateDebut);
    final formattedDateFin = dateFormat.format(dateFin);

    Color statusColor;
    String statusText;

    if (isUpcoming) {
      statusColor = Colors.green;
      statusText = 'À venir';
    } else if (isPast) {
      statusColor = isDarkMode ? Colors.grey[600]! : Colors.grey;
      statusText = 'Terminé';
    } else {
      statusColor = Colors.orange;
      statusText = 'En cours';
    }

    return InkWell(
      onTap: () => _viewEventDetails(id),
      borderRadius: BorderRadius.circular(12),
      child: Card(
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
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            height: 150,
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            child: Center(
                              child: Icon(Icons.image_not_supported,
                                  size: 50,
                                  color: isDarkMode
                                      ? Colors.grey[700]
                                      : Colors.grey[400]),
                            ),
                          ),
                        )
                      : Container(
                          height: 150,
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: Center(
                            child: Icon(Icons.event,
                                size: 50,
                                color: isDarkMode
                                    ? Colors.grey[700]
                                    : Colors.grey[400]),
                          ),
                        ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.9),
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
                  if (isPartner)
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                  if (!isPartner)
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.7),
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
                            Icon(Icons.admin_panel_settings,
                                color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'Sans partenaire',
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
                      Icon(Icons.location_on,
                          size: 16,
                          color:
                              isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$lieu, $ville',
                          style: TextStyle(
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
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
                      Icon(Icons.calendar_today,
                          size: 16,
                          color:
                              isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Du $formattedDateDebut',
                          style: TextStyle(
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16,
                          color:
                              isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Au $formattedDateFin',
                          style: TextStyle(
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.monetization_on,
                          size: 16,
                          color:
                              isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                      SizedBox(width: 4),
                      Text(
                        prix > 0 ? '$prix FCFA' : 'Gratuit',
                        style: TextStyle(
                          color: prix > 0
                              ? (isDarkMode ? Colors.white : Colors.black87)
                              : Colors.green,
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
                        icon: Icon(
                          disponibiliteTicket == 'disponible'
                              ? Icons.confirmation_num_outlined
                              : Icons.add_circle_outline,
                          size: 15,
                          color: disponibiliteTicket == 'disponible'
                              ? Colors.green.shade700
                              : Theme.of(context).colorScheme.primary,
                        ),
                        label: Text(
                          disponibiliteTicket == 'disponible'
                              ? 'Voir tickets'
                              : 'Ajouter ticket',
                          style: TextStyle(
                            fontSize: 12,
                            color: disponibiliteTicket == 'disponible'
                                ? Colors.green.shade700
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: disponibiliteTicket == 'disponible'
                                ? Colors.green.shade300
                                : Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          backgroundColor: disponibiliteTicket == 'disponible'
                              ? Colors.green.shade50
                              : Colors.transparent,
                        ),
                        onPressed: () {
                          if (disponibiliteTicket == 'disponible') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    TicketsListScreen(eventId: id),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    CreateTicketScreen(eventId: id),
                              ),
                            );
                          }
                        },
                      ),
                      SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: Icon(Icons.edit, size: 20),
                        label: Text(''),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      EditEvent(eventId: id)));
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              Theme.of(context).colorScheme.primary,
                          side: BorderSide(
                              color: Theme.of(context).colorScheme.primary),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                      SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: Icon(Icons.delete, size: 20),
                        label: Text(''),
                        onPressed: () {
                          _showDeleteConfirmationDialog(id, nom);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red),
                          padding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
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
        case 'Sans partenaire':
          message = 'Aucun événement sans partenaire disponible';
          iconData = Icons.admin_panel_settings;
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
          Icon(
            iconData,
            size: 80,
            color: isDarkMode ? Colors.grey[700] : Colors.grey[300],
          ),
          SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(_searchQuery.isNotEmpty
                ? Icons.clear
                : _selectedFilter == 'Mes événements' ||
                        _selectedFilter == 'Tous'
                    ? Icons.add
                    : Icons.all_inclusive),
            label: Text(buttonText),
            onPressed: () {
              if (_searchQuery.isNotEmpty) {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                });
              } else if (_selectedFilter == 'Mes événements' ||
                  buttonText == 'Créer un événement') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (context) => const AddEvent()));
              } else {
                setState(() {
                  _selectedFilter = 'Tous';
                  _animController.reset();
                  _animController.forward();
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String errorMessage) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red[300],
          ),
          SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.red[400],
              ),
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(Icons.refresh),
            label: Text('Réessayer'),
            onPressed: () {
              setState(() {});
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _viewEventDetails(String eventId) async {
    try {
      DocumentSnapshot eventDoc = await FirebaseFirestore.instance
          .collection('evenements')
          .doc(eventId)
          .get();

      if (eventDoc.exists) {
        Map<String, dynamic> eventData =
            eventDoc.data() as Map<String, dynamic>;

        eventData['id'] = eventDoc.id;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailsPage(event: eventData),
          ),
        ).then((_) {
          if (mounted) {
            setState(() {
              _animController.reset();
              _animController.forward();
            });
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Événement non trouvé')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  void _showDeleteConfirmationDialog(String eventId, String nom) {
    User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      print("Aucun utilisateur connecté");
      return;
    }

    final parentContext = context;

    showDialog(
      context: parentContext,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: const Text(
            'Êtes-vous sûr de vouloir supprimer cet événement ? Cette action est irréversible.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();

                try {
                  await _eventService.deleteEvent(eventId);

                  await ActivityService().addActivity(
                    elementId: eventId,
                    elementName: nom,
                    actionType: 'delete',
                    elementType: 'evenement',
                    userId: currentUser.uid,
                  );

                  ScaffoldMessenger.of(parentContext).showSnackBar(
                    SnackBar(
                      content: Text('Événement supprimé avec succès'),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(parentContext).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Erreur lors de la suppression: ${e.toString()}'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              },
              child: const Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Theme.of(parentContext).dialogBackgroundColor,
          elevation: 10,
        );
      },
    );
  }
}
