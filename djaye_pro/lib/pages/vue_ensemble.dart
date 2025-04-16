import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class UserContentPage extends StatefulWidget {
  const UserContentPage({super.key});

  @override
  _UserContentPageState createState() => _UserContentPageState();
}

class _UserContentPageState extends State<UserContentPage> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // Données exemple - à remplacer par vos données réelles
  final List<Map<String, dynamic>> _myPlaces = [
    {'name': 'Plage de Fidjrossè', 'type': 'Plage', 'rating': 4.5},
    {'name': 'Jardin des Plantes', 'type': 'Parc', 'rating': 4.2},
  ];
  
  final Map<DateTime, List<Event>> _events = {
    DateTime(2023, 6, 15): [
      Event('Festival Vodoun', 'Ouidah', Colors.purple),
    ],
    DateTime(2023, 6, 20): [
      Event('Concert live', 'Cotonou', Colors.blue),
    ],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mes Contenus'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.place), text: 'Mes Lieux'),
            Tab(icon: Icon(Icons.event), text: 'Mes Événements'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Onglet Mes Lieux
          _buildPlacesTab(),
          
          // Onglet Mes Événements
          _buildEventsTab(),
        ],
      ),
    );
  }

  Widget _buildPlacesTab() {
    return GridView.builder(
      padding: EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: _myPlaces.length,
      itemBuilder: (context, index) {
        return PlaceCard(place: _myPlaces[index]);
      },
    );
  }

  Widget _buildEventsTab() {
    return Column(
      children: [
        // Calendrier
        Expanded(
          child: TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: DateTime.now(),
            eventLoader: (day) {
              return _events[DateTime(day.year, day.month, day.day)] ?? [];
            },
            calendarStyle: CalendarStyle(
              markersAlignment: Alignment.bottomCenter,
              markerDecoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        
        // Légende
        _buildLegend(),
      ],
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Légende', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildLegendItem(Colors.purple, 'Culturel'),
              _buildLegendItem(Colors.blue, 'Musique'),
              _buildLegendItem(Colors.green, 'Nature'),
              _buildLegendItem(Colors.orange, 'Sport'),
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
        SizedBox(width: 4),
        Text(text),
      ],
    );
  }
}

class PlaceCard extends StatelessWidget {
  final Map<String, dynamic> place;

  const PlaceCard({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image du lieu (remplacer par une vraie image)
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                color: Colors.blueGrey,
                image: DecorationImage(
                  image: NetworkImage('https://via.placeholder.com/150'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place['name'],
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  place['type'],
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 16),
                    SizedBox(width: 4),
                    Text(place['rating'].toString()),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Event {
  final String title;
  final String location;
  final Color color;

  Event(this.title, this.location, this.color);

  @override
  String toString() => title;
}