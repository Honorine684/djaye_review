import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

class UserContentPage extends StatefulWidget {
  const UserContentPage({super.key});

  @override
  _UserContentPageState createState() => _UserContentPageState();
}

class _UserContentPageState extends State<UserContentPage> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _myPlaces = [];
  Map<DateTime, List<Event>> _events = {};
  bool _isLoading = true;
  double _partnerAverageRating = 0.0;
  int _totalRatingsCount = 0;

  final List<Color> _eventColors = [
    Colors.purple,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.red,
    Colors.teal,
    Colors.pink,
    Colors.amber,
    Colors.indigo,
    Colors.cyan,
  ];
  
  Color _getRandomColor() {
    final random = Random();
    return _eventColors[random.nextInt(_eventColors.length)];
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      await Future.wait([
        _loadPlaces(),
        _loadEvents(),
        _loadPartnerRating(),
      ]);
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _loadPartnerRating() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Calcul de la moyenne pour les lieux
    final placesSnapshot = await FirebaseFirestore.instance
        .collection('lieux')
        .where('partenaireId', isEqualTo: user.uid)
        .get();

    // Calcul de la moyenne pour les événements
    final eventsSnapshot = await FirebaseFirestore.instance
        .collection('evenements')
        .where('partenaireId', isEqualTo: user.uid)
        .get();

    double totalRating = 0;
    int totalItems = 0;

    for (var doc in placesSnapshot.docs) {
      final data = doc.data();
      if (data['averageRating'] != null) {
        totalRating += data['averageRating'];
        totalItems++;
      }
    }

    for (var doc in eventsSnapshot.docs) {
      final data = doc.data();
      if (data['averageRating'] != null) {
        totalRating += data['averageRating'];
        totalItems++;
      }
    }

    setState(() {
      _partnerAverageRating = totalItems > 0 ? totalRating / totalItems : 0.0;
      _totalRatingsCount = totalItems;
    });
  }

  Future<void> _loadPlaces() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .where('partenaireId', isEqualTo: user.uid)
          .get();

      setState(() {
        _myPlaces = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'name': data['nom'] ?? 'Sans nom',
            'type': data['categorieNom'] ?? 'Autre',
            'rating': data['averageRating'] ?? 0.0,
            'ratingsCount': data['totalReviews'] ?? 0,
            'imageUrl': data['photoCouverture'] ?? 'https://via.placeholder.com/150',
            'description': data['description'] ?? '',
            'fullData': data,
          };
        }).toList();
      });
    } catch (e) {
      print('Erreur lors du chargement des lieux: $e');
    }
  }
  
  Future<void> _loadEvents() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('evenements')
          .where('partenaireId', isEqualTo: user.uid)
          .get();

      final Map<DateTime, List<Event>> eventsMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final eventDate = (data['dateDebut'] as Timestamp).toDate();
        final normalizedDate = DateTime(eventDate.year, eventDate.month, eventDate.day);

        final event = Event(
          id: doc.id,
          title: data['nom'] ?? 'Sans titre',
          location: data['lieuNom'] ?? data['adresse'] ?? 'Non spécifié',
          color: _getRandomColor(),
          rating: data['averageRating'] ?? 0.0,
          ratingsCount: data['totalReviews'] ?? 0,
          fullData: data,
        );

        eventsMap.putIfAbsent(normalizedDate, () => []).add(event);
      }

      setState(() => _events = eventsMap);
    } catch (e) {
      print('Erreur lors du chargement des événements: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Contenus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.place), text: 'Lieux'),
            Tab(icon: Icon(Icons.event), text: 'Événements'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Section statistiques (affichée en permanence)
          _buildPartnerStatsCard(),
          
          // Contenu des onglets
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPlacesTab(),
                _buildEventsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerStatsCard() {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Votre Performance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem(
                  'Lieux',
                  _myPlaces.length.toString(),
                  Icons.place,
                  Colors.blue,
                ),
                _buildStatItem(
                  'Événements',
                  _events.values.fold<int>(0, (sum, events) => sum + events.length).toString(),
                  Icons.event,
                  Colors.purple,
                ),
                _buildRatingStatItem(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildRatingStatItem() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.amber.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.star, color: Colors.amber),
        ),
        const SizedBox(height: 4),
        Text(
          _partnerAverageRating.toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '${_totalRatingsCount} avis',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildPlacesTab() {
    if (_myPlaces.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.place, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Aucun lieu enregistré',
              style: TextStyle(fontSize: 18),
            ),
            TextButton(
              onPressed: () {},
              child: const Text('Ajouter un lieu'),
            ),
          ],
        ),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadPlaces,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.8,
        ),
        itemCount: _myPlaces.length,
        itemBuilder: (context, index) => PlaceCard(
          place: _myPlaces[index],
          onTap: () => _showPlaceDetails(_myPlaces[index]),
        ),
      ),
    );
  }

  Widget _buildEventsTab() {
    return Column(
      children: [
        Expanded(
          child: TableCalendar(
            firstDay: DateTime.now().subtract(const Duration(days: 365)),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: DateTime.now(),
            eventLoader: (day) {
              final normalizedDay = DateTime(day.year, day.month, day.day);
              return _events[normalizedDay] ?? [];
            },
            calendarStyle: CalendarStyle(
              markersAlignment: Alignment.bottomCenter,
              markerDecoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              leftChevronIcon: const Icon(Icons.chevron_left),
              rightChevronIcon: const Icon(Icons.chevron_right),
            ),
            onDaySelected: (selectedDay, focusedDay) {
              final normalizedDay = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
              if (_events.containsKey(normalizedDay)) {
                _showEventsForDay(normalizedDay);
              }
            },
          ),
        ),
        _buildLegend(),
      ],
    );
  }

  Widget _buildLegend() {
    final uniqueEvents = <Event>{};
    _events.forEach((date, events) {
      uniqueEvents.addAll(events);
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Légende des Événements',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: uniqueEvents
                .map((event) => _buildLegendItem(event.color, event.title))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }
  
  void _showPlaceDetails(Map<String, dynamic> place) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    place['imageUrl'],
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: const Icon(Icons.place, size: 50),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  place['name'],
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Chip(
                      label: Text(place['type']),
                      backgroundColor: Colors.blue.shade100,
                    ),
                    const SizedBox(width: 8),
                    _buildRatingDisplay(place['rating'], place['ratingsCount']),
                  ],
                ),
                const SizedBox(height: 16),
                if (place['description'] != null && place['description'].isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(place['description']),
                      const SizedBox(height: 16),
                    ],
                  ),
                ElevatedButton(
                  onPressed: () {
                    // Ajouter la navigation vers la page de détails complète
                  },
                  child: const Text('Voir les détails complets'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildRatingDisplay(double rating, int ratingsCount) {
    return Row(
      children: [
        RatingBarIndicator(
          rating: rating,
          itemBuilder: (context, index) => const Icon(
            Icons.star,
            color: Colors.amber,
          ),
          itemCount: 5,
          itemSize: 20,
          unratedColor: Colors.amber.withAlpha(50),
        ),
        const SizedBox(width: 4),
        Text(
          '($ratingsCount)',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
  
  void _showEventsForDay(DateTime day) {
    final events = _events[day] ?? [];
    final dateFormatter = DateFormat('EEEE d MMMM yyyy', 'fr_FR');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.8,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                dateFormatter.format(day),
                style: const TextStyle(
                  fontSize: 18, 
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: events.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.event_busy, size: 50, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            'Aucun événement ce jour',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: events.length,
                      itemBuilder: (context, index) {
                        final event = events[index];
                        return _buildEventItem(event);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventItem(Event event) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // Navigation vers les détails de l'événement
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 60,
                decoration: BoxDecoration(
                  color: event.color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.location,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    _buildRatingDisplay(event.rating, event.ratingsCount),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class PlaceCard extends StatelessWidget {
  final Map<String, dynamic> place;
  final VoidCallback? onTap;

  const PlaceCard({
    super.key, 
    required this.place,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  color: Colors.grey[200],
                  image: place['imageUrl'] != null
                      ? DecorationImage(
                          image: NetworkImage(place['imageUrl']),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: place['imageUrl'] == null
                    ? const Center(child: Icon(Icons.place, size: 50, color: Colors.grey))
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place['name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    place['type'],
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      RatingBarIndicator(
                        rating: place['rating'],
                        itemBuilder: (context, index) => const Icon(
                          Icons.star,
                          color: Colors.amber,
                          size: 16,
                        ),
                        itemCount: 5,
                        itemSize: 16,
                        unratedColor: Colors.amber.withAlpha(50),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${place['ratingsCount']})',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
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
}

class Event {
  final String id;
  final String title;
  final String location;
  final Color color;
  final double rating;
  final int ratingsCount;
  final Map<String, dynamic> fullData;

  Event({
    required this.id,
    required this.title,
    required this.location,
    required this.color,
    this.rating = 0.0,
    this.ratingsCount = 0,
    required this.fullData,
  });

  @override
  String toString() => title;
}