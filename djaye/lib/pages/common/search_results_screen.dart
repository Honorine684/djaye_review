import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/pages/detail/place/place_detail_screen.dart';
import 'package:djaye/pages/detail/event/page_detail_evenement.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SearchResultsScreen extends StatefulWidget {
  final String query;

  const SearchResultsScreen({
    Key? key,
    required this.query,
  }) : super(key: key);

  @override
  _SearchResultsScreenState createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  TextEditingController _searchController = TextEditingController();
  
  
  List<Map<String, dynamic>> _placesResults = [];
  List<Map<String, dynamic>> _eventsResults = [];
  
  
  bool _isLoadingPlaces = false;
  bool _isLoadingEvents = false;
  bool _loadedPlaces = false;
  bool _loadedEvents = false;
  
  
  final PlaceService _placeService = PlaceService();
  final EventService _eventService = EventService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.text = widget.query;
    _performSearch();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) return;

    
    _searchPlaces(query);
    
    
    _searchEvents(query);
  }

  Future<void> _searchPlaces(String query) async {
    setState(() {
      _isLoadingPlaces = true;
      _loadedPlaces = false;
    });

    try {
      
      final QuerySnapshot nameResults = await FirebaseFirestore.instance
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .get();

      
      final List<Map<String, dynamic>> results = nameResults.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              'id': doc.id,
              'name': data['nom'] ?? 'Sans nom',
              'category': data['categorieNom'] ?? 'Lieu',
              'rating': (data['rating'] ?? 0).toDouble(),
              'price': data['prixEntree'] != null
                  ? '${data['prixEntree']} FCFA'
                  : 'Gratuit',
              'priceValue': data['prixEntree'] ?? 0,
              'distance': '-- km',
              'image': data['photoCouverture'] ?? '',
              'address': data['adresse'] ?? '',
              'description': data['description'] ?? '',
            };
          })
          .where((place) {
            final String name = place['name'].toString().toLowerCase();
            final String category = place['category'].toString().toLowerCase();
            final String address = place['address'].toString().toLowerCase();
            final String description = place['description'].toString().toLowerCase();
            
            return name.contains(query) || 
                   category.contains(query) || 
                   address.contains(query) || 
                   description.contains(query);
          })
          .toList();

      setState(() {
        _placesResults = results;
        _isLoadingPlaces = false;
        _loadedPlaces = true;
      });
    } catch (e) {
      print('Erreur lors de la recherche des lieux: $e');
      setState(() {
        _isLoadingPlaces = false;
        _loadedPlaces = true;
      });
    }
  }

  Future<void> _searchEvents(String query) async {
    setState(() {
      _isLoadingEvents = true;
      _loadedEvents = false;
    });

    try {
      
      final QuerySnapshot eventResults = await FirebaseFirestore.instance
          .collection('evenements')
          .where('visibilite', isEqualTo: true)
          .get();

      
      final List<Map<String, dynamic>> results = eventResults.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            
            String formattedDate = 'Date à venir';
            if (data['dateDebut'] != null) {
              final dateDebut = (data['dateDebut'] as Timestamp).toDate();
              formattedDate = '${dateDebut.day}/${dateDebut.month}/${dateDebut.year}';
            }
            
            return {
              'id': doc.id,
              'name': data['nom'] ?? 'Sans nom',
              'category': data['categorieNom'] ?? 'Événement',
              'price': data['prixEntree'] != null
                  ? '${data['prixEntree']} FCFA'
                  : 'Gratuit',
              'date': formattedDate,
              'image': data['photoCouverture'] ?? '',
              'description': data['description'] ?? '',
              'location': data['lieuNom'] ?? '',
              'address': data['adresse'] ?? '',
            };
          })
          .where((event) {
            final String name = event['name'].toString().toLowerCase();
            final String category = event['category'].toString().toLowerCase();
            final String description = event['description'].toString().toLowerCase();
            final String location = event['location'].toString().toLowerCase();
            
            return name.contains(query) || 
                   category.contains(query) || 
                   location.contains(query) || 
                   description.contains(query);
          })
          .toList();

      setState(() {
        _eventsResults = results;
        _isLoadingEvents = false;
        _loadedEvents = true;
      });
    } catch (e) {
      print('Erreur lors de la recherche des événements: $e');
      setState(() {
        _isLoadingEvents = false;
        _loadedEvents = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Résultats de recherche'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Theme.of(context).colorScheme.primary,
          statusBarIconBrightness: Brightness.light,
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: 'Lieux (${_loadedPlaces ? _placesResults.length : "..."})'),
            Tab(text: 'Événements (${_loadedEvents ? _eventsResults.length : "..."})'),
          ],
        ),
      ),
      body: Column(
        children: [
          
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: Icon(Icons.mic),
                  onPressed: () {
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Recherche vocale en développement')),
                    );
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              onSubmitted: (value) {
                _performSearch();
              },
            ),
          ),
          
          
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                
                _isLoadingPlaces 
                    ? Center(child: CircularProgressIndicator())
                    : _placesResults.isEmpty
                        ? _buildEmptyResults('lieux')
                        : _buildPlacesResults(),
                        
                
                _isLoadingEvents 
                    ? Center(child: CircularProgressIndicator())
                    : _eventsResults.isEmpty
                        ? _buildEmptyResults('événements')
                        : _buildEventsResults(),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildEmptyResults(String type) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            type == 'lieux' ? Icons.place : Icons.event,
            size: 70,
            color: Colors.grey.withOpacity(0.5),
          ),
          SizedBox(height: 16),
          Text(
            'Aucun $type trouvé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Essayez d\'autres termes de recherche',
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPlacesResults() {
    return ListView.builder(
      itemCount: _placesResults.length,
      padding: EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final place = _placesResults[index];
        return _buildPlaceCard(place);
      },
    );
  }
  
  Widget _buildEventsResults() {
    return ListView.builder(
      itemCount: _eventsResults.length,
      padding: EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final event = _eventsResults[index];
        return _buildEventCard(event);
      },
    );
  }
  
  Widget _buildPlaceCard(Map<String, dynamic> place) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 3,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaceDetailScreen(placeId: place['id']),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: place['image'].isNotEmpty
                    ? Image.network(
                        place['image'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        child: Center(
                          child: Icon(
                            Icons.place,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      place['category'],
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  
                  
                  Text(
                    place['name'],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  
                  
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          place['address'] ?? 'Adresse non disponible',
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '${place['rating'] ?? 0.0}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        place['price'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: place['price'] == 'Gratuit' 
                              ? Colors.green 
                              : Theme.of(context).colorScheme.secondary,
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
  
  Widget _buildEventCard(Map<String, dynamic> event) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 3,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PageDetailEvenement(evenementId: event['id']),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: event['image'].isNotEmpty
                    ? Image.network(
                        event['image'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                        child: Center(
                          child: Icon(
                            Icons.event,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      event['date'],
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  
                  
                  Text(
                    event['name'],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    event['category'],
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  
                  
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event['location'] ?? 'Lieu à préciser',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: event['price'] == 'Gratuit'
                              ? Colors.green.withOpacity(0.1)
                              : Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          event['price'],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: event['price'] == 'Gratuit'
                                ? Colors.green
                                : Theme.of(context).colorScheme.secondary,
                          ),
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