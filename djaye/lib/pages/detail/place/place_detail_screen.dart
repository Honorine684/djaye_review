import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
// import 'package:maps_launcher/maps_launcher.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class PlaceDetailScreen extends StatefulWidget {
  final String placeId;
  
  const PlaceDetailScreen({
    Key? key,
    required this.placeId,
  }) : super(key: key);
  
  @override
  _PlaceDetailScreenState createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  final PlaceAnalyticsService _analyticsService = PlaceAnalyticsService();
  Place? _place;
  bool _isLoading = true;
  bool _isFavorite = false;
  String? _errorMessage;
  
  @override
  void initState() {
    super.initState();
    _loadPlaceDetails();
  }
  
  Future<void> _loadPlaceDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      
      final docSnapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.placeId)
          .get();
      
      if (!docSnapshot.exists) {
        setState(() {
          _errorMessage = 'Ce lieu n\'existe pas';
          _isLoading = false;
        });
        return;
      }
      
      
      final isPlaceFavorite = await _analyticsService.isPlaceFavorite(widget.placeId);
      
      
      await _analyticsService.recordView(widget.placeId);
      
      if (mounted) {
        setState(() {
          _place = Place.fromMap(
            docSnapshot.data() as Map<String, dynamic>,
            widget.placeId,
            isFavorite: isPlaceFavorite,
          );
          _isFavorite = isPlaceFavorite;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des détails du lieu: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur lors du chargement des détails. Veuillez réessayer.';
          _isLoading = false;
        });
      }
    }
  }
  
  Future<void> _toggleFavorite() async {
    if (_place == null) return;
    
    final result = await _analyticsService.toggleFavorite(widget.placeId);
    
    if (mounted) {
      setState(() {
        _isFavorite = result;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFavorite 
              ? '${_place!.name} ajouté aux favoris' 
              : '${_place!.name} retiré des favoris'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
  
  void _openMap() {
    if (_place != null && _place!.latitude != 0 && _place!.longitude != 0) {
      
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d\'ouvrir la carte')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: Container(
          margin: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : Colors.white,
              ),
              onPressed: _toggleFavorite,
            ),
          ),
          Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(Icons.share, color: Colors.white),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Partage en cours de développement')),
                );
              },
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _place != null
                  ? _buildContent()
                  : Center(child: Text('Impossible de charger les informations')),
    );
  }
  
  Widget _buildContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          
          _buildHeaderImage(),
          
          
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                        ),
                      ),
                      child: Text(
                        _place!.category,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Spacer(),
                    
                    
                    Row(
                      children: [
                        Icon(
                          Icons.visibility,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: 4),
                        Text(
                          '${_place!.views}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 8),
                
                
                Text(
                  _place!.name,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                
                
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 18,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _place!.address,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: Icon(Icons.directions),
                      label: Text('Itinéraire'),
                      onPressed: _openMap,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                
                
                Row(
                  children: [
                    
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.amber.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            _place!.rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    
                    
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _place!.price > 0 
                            ? Theme.of(context).colorScheme.secondary.withOpacity(0.1)
                            : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _place!.price > 0 
                              ? Theme.of(context).colorScheme.secondary.withOpacity(0.3)
                              : Colors.green.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        _place!.priceFormatted,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _place!.price > 0 
                              ? Theme.of(context).colorScheme.secondary
                              : Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
                
                Divider(height: 32),
                
                
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  _place!.description,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                
                SizedBox(height: 24),
                
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      icon: Icons.call,
                      label: 'Appeler',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Fonction d\'appel en développement')),
                        );
                      },
                    ),
                    _buildActionButton(
                      icon: Icons.restaurant_menu,
                      label: 'Menu',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Menu en développement')),
                        );
                      },
                    ),
                    _buildActionButton(
                      icon: Icons.bookmark,
                      label: 'Réserver',
                      isPrimary: true,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Réservation en développement')),
                        );
                      },
                    ),
                  ],
                ),
                
                SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildHeaderImage() {
    return Container(
      height: 250,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          
          _place!.image.isNotEmpty
              ? Image.network(
                  _place!.image,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    child: Icon(
                      Icons.image_not_supported,
                      size: 50,
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                    ),
                  ),
                )
              : Container(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Icon(
                    Icons.place,
                    size: 50,
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                ),
          
          
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                  stops: [0.7, 1.0],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isPrimary
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isPrimary ? Colors.white : Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
  }