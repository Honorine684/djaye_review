import 'package:djaye/pages/see_more/list_from_home.dart';
import 'package:djaye/services/home/home_service.dart';
import 'package:flutter/material.dart';


class CategoryItemsScreen extends StatefulWidget {
  final String categoryName;
  final String categoryId;
  final String emoji;
  final List<Color> colors;

  const CategoryItemsScreen({
    Key? key,
    required this.categoryName,
    required this.categoryId,
    required this.emoji,
    required this.colors,
  }) : super(key: key);

  @override
  _CategoryItemsScreenState createState() => _CategoryItemsScreenState();
}

class _CategoryItemsScreenState extends State<CategoryItemsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<Map<String, dynamic>> _places = [];
  List<Map<String, dynamic>> _events = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCategoryItems();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCategoryItems() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Chargez les lieux de cette catégorie
      final places = await HomeService().getPlacesByCategory(widget.categoryId);
      
      // Chargez les événements de cette catégorie
      final events = await HomeService().getEventsByCategory(widget.categoryId);

      setState(() {
        _places = places;
        _events = events;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des éléments de la catégorie: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Fonction pour charger plus de lieux
  Future<List<Map<String, dynamic>>> _loadMorePlaces() async {
    // Implémentez la logique pour charger plus de places pour cette catégorie
    // Utilisez le dernier document comme point de départ pour la pagination
    if (_places.isEmpty) return [];
    
    final lastPlace = _places.last;
    return await HomeService().getMorePlacesByCategory(
      widget.categoryId, 
      lastDocId: lastPlace['id'],
    );
  }

  // Fonction pour charger plus d'événements
  Future<List<Map<String, dynamic>>> _loadMoreEvents() async {
    // Implémentez la logique pour charger plus d'événements pour cette catégorie
    if (_events.isEmpty) return [];
    
    final lastEvent = _events.last;
    return await HomeService().getMoreEventsByCategory(
      widget.categoryId, 
      lastDocId: lastEvent['id'],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Color(0xFF0F0B16) : Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Row(
          children: [
            Text(widget.emoji, style: TextStyle(fontSize: 24)),
            SizedBox(width: 8),
            Text(widget.categoryName),
          ],
        ),
        elevation: 0,
        backgroundColor: isDark ? Color(0xFF1A1625) : Colors.white,
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.place), text: 'Lieux'),
            Tab(icon: Icon(Icons.event), text: 'Événements'),
          ],
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: isDark ? Colors.white70 : Colors.black54,
          indicatorColor: Theme.of(context).colorScheme.primary,
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab pour les lieux
                GenericListScreen(
                  title: 'Lieux - ${widget.categoryName}',
                  items: _places,
                  type: 'place',
                  loadMoreFunction: _loadMorePlaces,
                  categoryFilter: widget.categoryId,
                ),
                
                // Tab pour les événements
                GenericListScreen(
                  title: 'Événements - ${widget.categoryName}',
                  items: _events,
                  type: 'event',
                  loadMoreFunction: _loadMoreEvents,
                  categoryFilter: widget.categoryId,
                ),
              ],
            ),
    );
  }
}