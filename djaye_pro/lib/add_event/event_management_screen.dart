import 'package:djaye_pro/add_event/add_event.dart';
import 'package:djaye_pro/add_event/edit_event.dart';
import 'package:djaye_pro/add_event/event_details.dart';
import 'package:djaye_pro/ticket/list_ticket.dart';
import 'package:djaye_pro/ticket/ticket_form.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart'; // Ajouté pour utiliser Provider
import 'package:djaye_pro/theme_provider.dart'; // Ajustez le chemin d'importation selon votre structure

class EventManagementScreen extends StatefulWidget {
  const EventManagementScreen({super.key});

  @override
  _EventManagementScreenState createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  final List<String> _filterOptions = [
    'Tous',
    'À venir',
    'Passés',
    'Aujourd\'hui'
  ];
  final EventService _eventService = EventService();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Query<Map<String, dynamic>> _getEventsQuery() {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('evenements')
        .where('partenaireId', isEqualTo: userId);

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
    }

    return query.orderBy('dateDebut');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Vous pouvez également accéder directement au ThemeProvider si nécessaire
    // final themeProvider = Provider.of<ThemeProvider>(context);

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
            onPressed: () {},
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
            color: theme.cardTheme.color, // Utilisez la couleur de carte du thème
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
                      borderSide: BorderSide(color: theme.colorScheme.outline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: theme.colorScheme.outline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 2),
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 0),
                    fillColor: theme.inputDecorationTheme.fillColor,
                    filled: true,
                  ),
                ),
                SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filterOptions.map((filter) {
                      final isSelected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedFilter = filter;
                              });
                            }
                          },
                          backgroundColor: theme.colorScheme.surfaceVariant,
                          selectedColor: theme.colorScheme.primary.withOpacity(0.2),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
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
                  return Center(
                    child: CircularProgressIndicator(
                      color: theme.colorScheme.primary,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erreur: ${snapshot.error}',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  );
                }

                final events = snapshot.data?.docs ?? [];

                final filteredEvents = events.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (_searchQuery.isEmpty) return true;

                  final nom = data['nom'] ?? '';
                  final description = data['description'] ?? '';
                  final lieuNom = data['lieuNom'] ?? '';
                  final ville = data['ville'] ?? '';

                  return nom
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      description
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      lieuNom
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      ville.toLowerCase().contains(_searchQuery.toLowerCase());
                }).toList();

                if (filteredEvents.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_busy,
                          size: 80, 
                          color: theme.colorScheme.onBackground.withOpacity(0.4),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Aucun événement trouvé',
                          style: TextStyle(
                            fontSize: 18,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => AddEvent()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                          ),
                          child: Text('Créer un événement'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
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

                    return _buildEventCard(id, data, isUpcoming, isPast);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(
      String id, Map<String, dynamic> data, bool isUpcoming, bool isPast) {
    final theme = Theme.of(context);
    
    final nom = data['nom'] ?? 'Sans nom';
    final lieu = data['lieuNom'] ?? 'Lieu inconnu';
    final ville = data['ville'] ?? '';
    final categorie = data['categorieNom'] ?? 'Non catégorisé';
    final dateDebut = (data['dateDebut'] as Timestamp).toDate();
    final dateFin = (data['dateFin'] as Timestamp).toDate();
    final prix = data['prixEntree'] ?? 0.0;
    final image = data['photoCouverture'] ?? '';
    final disponibiliteTicket = data['disponibiliteTicket'] ?? 'non disponible';

    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final formattedDateDebut = dateFormat.format(dateDebut);
    final formattedDateFin = dateFormat.format(dateFin);

    // Définir les couleurs de statut qui fonctionnent bien en mode sombre et clair
    Color statusColor;
    String statusText;

    if (isUpcoming) {
      statusColor = Colors.green.shade600;
      statusText = 'À venir';
    } else if (isPast) {
      statusColor = theme.brightness == Brightness.dark 
          ? Colors.grey.shade600 
          : Colors.grey.shade700;
      statusText = 'Terminé';
    } else {
      statusColor = Colors.orange.shade700;
      statusText = 'En cours';
    }

    return GestureDetector(
      onTap: () => _viewEventDetails(id),
      child: Card(
        margin: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        color: theme.cardTheme.color,
        elevation: theme.cardTheme.elevation ?? 2,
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
                            color: theme.colorScheme.surfaceVariant,
                            child: Center(
                              child: Icon(Icons.image_not_supported,
                                  size: 50, 
                                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6)),
                            ),
                          ),
                        )
                      : Container(
                          height: 150,
                          color: theme.colorScheme.surfaceVariant,
                          child: Center(
                            child: Icon(Icons.event,
                                size: 50, 
                                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6)),
                          ),
                        ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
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
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        categorie,
                        style: TextStyle(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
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
                      color: theme.colorScheme.onSurface,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on, 
                          size: 16, 
                          color: theme.colorScheme.onSurface.withOpacity(0.6)),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$lieu, $ville',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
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
                          color: theme.colorScheme.onSurface.withOpacity(0.6)),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Du $formattedDateDebut',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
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
                          color: theme.colorScheme.onSurface.withOpacity(0.6)),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Au $formattedDateFin',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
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
                          color: theme.colorScheme.onSurface.withOpacity(0.6)),
                      SizedBox(width: 4),
                      Text(
                        prix > 0 ? '$prix FCFA' : 'Gratuit',
                        style: TextStyle(
                          color: prix > 0 
                              ? theme.colorScheme.onSurface 
                              : Colors.green.shade600,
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
                      IconButton(
                        icon: Icon(
                          Icons.edit, 
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context)=> EditEvent(eventId: id,)));
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete, 
                          size: 16,
                          color: theme.colorScheme.error,
                        ),
                        onPressed: () {
                          _showDeleteConfirmationDialog(id);
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          disponibiliteTicket == 'disponible'
                              ? Icons.confirmation_num
                              : Icons.add_circle_outline,
                          size: 16,
                          color: disponibiliteTicket == 'disponible'
                              ? Colors.green.shade600
                              : theme.colorScheme.primary,
                        ),
                        tooltip: disponibiliteTicket == 'disponible'
                            ? 'Voir les tickets'
                            : 'Créer un ticket',
                        onPressed: () {
                          if (disponibiliteTicket == 'disponible') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TicketsListScreen(eventId: id),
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
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _viewEventDetails(String id) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );

      final eventData = await EventService().getEventById(id);

      Navigator.of(context).pop();

      if (eventData != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailsPage(event: eventData,),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ce évenement n\'existe pas ou a été supprimé'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _showDeleteConfirmationDialog(String eventId) async {
    final theme = Theme.of(context);
    
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: theme.dialogTheme.backgroundColor,
          title: Text(
            'Confirmer la suppression',
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
          content: Text(
            'Êtes-vous sûr de vouloir supprimer cet événement ? Cette action est irréversible.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Annuler',
                style: TextStyle(color: theme.colorScheme.primary),
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(
                'Supprimer',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onPressed: () async {
                try {
                  await _eventService.deleteEvent(eventId);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Événement supprimé avec succès'),
                      backgroundColor: Colors.green.shade600,
                    ),
                  );
                } catch (e) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la suppression: $e'),
                      backgroundColor: theme.colorScheme.error,
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }
}