import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/components/simple_notification_badge.dart';
import 'package:djaye/components/theme_toggle_icon.dart';
import 'package:djaye/pages/detail/place/place_detail_screen.dart';
import 'package:djaye/pages/common/search_results_screen.dart';
import 'package:djaye/pages/common/vocal_search_popup.dart';
import 'package:djaye/pages/detail/event/page_detail_evenement.dart';
import 'package:djaye/pages/home/glassmorphic_icon.dart';
import 'package:djaye/pages/home/mar/emoji_category_icons.dart';
import 'package:djaye/pages/notification/notification_screen.dart';
import 'package:djaye/pages/see_more/all_categories_screen.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'package:icons_plus/icons_plus.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  int _currentPromoIndex = 0;
  final PageController _promoController = PageController();
  final PlaceService _placeService = PlaceService();
  final EventService _eventService = EventService();
  
  bool _showSearchPopup = false;

  
  bool _isLoadingPlaces = true;
  bool _isLoadingEvents = true;
    bool _isLoadingPromotions = true;
  List<Map<String, dynamic>> _places = [];
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _trendingPlaces = [];
  List<Map<String, dynamic>> _nearbyPlaces = [];
  List<Map<String, dynamic>> _newPlaces = [];
  String? _errorMessage;

  
  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategory;
  String _userName = 'Utilisateur';
    List<Map<String, dynamic>> _promotions = [];

  
  final List<Map<String, dynamic>> _defaultCategories = [
    {
      'name': 'Restaurants',
      'emoji': '🍽️',
      'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
    },
    {
      'name': 'Bars',
      'emoji': '🍻',
      'colors': [Color(0xFF36D1DC), Color(0xFF5B86E5)],
    },
    {
      'name': 'Plages',
      'emoji': '🏖️',
      'colors': [Color(0xFF00C9FF), Color(0xFF92FE9D)],
    },
    {
      'name': 'Musées',
      'emoji': '🏛️',
      'colors': [Color(0xFFB721FF), Color(0xFF21D4FD)],
    },
    {
      'name': 'Parcs',
      'emoji': '🌳',
      'colors': [Color(0xFF56AB2F), Color(0xFFA8E063)],
    },
    {
      'name': 'Hôtels',
      'emoji': '🏨',
      'colors': [Color(0xFFFF8008), Color(0xFFFFC837)],
    },
    {
      'name': 'Sports',
      'emoji': '⚽',
      'colors': [Color(0xFFBC4E9C), Color(0xFFF80759)],
    },
    {
      'name': 'Shopping',
      'emoji': '🛍️',
      'colors': [Color(0xFF396AFC), Color(0xFF2948FF)],
    },
  ];

  final List<Map<String, dynamic>> _promos = [
    {
      'title': 'Découvrez les plages de Cotonou',
      'description': 'Profitez du soleil et des vagues',
      'image': 'https://example.com/beach.jpg',
      'color': Color(0xFFE94D97),
    },
    {
      'title': 'Festival de musique ce weekend',
      'description': 'Les meilleurs artistes locaux',
      'image': 'https://example.com/festival.jpg',
      'color': Color(0xFF6C4BFB),
    },
    {
      'title': 'Nouvelle cuisine fusion',
      'description': 'Découvrez de nouvelles saveurs',
      'image': 'https://example.com/food.jpg',
      'color': Color(0xFFFF6B81),
    },
  ];

  final List<String> _sections = [
    'Recommandés pour vous',
    'À proximité',
    'Tendances',
    'Nouveautés',
  ];

  @override
  void initState() {
    super.initState();
    
    //
    _tabController = TabController(
      length: _sections.length, 
      vsync: this
    );

    
    _loadUserInfo();
    _loadCategories();
    _loadPlaces();
    _loadEvents();
    _loadPromotions();

    
    Future.delayed(Duration(seconds: 5), () {
      _autoScrollPromo();
    });
  }

   Future<void> _loadPromotions() async {
    if (!mounted) return;

    setState(() {
      _isLoadingPromotions = true;
    });

    try {
      //
      final now = Timestamp.now();
      final QuerySnapshot promoSnapshot = await FirebaseFirestore.instance
          .collection('promotions')
          .where('validDe', isLessThanOrEqualTo: now)
          .where('validJusquAu', isGreaterThanOrEqualTo: now)
          .get();

      final List<Map<String, dynamic>> promotions = [];

      
      for (var doc in promoSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        
        if (data['typeCible'] == 'lieu' && data['cible_id'] != null) {
          final String cibleId = data['cible_id'];
          
          
          try {
            final placeDoc = await FirebaseFirestore.instance
                .collection('lieux')
                .doc(cibleId)
                .get();
                
            if (placeDoc.exists) {
              final placeData = placeDoc.data() as Map<String, dynamic>;
              
              
              Color promoColor;
              if (placeData['categorieId'] != null) {
                final categoryDoc = await FirebaseFirestore.instance
                    .collection('categories')
                    .doc(placeData['categorieId'])
                    .get();
                    
                if (categoryDoc.exists && categoryDoc.data()?['couleur'] != null) {
                  promoColor = Color(int.parse(categoryDoc.data()?['couleur'].replaceAll('#', '0xFF')));
                } else {
                  
                  final colors = [
                    Color(0xFFE94D97),
                    Color(0xFF6C4BFB),
                    Color(0xFFFF6B81),
                    Color(0xFF43A047),
                    Color(0xFF3949AB),
                  ];
                  promoColor = colors[promotions.length % colors.length];
                }
              } else {
                promoColor = Color(0xFF6C4BFB); 
              }
              
              promotions.add({
                'id': doc.id,
                'placeId': cibleId,
                'title': data['titre'] ?? 'Promotion spéciale',
                'description': data['description'] ?? '',
                'remiseType': data['remiseType'] ?? 'percentage',
                'remiseValue': data['valeurRemise'] ?? '0',
                'image': placeData['photoCouverture'] ?? '',
                'placeName': placeData['nom'] ?? 'Lieu partenaire',
                'placeCategory': placeData['categorieNom'] ?? 'Lieu',
                'color': promoColor,
                'validUntil': data['validJusquAu'],
              });
            }
          } catch (e) {
            print('Erreur lors du chargement du lieu pour la promotion: $e');
          }
        }
      }

      if (mounted) {
        setState(() {
          _promotions = promotions;
          _isLoadingPromotions = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des promotions: $e');
      if (mounted) {
        setState(() {
          _isLoadingPromotions = false;
        });
      }
    }
  }


  
  void _handleSearchResult(String query) {
    if (query.isEmpty) return;
    
    
    setState(() {
      _showSearchPopup = false;
    });
    
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResultsScreen(query: query),
      ),
    );
  }

  void _autoScrollPromo() {
    if (!mounted) return;

    _currentPromoIndex = (_currentPromoIndex + 1) % _promos.length;
    if (_promoController.hasClients) {
      _promoController.animateToPage(
        _currentPromoIndex,
        duration: Duration(milliseconds: 800),
        curve: Curves.easeInOut,
      );
    }

    Future.delayed(Duration(seconds: 5), () {
      _autoScrollPromo();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    try {
      final currentUser = Auth().currentUser;
      if (currentUser != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          final pseudo = userData['pseudo'];
          final prenom = userData['prenom'];

          setState(() {
            _userName = pseudo ?? prenom ?? 'Utilisateur';
          });
        }
      }
    } catch (e) {
      print('Erreur lors du chargement des informations utilisateur: $e');
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categoryStream = _placeService.getCategoriePlace();
      final snapshot = await categoryStream.first;

      final List<Map<String, dynamic>> categories = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final id = doc.id;

        String emoji = _getEmojiForCategory(data['nom']?.toLowerCase() ?? '');

        Color color1 = data['couleur'] != null
            ? Color(int.parse(data['couleur'].replaceAll('#', '0xFF')))
            : Color(0xFFFF5E7A);
        Color color2 = color1.withOpacity(0.7);

        return {
          'id': id,
          'name': data['nom'] ?? 'Catégorie',
          'emoji': emoji,
          'colors': [color1, color2],
        };
      }).toList();

      if (mounted) {
        setState(() {
          _categories = categories;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      _setDefaultCategories();
    }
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
    } else if (name.contains('concert') || name.contains('music')) {
      return '🎵';
    } else if (name.contains('exposition') || name.contains('exhibition') || name.contains('art')) {
      return '🎨';
    } else if (name.contains('festival') || name.contains('fête') || name.contains('fete')) {
      return '🎪';
    } else if (name.contains('sport') || name.contains('match')) {
      return '⚽';
    } else if (name.contains('spectacle') || name.contains('théâtre') || name.contains('theatre')) {
      return '🎭';
    }
    
    return '📍';
  }

  void _setDefaultCategories() {
    _categories = _defaultCategories;
  }

  Future<void> _loadPlaces() async {
    if (!mounted) return;

    setState(() {
      _isLoadingPlaces = true;
      _errorMessage = null;
    });

    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .limit(20)
          .get();

      final List<Map<String, dynamic>> places = snapshot.docs.map((doc) {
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
          'latitude': data['latitude'] ?? 0.0,
          'longitude': data['longitude'] ?? 0.0,
          'createdAt': data['createdAt'],
        };
      }).toList();

      final trendingPlaces = List<Map<String, dynamic>>.from(places)
        ..sort((a, b) => (b['rating'] ?? 0).compareTo(a['rating'] ?? 0));

      final nearbyPlaces = List<Map<String, dynamic>>.from(places)
        ..shuffle(); 

      final newPlaces = List<Map<String, dynamic>>.from(places);
      newPlaces.sort((a, b) {
        final Timestamp? timeA = a['createdAt'] as Timestamp?;
        final Timestamp? timeB = b['createdAt'] as Timestamp?;
        if (timeA == null && timeB == null) return 0;
        if (timeA == null) return 1;
        if (timeB == null) return -1;
        return timeB.compareTo(timeA); 
      });

      if (mounted) {
        setState(() {
          _places = places;
          _trendingPlaces = trendingPlaces.take(10).toList();
          _nearbyPlaces = nearbyPlaces.take(10).toList();
          _newPlaces = newPlaces.take(10).toList();
          _isLoadingPlaces = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux: $e');
      if (mounted) {
        setState(() {
          _errorMessage =
              'Impossible de charger les lieux. Veuillez réessayer.';
          _isLoadingPlaces = false;
        });
      }
    }
  }

  Future<void> _loadEvents() async {
    if (!mounted) return;

    setState(() {
      _isLoadingEvents = true;
    });

    try {
      final now = Timestamp.now();
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('evenements')
          .where('visibilite', isEqualTo: true)
          .where('dateFin', isGreaterThan: now)
          .orderBy('dateFin')
          .limit(10)
          .get();

      final List<Map<String, dynamic>> events = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        String formattedDate = 'Date à venir';
        if (data['dateDebut'] != null) {
          final dateDebut = (data['dateDebut'] as Timestamp).toDate();
          formattedDate =
              '${dateDebut.day}/${dateDebut.month}/${dateDebut.year}';
        }

        return {
          'id': doc.id,
          'name': data['nom'] ?? 'Sans nom',
          'category': data['categorieNom'] ?? 'Événement',
          'price': data['prixEntree'] != null
              ? '${data['prixEntree']} FCFA'
              : 'Gratuit',
          'priceValue': data['prixEntree'] ?? 0,
          'date': formattedDate,
          'image': data['photoCouverture'] ?? '',
          'description': data['description'] ?? '',
          'location': data['lieuNom'] ?? '',
          'address': data['adresse'] ?? '',
        };
      }).toList();

      if (mounted) {
        setState(() {
          _events = events;
          _isLoadingEvents = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des événements: $e');
      if (mounted) {
        setState(() {
          _isLoadingEvents = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _getFilteredPlaces() {
    if (_selectedCategory == null) {
      return _places;
    }

    return _places
        .where((place) => place['category'] == _selectedCategory)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    bool isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: isDarkMode ? Color(0xFF0F0B16) : Color(0xFFF5F5F5),
      appBar: _buildAppBar(context),
      body: Stack(
        children: [
          _buildBody(context),
          if (_showSearchPopup)
            VocalSearchPopup(
              onClose: () => setState(() => _showSearchPopup = false),
              onSearchComplete: _handleSearchResult,
            ),
        ],
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      
      title: Container(),
      actions: [
        
        IconButton(
          icon: Icon(Icons.search),
          onPressed: () {
            setState(() {
              _showSearchPopup = true;
            });
          },
        ),
        CustomNotificationBadge(
          badgeColor: Theme.of(context).colorScheme.secondary,
          size: 16,
          child: IconButton(
            icon: Icon(Iconsax.notification_bing_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => NotificationsScreen(),
                ),
              );
            },
          ),
        ),
        ThemeToggleIcon(),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.1),
            Theme.of(context).colorScheme.background,
          ],
        ),
      ),
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              _loadCategories(),
              _loadPlaces(),
              _loadEvents(),
            ]);
          },
          child: ListView(
            physics: BouncingScrollPhysics(),
            padding: EdgeInsets.only(top: 10, bottom: 100),
            children: [
              _buildWelcomeSection(context),
              SizedBox(height: 10),
              _buildPromoCarousel(context),
              SizedBox(height: 25),
              _buildCategorySection(context),
              SizedBox(height: 20),
              _buildEventSection(context),
              SizedBox(height: 25),
              _buildLocationSections(context),
              
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesRow() {
    
    return Container(
      height: 100,
      margin: EdgeInsets.symmetric(vertical: 8),
      child: _categories.isEmpty
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 10),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category['name'];

                return Container(
                  margin: EdgeInsets.only(right: 20),
                  width: 65,
                  child: GlassmorphicEmojiIcon(
                    emoji: category['emoji'],
                    label: category['name'],
                    colors: isSelected
                        ? [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(context).colorScheme.secondary
                          ]
                        : category['colors'],
                    size: 70,
                    isSelected: isSelected,
                    onTap: () {
                      setState(() {
                        if (_selectedCategory == category['name']) {
                          _selectedCategory = null; 
                        } else {
                          _selectedCategory = category['name'];
                        }
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Catégorie ${category['name']} ${isSelected ? 'désélectionnée' : 'sélectionnée'}'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }

  Widget _buildWelcomeSection(BuildContext context) {
    
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bonjour, $_userName!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Que souhaitez-vous découvrir aujourd\'hui ?',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white70
                  : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoCarousel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Promotions & Nouveautés',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Voir toutes les promotions')),
                  );
                },
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),
        SizedBox(height: 15),
        SizedBox(
          height: 180,
          child: _isLoadingPromotions
              ? Center(child: CircularProgressIndicator())
              : _promotions.isEmpty
                  ? Center(
                      child: Text(
                        'Aucune promotion en cours',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    )
                  : PageView.builder(
                      controller: _promoController,
                      itemCount: _promotions.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPromoIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        final promo = _promotions[index];
                        return AnimatedBuilder(
                          animation: _promoController,
                          builder: (context, child) {
                            double value = 1.0;
                            if (_promoController.position.haveDimensions) {
                              value = (_promoController.page! - index).abs();
                              value = (1 - (value * 0.3)).clamp(0.0, 1.0);
                            }
                            return Transform.scale(
                              scale: Curves.easeInOut.transform(value),
                              child: child,
                            );
                          },
                          child: Container(
                            margin: EdgeInsets.symmetric(horizontal: 10),
                            child: _buildPromoCard(context, promo),
                          ),
                        );
                      },
                    ),
        ),
        SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _isLoadingPromotions ? 0 : _promotions.length,
            (index) => AnimatedContainer(
              duration: Duration(milliseconds: 300),
              margin: EdgeInsets.symmetric(horizontal: 3),
              height: 8,
              width: _currentPromoIndex == index ? 20 : 8,
              decoration: BoxDecoration(
                color: _currentPromoIndex == index
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.primary.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPromoCard(BuildContext context, Map<String, dynamic> promo) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    
    String validUntilText = '';
    if (promo['validUntil'] != null) {
      final validUntil = (promo['validUntil'] as Timestamp).toDate();
      validUntilText = 'Valable jusqu\'au ${validUntil.day}/${validUntil.month}/${validUntil.year}';
    }
    
    
    String remiseText = '';
    if (promo['remiseType'] == 'percentage') {
      remiseText = '-${promo['remiseValue']}%';
    } else if (promo['remiseType'] == 'fixed') {
      remiseText = '-${promo['remiseValue']} FCFA';
    }
    
    return GestureDetector(
      onTap: () {
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlaceDetailScreen(placeId: promo['placeId']),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            
            Positioned.fill(
              child: Container(
                color: promo['color'].withOpacity(0.3),
                child: promo['image'].isNotEmpty
                    ? Image.network(
                        promo['image'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: promo['color'].withOpacity(0.5),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              size: 40,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        color: promo['color'].withOpacity(0.5),
                        child: Center(
                          child: Icon(
                            Icons.place,
                            size: 40,
                            color: Colors.white70,
                          ),
                        ),
                      ),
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
                  ),
                ),
              ),
            ),
            
            
            if (remiseText.isNotEmpty)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    remiseText,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            
            
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: promo['color'],
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        promo['placeCategory'],
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    
                    
                    Text(
                      promo['title'],
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4),
                    
                    
                    Text(
                      'Chez ${promo['placeName']}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    
                    SizedBox(height: 4),
                    
                    
                    if (validUntilText.isNotEmpty)
                      Text(
                        validUntilText,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    
                    SizedBox(height: 8),
                    
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            'Explorer',
                            style: TextStyle(
                              color: promo['color'],
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection(BuildContext context) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Catégories',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AllCategoriesScreen(),
                    ),
                  );
                },
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),
        SizedBox(height: 15),
        _buildCategoriesRow()
      ],
    );
  }

  Widget _buildLocationSections(BuildContext context) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        
        _buildPlacesSection(
          context,
          title: 'Recommandés pour vous',
          places: _getFilteredPlaces(),
          isLoading: _isLoadingPlaces,
          errorMessage: _errorMessage,
          onSeeAllPressed: () {
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voir tous les lieux recommandés')),
            );
          },
        ),

        SizedBox(height: 20),

        
        _buildPlacesSection(
          context,
          title: 'À proximité',
          places: _nearbyPlaces,
          isLoading: _isLoadingPlaces,
          errorMessage: _errorMessage,
          onSeeAllPressed: () {
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voir tous les lieux à proximité')),
            );
          },
        ),

        SizedBox(height: 20),

        
        _buildPlacesSection(
          context,
          title: 'Tendances',
          places: _trendingPlaces,
          isLoading: _isLoadingPlaces,
          errorMessage: _errorMessage,
          onSeeAllPressed: () {
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voir tous les lieux tendances')),
            );
          },
        ),

        SizedBox(height: 20),

        
        _buildPlacesSection(
          context,
          title: 'Nouveautés',
          places: _newPlaces,
          isLoading: _isLoadingPlaces,
          errorMessage: _errorMessage,
          onSeeAllPressed: () {
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voir tous les nouveaux lieux')),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPlacesSection(
    BuildContext context, {
    required String title,
    required List<Map<String, dynamic>> places,
    required bool isLoading,
    String? errorMessage,
    VoidCallback? onSeeAllPressed,
  }) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: onSeeAllPressed,
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),

        SizedBox(height: 10),

        
        SizedBox(
          height: 327,
          child: isLoading
              ? Center(child: CircularProgressIndicator())
              : errorMessage != null
                  ? Center(child: Text(errorMessage))
                  : places.isEmpty
                      ? Center(
                          child: Text(
                            _selectedCategory != null
                                ? 'Aucun lieu dans la catégorie $_selectedCategory'
                                : 'Aucun lieu disponible',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        )
                      : _buildPlacesList(context, places),
        ),
      ],
    );
  }

  Widget _buildEventSection(BuildContext context) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Événements à venir',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),

        
        SizedBox(
          height: 327,
          child: _isLoadingEvents
              ? Center(child: CircularProgressIndicator())
              : _events.isEmpty
                  ? Center(child: Text('Aucun événement à venir'))
                  : _buildEventsList(context, _events),
        ),
      ],
    );
  }

  Widget _buildPlacesList(
      BuildContext context, List<Map<String, dynamic>> places) {
    if (places.isEmpty) {
      return Center(
        child: Text(
          _selectedCategory != null
              ? 'Aucun lieu dans la catégorie $_selectedCategory'
              : 'Aucun lieu disponible',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
      );
    }

    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.all(16),
      itemCount: places.length,
      physics: BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final place = places[index];
        return _buildPlaceCard(context, place);
      },
    );
  }

  Widget _buildEventsList(
      BuildContext context, List<Map<String, dynamic>> events) {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.all(16),
      itemCount: events.length,
      physics: BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final event = events[index];
        return _buildEventCard(context, event);
      },
    );
  }

  Widget _buildPlaceCard(BuildContext context, Map<String, dynamic> place) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 280,
      margin: EdgeInsets.only(right: 16),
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
      child: GestureDetector(
        onTap: () {
          
          Navigator.push(
            context, 
            MaterialPageRoute(
              builder: (context) => PlaceDetailScreen(placeId: place['id']),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 120,
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: place['image'].isNotEmpty
                          ? Image.network(
                              place['image'],
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withOpacity(0.1),
                                  child:
                                      Center(child: CircularProgressIndicator()),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.2),
                                child: Center(
                                  child: Icon(
                                    Icons.image_not_supported_outlined,
                                    color:
                                        isDark ? Colors.white70 : Colors.black54,
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withOpacity(0.2),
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
                      right: 8,
                      child: Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.favorite_border,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.7),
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
                    SizedBox(height: 8),
                    Text(
                      place['name'],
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
                        Icon(
                          Icons.monetization_on_outlined,
                          color: isDark ? Colors.white70 : Colors.black54,
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Text(
                          place['price'],
                          style: TextStyle(
                            fontSize: 12,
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
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            place['address'] ?? place['distance'],
                            style: TextStyle(
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () {
                        
                        Navigator.push(
                          context, 
                          MaterialPageRoute(
                            builder: (context) => PlaceDetailScreen(placeId: place['id']),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        side: BorderSide(
                            color: Theme.of(context).colorScheme.primary),
                        minimumSize: Size(double.infinity, 30),
                        padding: EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text('Découvrir'),
                    ),
                  ],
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
        width: 280,
        margin: EdgeInsets.only(right: 16),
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
              SizedBox(
                height: 120,
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: event['image'].isNotEmpty
                          ? Image.network(
                              event['image'],
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondary
                                      .withOpacity(0.1),
                                  child: Center(
                                      child: CircularProgressIndicator()),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondary
                                    .withOpacity(0.2),
                                child: Center(
                                  child: Icon(
                                    Icons.image_not_supported_outlined,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .secondary
                                  .withOpacity(0.2),
                              child: Center(
                                child: Icon(
                                  Icons.event,
                                  color:
                                      isDark ? Colors.white70 : Colors.black54,
                                ),
                              ),
                            ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.bookmark_border,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .secondary
                            .withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        event['category'],
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(height: 8),

                    
                    Text(
                      event['name'],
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
                          event['date'],
                          style: TextStyle(
                            fontSize: 12,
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
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event['location'] ?? 'Lieu à préciser',
                            style: TextStyle(
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),

                    
                    OutlinedButton(
                      onPressed: () {
                        
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PageDetailEvenement(evenementId: event['id']),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            Theme.of(context).colorScheme.secondary,
                        side: BorderSide(
                            color: Theme.of(context).colorScheme.secondary),
                        minimumSize: Size(double.infinity, 30),
                        padding: EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text('Réserver'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}