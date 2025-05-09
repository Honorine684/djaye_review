import 'package:flutter/material.dart';
import 'package:djaye/pages/detail/place/place_detail_screen.dart';
import 'package:djaye/pages/detail/event/page_detail_evenement.dart';

class GenericListScreen extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items; // Items initiaux
  final String type; // 'place' ou 'event'
  final Future<List<Map<String, dynamic>>> Function()? loadMoreFunction;
  final String? categoryFilter; // Filtre optionnel de catégorie

  const GenericListScreen({
    super.key,
    required this.title,
    required this.items,
    required this.type,
    this.loadMoreFunction,
    this.categoryFilter,
  });

  @override
  _GenericListScreenState createState() => _GenericListScreenState();
}

class _GenericListScreenState extends State<GenericListScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  bool _hasMoreItems = true;
  int _page = 1;
  final ScrollController _scrollController = ScrollController();
  bool _isGridView = false; // Par défaut en mode liste
  
  @override
  void initState() {
    super.initState();
    _items = widget.items;
    
    if (widget.loadMoreFunction != null) {
      _scrollController.addListener(_onScroll);
      
      // Chargement initial si les items sont peu nombreux
      if (_items.length < 10) {
        _loadMore();
      }
    }
  }
  
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  
  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.8 && 
        !_isLoading && 
        _hasMoreItems &&
        widget.loadMoreFunction != null) {
      _loadMore();
    }
  }
  
  Future<void> _loadMore() async {
    if (_isLoading || !_hasMoreItems) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final moreItems = await widget.loadMoreFunction!();
      
      // Filtre les doublons
      final newItems = moreItems.where((newItem) {
        return !_items.any((existingItem) => existingItem['id'] == newItem['id']);
      }).toList();
      
      if (mounted) {
        setState(() {
          _items.addAll(newItems);
          _isLoading = false;
          _page++;
          
          // Si aucun nouvel élément n'a été récupéré, on considère qu'il n'y a plus d'items
          if (newItems.isEmpty) {
            _hasMoreItems = false;
          }
        });
      }
    } catch (e) {
      print('Erreur lors du chargement de plus d\'éléments: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _page = 1;
      _hasMoreItems = true;
      _items = widget.items;
    });
    
    await _loadMore();
  }

  void _toggleViewMode() {
    setState(() {
      _isGridView = !_isGridView;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? Color(0xFF0F0B16) : Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(widget.title),
        elevation: 0,
        backgroundColor: isDark ? Color(0xFF1A1625) : Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            onPressed: _toggleViewMode,
            tooltip: _isGridView ? 'Vue liste' : 'Vue grille',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _items.isEmpty && _isLoading
            ? Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? Center(
                    child: Text(
                      'Aucun élément à afficher',
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  )
                : _isGridView 
                    ? _buildGridView(isDark)
                    : _buildListView(isDark),
      ),
    );
  }

  Widget _buildGridView(bool isDark) {
    return GridView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.6, 
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _isLoading ? _items.length + 2 : _items.length,
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return Center(child: CircularProgressIndicator());
        }
        
        return widget.type == 'place'
            ? _buildPlaceCard(context, _items[index], isGridItem: true)
            : _buildEventCard(context, _items[index], isGridItem: true);
      },
    );
  }

  Widget _buildListView(bool isDark) {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(16),
      itemCount: _isLoading ? _items.length + 1 : _items.length,
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        return widget.type == 'place'
            ? _buildPlaceCard(context, _items[index], isGridItem: false)
            : _buildEventCard(context, _items[index], isGridItem: false);
      },
    );
  }

 Widget _buildPlaceCard(BuildContext context, Map<String, dynamic> place, {required bool isGridItem}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (isGridItem) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaceDetailScreen(placeId: place['id']),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: (place['image'] != null && place['image'].toString().isNotEmpty)
                            ? Image.network(
                                place['image'],
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                                  child: Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      color: isDark ? Colors.white70 : Colors.black54,
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                                child: Center(
                                  child: Icon(
                                    Icons.place,
                                    color: isDark ? Colors.white70 : Colors.black54,
                                  ),
                                ),
                              ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            place['category'] ?? 'Sans catégorie',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place['name'] ?? 'Sans nom',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              color: Colors.amber,
                              size: 14,
                            ),
                            SizedBox(width: 2),
                            Text(
                              (place['rating'] ?? 0.0).toString(),
                              style: TextStyle(
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          place['priceFormatted'] ?? place['price'] ?? 'Gratuit',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.secondary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Text(
                          place['address'] ?? place['distance'] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      // Mode liste
      return Container(
        margin: EdgeInsets.only(bottom: 16),
        height: 160,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PlaceDetailScreen(placeId: place['id']),
                ),
              );
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: (place['image'] != null && place['image'].toString().isNotEmpty)
                        ? Image.network(
                            place['image'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                              child: Center(
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  color: isDark ? Colors.white70 : Colors.black54,
                                ),
                              ),
                            ),
                          )
                        : Container(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                            child: Center(
                              child: Icon(
                                Icons.place,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            place['category'] ?? 'Sans catégorie',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          place['name'] ?? 'Sans nom',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              color: Colors.amber,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              (place['rating'] ?? 0.0).toString(),
                              style: TextStyle(
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              place['priceFormatted'] ?? place['price'] ?? 'Gratuit',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.secondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              color: isDark ? Colors.white70 : Colors.black54,
                              size: 14,
                            ),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                place['address'] ?? place['distance'] ?? '',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white70 : Colors.black54,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        if (place['description'] != null && place['description'].toString().isNotEmpty)
                          Text(
                            place['description'],
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
  Widget _buildEventCard(BuildContext context, Map<String, dynamic> event, {required bool isGridItem}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    String formattedDate = '';
    if (event['dateDebut'] != null) {
      try {
        final dateTime = event['dateDebut'].toDate();
        formattedDate = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
      } catch (e) {
        formattedDate = event['date'] ?? '';
      }
    } else {
      formattedDate = event['date'] ?? '';
    }

    if (isGridItem) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PageDetailEvenement(evenementId: event['id']),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: event['photoCouverture']?.isNotEmpty == true
                            ? Image.network(
                                event['photoCouverture'],
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                                  child: Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      color: isDark ? Colors.white70 : Colors.black54,
                                    ),
                                  ),
                                ),
                              )
                            : (event['image']?.isNotEmpty == true
                                ? Image.network(
                                    event['image'],
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                                      child: Center(
                                        child: Icon(
                                          Icons.image_not_supported_outlined,
                                          color: isDark ? Colors.white70 : Colors.black54,
                                        ),
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                                    child: Center(
                                      child: Icon(
                                        Icons.event,
                                        color: isDark ? Colors.white70 : Colors.black54,
                                      ),
                                    ),
                                  )),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.secondary.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            event['categorieNom'] ?? event['category'] ?? '',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event['nom'] ?? event['name'] ?? '',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: isDark ? Colors.white70 : Colors.black54,
                              size: 14,
                            ),
                            SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                formattedDate,
                                style: TextStyle(
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          event['prixEntree'] != null 
                              ? (event['prixEntree'] > 0 
                                  ? '${event['prixEntree']} FCFA' 
                                  : 'Gratuit')
                              : (event['price'] ?? 'Gratuit'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.secondary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Text(
                          event['lieuNom'] ?? event['adresse'] ?? event['location'] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      // Mode liste
      return Container(
        margin: EdgeInsets.only(bottom: 16),
        height: 160,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PageDetailEvenement(evenementId: event['id']),
                ),
              );
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  height: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                    child: event['photoCouverture']?.isNotEmpty == true
                        ? Image.network(
                            event['photoCouverture'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                              child: Center(
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  color: isDark ? Colors.white70 : Colors.black54,
                                ),
                              ),
                            ),
                          )
                        : (event['image']?.isNotEmpty == true
                            ? Image.network(
                                event['image'],
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                                  child: Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      color: isDark ? Colors.white70 : Colors.black54,
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                                child: Center(
                                  child: Icon(
                                    Icons.event,
                                    color: isDark ? Colors.white70 : Colors.black54,
                                  ),
                                ),
                              )),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.secondary.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            event['categorieNom'] ?? event['category'] ?? '',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          event['nom'] ?? event['name'] ?? '',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: isDark ? Colors.white70 : Colors.black54,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              formattedDate,
                              style: TextStyle(
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.monetization_on_outlined,
                              color: isDark ? Colors.white70 : Colors.black54,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              event['prixEntree'] != null 
                                  ? (event['prixEntree'] > 0 
                                      ? '${event['prixEntree']} FCFA' 
                                      : 'Gratuit')
                                  : (event['price'] ?? 'Gratuit'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.secondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              color: isDark ? Colors.white70 : Colors.black54,
                              size: 14,
                            ),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                event['lieuNom'] ?? event['adresse'] ?? event['location'] ?? '',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white70 : Colors.black54,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        if (event['description'] != null && event['description'].toString().isNotEmpty)
                          Text(
                            event['description'].toString(),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}