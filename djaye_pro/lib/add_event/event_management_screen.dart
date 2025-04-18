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

    return Scaffold(
      backgroundColor: Colors.grey[100],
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
            color: Colors.white,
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
                    fillColor: Colors.grey[50],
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
                          backgroundColor: Colors.grey[200],
                          selectedColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.2),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Colors.black87,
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
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Erreur: ${snapshot.error}'));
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
                        Icon(Icons.event_busy,
                            size: 80, color: Colors.grey[400]),
                        SizedBox(height: 16),
                        Text(
                          'Aucun événement trouvé',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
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
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor: Colors.white,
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
                          color: Colors.grey[300],
                          child: Center(
                            child: Icon(Icons.image_not_supported,
                                size: 50, color: Colors.grey[400]),
                          ),
                        ),
                      )
                    : Container(
                        height: 150,
                        color: Colors.grey[300],
                        child: Center(
                          child: Icon(Icons.event,
                              size: 50, color: Colors.grey[400]),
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
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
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
                    Icon(Icons.calendar_today,
                        size: 16, color: Colors.grey[600]),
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
                    Icon(Icons.calendar_today,
                        size: 16, color: Colors.grey[600]),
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
                    Icon(Icons.monetization_on,
                        size: 16, color: Colors.grey[600]),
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
                    IconButton(
                      icon: Icon(Icons.visibility, size: 16),
                      onPressed: () {
                        
                           _viewEventDetails(id);
                        
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.edit, size: 16),
                      onPressed: () {
                       Navigator.push(context, MaterialPageRoute(builder: (context)=> EditEvent(eventId: id,)));
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.delete, size: 16),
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
                            ? Colors.green
                            : Theme.of(context).colorScheme.primary,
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
    );
  }

  void _viewEventDetails(String id) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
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
          const SnackBar(
            content: Text('Ce évenement n\'existe pas ou a été supprimé'),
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

  Future<void> _showDeleteConfirmationDialog(String eventId) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Confirmer la suppression'),
          content: Text(
              'Êtes-vous sûr de vouloir supprimer cet événement ? Cette action est irréversible.'),
          actions: <Widget>[
            TextButton(
              child: Text('Annuler'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
              onPressed: () async {
                try {
                  await _eventService.deleteEvent(eventId);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Événement supprimé avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la suppression: $e'),
                      backgroundColor: Colors.red,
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
