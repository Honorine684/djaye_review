import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/pages/home/categorie/emoji_category_icons.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AllCategoriesScreen extends StatefulWidget {
  final String? initialFilter; // Pour pré-sélectionner un filtre 
  
  const AllCategoriesScreen({super.key, this.initialFilter});

  @override
  State<AllCategoriesScreen> createState() => _AllCategoriesScreenState();
}

class _AllCategoriesScreenState extends State<AllCategoriesScreen> with TickerProviderStateMixin {
  final PlaceService _placeService = PlaceService();
  late TabController _tabController;
  
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _selectedCategory;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    if (widget.initialFilter != null) {
      if (widget.initialFilter == 'place') {
        _tabController.index = 1; 
      } else if (widget.initialFilter == 'event') {
        _tabController.index = 2; 
      }
    }
    
    _loadCategories();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  
  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('categories')
          .orderBy('order')
          .get();
          
      final List<Map<String, dynamic>> categories = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final id = doc.id;
        
        
        String emoji = _getEmojiForCategory(data['nom'] ?? '');
        
        
        Color color1 = data['couleur'] != null 
            ? Color(int.parse(data['couleur'].replaceAll('#', '0xFF'))) 
            : Color(0xFFFF5E7A);
        Color color2 = color1.withOpacity(0.7);
        
