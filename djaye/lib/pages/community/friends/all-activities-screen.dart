import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AllActivitiesScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const AllActivitiesScreen({
    Key? key,
    required this.userId,
    required this.userName,
  }) : super(key: key);

  @override
  _AllActivitiesScreenState createState() => _AllActivitiesScreenState();
}

class _AllActivitiesScreenState extends State<AllActivitiesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<Map<String, dynamic>> _activities = [];
  bool _isLoading = true;
  bool _hasMoreData = true;
  DocumentSnapshot? _lastDocument;
  final int _pageSize = 15;
  String _selectedFilter = 'Tout';
  
  final List<String> _filters = [
    'Tout',
    'Lieux',
    'Événements',
    'Avis',
    'Parcours',
  ];

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _activities = [];
        _lastDocument = null;
        _hasMoreData = true;
        _isLoading = true;
      });
    } else if (_isLoading) {
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      
      Query query = _firestore
          .collection('user_activities')
          .where('userId', isEqualTo: widget.userId)
          .where('visible', isEqualTo: true)
          .orderBy('timestamp', descending: true);
      
      
      if (_selectedFilter == 'Lieux') {
        query = query.where('type', isEqualTo: 'visit');
      } else if (_selectedFilter == 'Événements') {
        query = query.where('type', isEqualTo: 'attendance');
      } else if (_selectedFilter == 'Avis') {
        query = query.where('type', whereIn: ['review_place', 'review_event']);
      } else if (_selectedFilter == 'Parcours') {
        query = query.where('type', isEqualTo: 'parcours');
      }
      
      
      if (_lastDocument != null) {
        query = query.startAfterDocument(_lastDocument!);
      }
      
      
      final snapshot = await query.limit(_pageSize).get();
      
      
      if (snapshot.docs.length < _pageSize) {
        _hasMoreData = false;
      }
      
      
      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;
      }
      
      List<Map<String, dynamic>> newActivities = [];
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final Timestamp timestamp = data['timestamp'] ?? Timestamp.now();
        final String type = data['type'] ?? '';
        
        
        String title = '';
        IconData icon = Icons.event_note;
        Color color = Colors.blue;
        
        if (type == 'visit') {
          title = 'A visité ${data['placeName'] ?? 'un lieu'}';
          icon = Icons.place;
          color = Colors.blue;
        } else if (type == 'attendance') {
          title = 'A participé à ${data['eventName'] ?? 'un événement'}';
          icon = Icons.event;
          color = Colors.purple;
        } else if (type == 'review_place') {
          title = 'A noté ${data['placeName'] ?? 'un lieu'}';
          icon = Icons.star;
          color = Colors.amber;
        } else if (type == 'review_event') {
          title = 'A noté ${data['eventName'] ?? 'un événement'}';
          icon = Icons.star_border;
          color = Colors.amber;
        } else if (type == 'parcours') {
          title = 'A effectué un parcours: ${data['parcoursName'] ?? 'parcours'}';
          icon = Icons.map;
          color = Theme.of(context).colorScheme.secondary;
        }
        
        newActivities.add({
          'id': doc.id,
          'title': title,
          'type': type,
          'timestamp': timestamp,
          'formattedDate': _formatDate(timestamp),
          'time': _formatTime(timestamp),
          'icon': icon,
          'color': color,
          'data': data,
        });
      }
      
      setState(() {
        if (refresh) {
          _activities = newActivities;
        } else {
          _activities.addAll(newActivities);
        }
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des activités: $e');
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement des activités'))
      );
    }
  }
  
  String _formatDate(Timestamp timestamp) {
    final date = timestamp.toDate();
    return DateFormat('dd MMMM yyyy', 'fr_FR').format(date);
  }
  
  String _formatTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    return DateFormat('HH:mm', 'fr_FR').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Activités de ${widget.userName}'),
        elevation: 0,
      ),
      body: Column(
        children: [
          
          Container(
            height: 50,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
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
                        _loadActivities(refresh: true);
                      }
                    },
                    backgroundColor: Colors.grey[200],
                    selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    labelStyle: TextStyle(
                      color: isSelected 
                          ? Theme.of(context).colorScheme.primary
                          : Colors.black87,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),
          
          
          Expanded(
            child: _isLoading && _activities.isEmpty
                ? Center(child: CircularProgressIndicator())
                : _activities.isEmpty
                    ? _buildEmptyState()
                    : _buildActivitiesList(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.hourglass_empty,
            size: 64,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Aucune activité trouvée',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            _selectedFilter != 'Tout'
                ? 'Essayez de changer de filtre'
                : 'Les activités apparaîtront ici',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Widget _buildActivitiesList() {
    return RefreshIndicator(
      onRefresh: () => _loadActivities(refresh: true),
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: _activities.length + (_hasMoreData ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _activities.length) {
            return _buildLoadMoreButton();
          }
          
          final activity = _activities[index];
          final bool isFirstOfDate = index == 0 || 
              activity['formattedDate'] != _activities[index - 1]['formattedDate'];
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isFirstOfDate) ...[
                if (index > 0) SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    activity['formattedDate'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                SizedBox(height: 8),
              ],
              
              _buildActivityItem(activity),
            ],
          );
        },
      ),
    );
  }
  
  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 0,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: activity['color'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              activity['icon'],
              color: activity['color'],
              size: 24,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['title'],
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  activity['time'],
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                
                
                if (activity['type'] == 'review_place' || activity['type'] == 'review_event') ...[
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 16),
                      SizedBox(width: 4),
                      Text(
                        '${activity['data']['rating'] ?? '?'}/5',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (activity['data']['comment'] != null) ...[
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '"${activity['data']['comment']}"',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                
                if (activity['type'] == 'parcours' && activity['data']['etapes'] != null) ...[
                  SizedBox(height: 8),
                  Text(
                    '${(activity['data']['etapes'] as List).length} étapes',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildLoadMoreButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Center(
        child: _isLoading
            ? CircularProgressIndicator()
            : ElevatedButton(
                onPressed: _hasMoreData ? () => _loadActivities() : null,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: Text(_hasMoreData 
                  ? 'Charger plus d\'activités' 
                  : 'Fin des activités'),
              ),
      ),
    );
  }
}