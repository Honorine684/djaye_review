import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';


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
    setState(() {
      _isLoading = true;
    });
    
    try {
      await Future.wait([
        _loadPlaces(),
        _loadEvents(),
      ]);
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
Future<void> _loadPlaces() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('lieux')
        .where('partenaireId', isEqualTo: user.uid)
        .get();

    final places = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'name': data['nom'] ?? 'Sans nom',
        'type': data['categorieNom'] ?? 'Autre',
        'rating': data['Commission'] ?? 0.0,
        'imageUrl': data['photoCouverture'] ?? 'https://via.placeholder.com/150',
      };
    }).toList();

    setState(() {
      _myPlaces = places;
    });
  } catch (e) {
    print('Erreur lors du chargement des lieux: $e');
    setState(() {
      _myPlaces = [
        {'name': 'Plage de Fidjrossè', 'type': 'Plage', 'rating': 4.5, 'imageUrl': 'https://via.placeholder.com/150'},
        {'name': 'Jardin des Plantes', 'type': 'Parc', 'rating': 4.2, 'imageUrl': 'https://via.placeholder.com/150'},
      ];
    });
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
      );

      eventsMap.putIfAbsent(normalizedDate, () => []).add(event);
    }

    setState(() {
      _events = eventsMap;
    });
  } catch (e) {
    print('Erreur lors du chargement des événements: $e');

    final defaultEvents = {
      DateTime(DateTime.now().year, DateTime.now().month, 15): [
        Event(id: '1', title: 'Festival Vodoun', location: 'Ouidah', color: Colors.purple),
      ],
      DateTime(DateTime.now().year, DateTime.now().month, 20): [
        Event(id: '2', title: 'Concert live', location: 'Cotonou', color: Colors.blue),
      ],
    };

    setState(() {
      _events = defaultEvents;
    });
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
            tooltip: 'Actualiser',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.place), text: 'Mes Lieux'),
            Tab(icon: Icon(Icons.event), text: 'Mes Événements'),
          ],
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabController,
            children: [
              _buildPlacesTab(),
              
              _buildEventsTab(),
            ],
          ),
    );
  }

  Widget _buildPlacesTab() {
    if (_myPlaces.isEmpty) {
      return const Center(child: Text('Aucun lieu enregistré'));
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
        itemBuilder: (context, index) {
          return PlaceCard(
            place: _myPlaces[index],
            onTap: () => _showPlaceDetails(_myPlaces[index]),
          );
        },
      ),
    );
  }

Widget _buildEventsTab() {
  return Column(
    children: [
      Expanded(
        child: TableCalendar(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: DateTime.now(),
          eventLoader: (day) {
            final normalizedDay = DateTime(day.year, day.month, day.day);
            return _events[normalizedDay] ?? [];
          },
          calendarStyle: const CalendarStyle(
            markersAlignment: Alignment.bottomCenter,
            markerDecoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
            ),
          ),
          selectedDayPredicate: (day) {
            final normalizedDay = DateTime(day.year, day.month, day.day);
            return _events.containsKey(normalizedDay);
          },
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
  final Map<String, Color> legendMap = {};

  _events.forEach((date, events) {
    for (var event in events) {
      legendMap[event.title] = event.color;
    }
  });

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.grey[200],
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Légende', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final entry in legendMap.entries)
              _buildLegendItem(entry.value, entry.key),
          ],
        ),
      ],
    ),
  );
}

Widget _buildLegendItem(Color color, String text) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 4),
      Text(text),
    ],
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
                    place['photoCouverture'] ?? 'https://via.placeholder.com/300',
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  place['nom'] ?? 'Sans nom',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Chip(
                      label: Text(place['categorieNom'] ?? 'Autre'),
                      backgroundColor: Colors.blue.shade100,
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        const SizedBox(width: 4),
                        Text((place['rating'] ?? 0.0).toString()),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (place['description'] != null)
                  Text(place['description']),
                const SizedBox(height: 24),
                
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  void _showEventsForDay(DateTime day) {
    final events = _events[day] ?? [];
    final dateFormatter = DateFormat('dd MMMM yyyy');
    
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
                'Événements du ${dateFormatter.format(day)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: events.length,
                itemBuilder: (context, index) {
                  final event = events[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: event.color,
                      child: const Icon(Icons.event, color: Colors.white),
                    ),
                    title: Text(event.title),
                    subtitle: Text(event.location),
                    
                  );
                },
              ),
            ),
          ],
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
      child: Card(
        elevation: 4,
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
                  color: Colors.blueGrey,
                  image: DecorationImage(
                    image: NetworkImage(place['imageUrl'] ?? 'https://via.placeholder.com/150'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place['name'] ?? 'Sans nom',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    place['type'] ?? 'Autre',
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text((place['rating'] ?? 0.0).toString()),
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

  Event({
    required this.id,
    required this.title,
    required this.location,
    required this.color,
  });

  @override
  String toString() => title;
}