        return {
          'id': id,
          'name': data['nom'] ?? 'Catégorie',
          'emoji': emoji,
          'colors': [color1, color2],
          'type': data['type'] ?? '',
          'description': data['description'] ?? '',
          'image': data['image'] ?? '',
        };
      }).toList();
      
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      setState(() {
        _errorMessage = 'Erreur lors du chargement des catégories. Veuillez réessayer.';
        _isLoading = false;
      });
    }
  }
  
  
  List<Map<String, dynamic>> _getFilteredCategories(String? type) {
    if (type == null) {
      return _categories; 
    }
    return _categories.where((category) => category['type'] == type).toList();
  }
  
  
  String _getEmojiForCategory(String categoryName) {
    
    final name = categoryName.toLowerCase();
    
    
    if (name.contains('restaurant') || name.contains('resto')) {
      return '🍽️';
    } else if (name.contains('café') || name.contains('cafe') || name.contains('coffee')) {
      return '☕';
    } else if (name.contains('bar') || name.contains('lounge') || name.contains('pub')) {
      return '🍻';
    } else if (name.contains('plage') || name.contains('beach')) {
      return '🏖️';
    } else if (name.contains('musée') || name.contains('musee') || name.contains('museum')) {
      return '🏛️';
    } else if (name.contains('boutique') || name.contains('shop') || name.contains('shopping')) {
      return '🛍️';
    } else if (name.contains('parc') || name.contains('park') || name.contains('jardin')) {
      return '🌳';
    } else if (name.contains('hôtel') || name.contains('hotel')) {
      return '🏨';
    } else if (name.contains('cinéma') || name.contains('cinema') || name.contains('movie')) {
      return '🎬';
    } else if (name.contains('spa') || name.contains('bien-être') || name.contains('wellness')) {
      return '💆';
    } else if (name.contains('casino') || name.contains('jeux')) {
      return '🎰';
    } else if (name.contains('boîte') || name.contains('boite') || name.contains('club')) {
      return '💃';
    } else if (name.contains('bibliothèque') || name.contains('bibliotheque') || name.contains('library')) {
      return '📚';
    } else if (name.contains('marché') || name.contains('marche') || name.contains('market')) {
      return '🛒';
    } else if (name.contains('aquarium')) {
      return '🐠';
    } else if (name.contains('zoo')) {
      return '🦁';
    } else if (name.contains('stade') || name.contains('stadium')) {
      return '🏟️';
    }
    
    
    else if (name.contains('concert') || name.contains('music')) {
      return '🎵';
    } else if (name.contains('exposition') || name.contains('exposition') || name.contains('exhibition') || name.contains('art')) {
      return '🎨';
    } else if (name.contains('festival') || name.contains('fête') || name.contains('fete')) {
      return '🎪';
    } else if (name.contains('marché') || name.contains('marche') || name.contains('market')) {
      return '🛒';
    } else if (name.contains('atelier') || name.contains('workshop')) {
      return '🔨';
    } else if (name.contains('spectacle') || name.contains('théâtre') || name.contains('theatre') || name.contains('show')) {
      return '🎭';
    } else if (name.contains('sport') || name.contains('match')) {
      return '⚽';
    } else if (name.contains('soirée') || name.contains('soiree') || name.contains('party')) {
      return '🎉';
    } else if (name.contains('gastronomie') || name.contains('nourriture') || name.contains('food') || name.contains('cuisine')) {
      return '🍲';
    } else if (name.contains('danse') || name.contains('dance')) {
      return '💃';
    } else if (name.contains('mode') || name.contains('fashion')) {
      return '👗';
    } else if (name.contains('conférence') || name.contains('conference') || name.contains('talk')) {
      return '🎤';
    } else if (name.contains('enfant') || name.contains('kid') || name.contains('children') || name.contains('famille')) {
      return '👨‍👩‍👧‍👦';
    } else if (name.contains('film') || name.contains('movie')) {
      return '🎬';
    } else if (name.contains('musique') || name.contains('music')) {
      return '🎵';
    } else if (name.contains('technologie') || name.contains('tech')) {
      return '💻';
    }
    
    
    return '📍';
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    
    return Scaffold(
      backgroundColor: isDarkMode ? Color(0xFF0F0B16) : Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text('Toutes les catégories'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: isDarkMode ? Colors.white60 : Colors.grey[700],
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: [
            Tab(text: 'Tout'),
            Tab(text: 'Lieux'),
            Tab(text: 'Événements'),
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoading 
            ? Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(child: Text(_errorMessage!))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      
                      _buildCategoriesGrid(_getFilteredCategories(null)),
                      
                      
                      _buildCategoriesGrid(_getFilteredCategories('place')),
                      
                      
                      _buildCategoriesGrid(_getFilteredCategories('event')),
                    ],
                  ),
      ),
    );
  }
  
  Widget _buildCategoriesGrid(List<Map<String, dynamic>> categories) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    if (categories.isEmpty) {
      return Center(
        child: Text(
          'Aucune catégorie trouvée',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      );
    }
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.05),
            Theme.of(context).scaffoldBackgroundColor,
          ],
        ),
      ),
      child: GridView.builder(
        padding: EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.8,
          crossAxisSpacing: 16,
          mainAxisSpacing: 20,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category['name'] == _selectedCategory;
          
          return GlassmorphicEmojiIcon(
            emoji: category['emoji'],
            label: category['name'],
            colors: category['colors'],
            isSelected: isSelected,
            size: 90,
            onTap: () {
              setState(() {
                if (_selectedCategory == category['name']) {
                  _selectedCategory = null;
                } else {
                  _selectedCategory = category['name'];
                }
              });
              
              
              _showCategoryDetailsDialog(context, category);
            }, isDark: isDarkMode,
          );
        },
      ),
    );
  }
  
  
  void _showCategoryDetailsDialog(BuildContext context, Map<String, dynamic> category) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDarkMode = themeProvider.isDarkMode;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.6,
            decoration: BoxDecoration(
              color: isDarkMode ? Color(0xFF1A1625) : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              children: [
                
                Container(
                  margin: EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                
                
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        category['colors'][0],
                        category['colors'][1],
                      ],
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          category['emoji'],
                          style: TextStyle(
                            fontSize: 40,
                          ),
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category['name'],
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              category['type'] == 'place' ? 'Lieu' : 'Événement',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                
                if (category['description'] != null && category['description'].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          category['description'],
                          style: TextStyle(
                            fontSize: 16,
                            color: isDarkMode ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                
                Spacer(),
                
                
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: category['colors'][0],
                            side: BorderSide(color: category['colors'][0]),
                            padding: EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: Text('Fermer'),
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Voir tous les ${category['type'] == 'place' ? 'lieux' : 'événements'} de la catégorie ${category['name']}'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: category['colors'][0],
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: Text('Explorer'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
