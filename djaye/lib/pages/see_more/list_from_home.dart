import 'package:flutter/material.dart';
import 'package:djaye/pages/detail/place/place_detail_screen.dart';
import 'package:djaye/pages/detail/event/page_detail_evenement.dart';

class GenericListScreen extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String type; 
  final Future<List<Map<String, dynamic>>> Function()? loadMoreFunction;

  const GenericListScreen({
    Key? key,
    required this.title,
    required this.items,
    required this.type,
    this.loadMoreFunction,
  }) : super(key: key);

  @override
  _GenericListScreenState createState() => _GenericListScreenState();
}

class _GenericListScreenState extends State<GenericListScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();
  
  @override
  void initState() {
    super.initState();
    _items = widget.items;
    
    
    if (widget.loadMoreFunction != null) {
      _scrollController.addListener(_onScroll);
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
        widget.loadMoreFunction != null) {
      _loadMore();
    }
  }
  
  Future<void> _loadMore() async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final moreItems = await widget.loadMoreFunction!();
      
      
      final newItems = moreItems.where((newItem) {
        return !_items.any((existingItem) => existingItem['id'] == newItem['id']);
      }).toList();
      
      if (mounted) {
        setState(() {
          _items.addAll(newItems);
          _isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? Color(0xFF0F0B16) : Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(widget.title),
        elevation: 0,
        backgroundColor: isDark ? Color(0xFF1A1625) : Colors.white,
      ),
      body: _items.isEmpty
          ? Center(
              child: Text(
                'Aucun élément à afficher',
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
            )
          : GridView.builder(
              controller: _scrollController,
              padding: EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _isLoading ? _items.length + 2 : _items.length,
              itemBuilder: (context, index) {
                if (index >= _items.length) {
                  return Center(child: CircularProgressIndicator());
                }
                
                return widget.type == 'place'
                    ? _buildPlaceCard(context, _items[index])
                    : _buildEventCard(context, _items[index]);
              },
            ),
    );
  }

  Widget _buildPlaceCard(BuildContext context, Map<String, dynamic> place) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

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
                      child: place['image'].isNotEmpty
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
                          place['category'],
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
                        place['name'],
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
  }

  Widget _buildEventCard(BuildContext context, Map<String, dynamic> event) {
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
  }
}