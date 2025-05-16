import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/components/simple_notification_badge.dart';
import 'package:djaye/components/theme_toggle_icon.dart';
import 'package:djaye/main.dart';
import 'package:djaye/pages/common/search_results_screen.dart';
import 'package:djaye/pages/common/vocal_search_popup.dart';
import 'package:djaye/pages/detail/event/page_detail_evenement.dart';
import 'package:djaye/pages/detail/place/place_detail_screen.dart';
import 'package:djaye/pages/home/categorie/categorie_items_screen.dart';
import 'package:djaye/pages/home/categorie/emoji_category_icons.dart';
import 'package:djaye/pages/map/mabox_page.dart';
import 'package:djaye/pages/notification/notification_screen.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/pages/parcours/parcours_screen.dart';
import 'package:djaye/pages/see_more/all_categories_screen.dart';
import 'package:djaye/pages/see_more/list_from_home.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye/services/home/home_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final HomeService _homeService = HomeService();
  final PageController _promoController = PageController();

  bool _showSearchPopup = false;
  int _currentPromoIndex = 0;
  String _userName = 'Utilisateur';
  String? _selectedCategory;

  bool _isLoadingCategories = true;
  bool _isLoadingPromotions = true;
  bool _isLoadingEvents = true;
  bool _isLoadingNearby = true;
  bool _isLoadingNew = true;
  bool _isLoadingTrending = true;
  bool _isLoadingRecommended = true;

  
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _promotions = [];
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _nearbyPlaces = [];
  List<Map<String, dynamic>> _newPlaces = [];
  List<Map<String, dynamic>> _trendingPlaces = [];
  List<Map<String, dynamic>> _recommendedPlaces = [];

  @override
  void initState() {
    super.initState();

    _loadData();

    
    Future.delayed(Duration(seconds: 5), () {
      _autoScrollPromo();
    });
  }

  Future<void> _loadData() async {
    _loadUserInfo();
    _loadCategories();
    _loadPromotions();
    _loadEvents();
    _loadPlaceSections();
  }

  Future<void> _loadPlaceSections() async {
    _loadNearbyPlaces();
    _loadNewPlaces();
    _loadTrendingPlaces();
    _loadRecommendedPlaces();
  }

  Future<void> _loadUserInfo() async {
    try {
      final name = await _homeService.getUserName();
      if (mounted) {
        setState(() {
          _userName = name;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des informations utilisateur: $e');
    }
  }

  Future<void> _loadCategories() async {
    if (!mounted) return;

    setState(() {
      _isLoadingCategories = true;
    });

    try {
      final categories = await _homeService.getCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
        });
      }
    }
  }

  Future<void> _loadPromotions() async {
    if (!mounted) return;

    setState(() {
      _isLoadingPromotions = true;
    });

    try {
      final promotions = await _homeService.getPromotions();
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

  Future<void> _loadEvents() async {
    if (!mounted) return;

    setState(() {
      _isLoadingEvents = true;
    });

    try {
      final events = await _homeService.getEvents();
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

  Future<void> _loadNearbyPlaces() async {
    if (!mounted) return;

    setState(() {
      _isLoadingNearby = true;
    });

    try {
      final places = await _homeService.getNearbyPlaces();
      if (mounted) {
        setState(() {
          _nearbyPlaces = places;
          _isLoadingNearby = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux à proximité: $e');
      if (mounted) {
        setState(() {
          _isLoadingNearby = false;
        });
      }
    }
  }

  Future<void> _loadNewPlaces() async {
    if (!mounted) return;

    setState(() {
      _isLoadingNew = true;
    });

    try {
      final places = await _homeService.getNewPlaces();
      if (mounted) {
        setState(() {
          _newPlaces = places;
          _isLoadingNew = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des nouveaux lieux: $e');
      if (mounted) {
        setState(() {
          _isLoadingNew = false;
        });
      }
    }
  }

  Future<void> _loadTrendingPlaces() async {
    if (!mounted) return;

    setState(() {
      _isLoadingTrending = true;
    });

    try {
      final places = await _homeService.getTrendingPlaces();
      if (mounted) {
        setState(() {
          _trendingPlaces = places;
          _isLoadingTrending = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux tendances: $e');
      if (mounted) {
        setState(() {
          _isLoadingTrending = false;
        });
      }
    }
  }

  Future<void> _loadRecommendedPlaces() async {
    if (!mounted) return;

    setState(() {
      _isLoadingRecommended = true;
    });

    try {
      final places = await _homeService.getRecommendedPlaces();
      if (mounted) {
        setState(() {
          _recommendedPlaces = places;
          _isLoadingRecommended = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux recommandés: $e');
      if (mounted) {
        setState(() {
          _isLoadingRecommended = false;
        });
      }
    }
  }

  void _autoScrollPromo() {
    if (!mounted || _promotions.isEmpty) return;

    _currentPromoIndex = (_currentPromoIndex + 1) % _promotions.length;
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

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  @override
 Widget build(BuildContext context) {
  final themeProvider = Provider.of<ThemeProvider>(context);
  final bool isDarkMode = themeProvider.isDarkMode;
  final List<Color> gradientColors = isDarkMode
      ? [Color(0xFFE94D97).withOpacity(0.1), Color(0xFF1A1625)] 
      : [
          Color(0xFFF5F7FA),
          Color(0xFFE4EBF5)
        ]; 

  return Scaffold(
    extendBodyBehindAppBar: true,
    extendBody: true,
    backgroundColor: Colors.transparent,
    appBar: _buildAppBar(context),
    body: Container(
      decoration: BoxDecoration(
        gradient: isDarkMode 
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            )
          : null,
        color: isDarkMode ? null : Color(0xFFF5F5F5),
      ),
      child: Stack(
        children: [
          _buildBody(context),
          if (_showSearchPopup)
            VocalSearchPopup(
              onClose: () => setState(() => _showSearchPopup = false),
              onSearchComplete: _handleSearchResult,
            ),
        ],
      ),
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
            Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ParcoursCreationPage(),
                ),
              );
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
        IconButton(
          icon: Icon(Icons.search),
          onPressed: () {
            var testParcours = createTestParcours();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ParcoursScreen(parcours: testParcours))
            );
           
          },
        ),
        IconButton(
          icon: Icon(Icons.search),
          onPressed: () {
            var testParcours = createTestParcours();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => MapBoxScreen())
            );
           
          },
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
  
  return Container(
    // Sans décoration de fond
    child: SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.only(top: 10, bottom: 100),
          children: [
            _buildWelcomeSection(context),
            SizedBox(height: 10),
            _promotions.isNotEmpty ?
            _buildPromoCarousel(context) : SizedBox.shrink(),
            _promotions.isNotEmpty ?
            SizedBox(height: 25) : SizedBox.shrink(),
            _buildCategorySection(context),
            SizedBox(height: 20),
             _events.isNotEmpty ?
            _buildEventSection(context) : SizedBox.shrink(),
             _events.isNotEmpty ?
            SizedBox(height: 25) : SizedBox.shrink(),
            _buildLocationSections(context),
          ],
        ),
      ),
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
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GenericListScreen(
                      title: 'Promotions',
                      items: _promotions
                          .map((promo) => {
                                'id': promo['placeId'],
                                'name': promo['placeName'],
                                'category': promo['placeCategory'],
                                'image': promo['image'],
                                'description': promo['description'],
                                'price': _formatPromotion(promo['remiseValue'], promo['remiseType']),
                              })
                          .toList(),
                      type: 'place',
                      loadMoreFunction: () async {
                        return _homeService.getPromotions();
                      },
                    ),
                  ),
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
  if (promo['validDe'] != null) {
    final validUntil = (promo['validDe'] as Timestamp).toDate();
    validUntilText =
        'Valable jusqu\'au ${validUntil.day}/${validUntil.month}/${validUntil.year}';
  }

  String remiseText = '';
  if (promo['remiseType'] == 'percentage') {
    remiseText = '-${promo['remiseValue']}%';
  } else if (promo['remiseType'] == 'fixed') {
    remiseText = '-${promo['remiseValue']} FCFA';
  } else if (promo['remiseType'] == 'x,y') {
    List<String> parts = promo['remiseValue'].toString().split(',');
    if (parts.length >= 2) {
      remiseText = '${parts[0]} contre ${parts[1]}';
    } else {
      remiseText = promo['remiseValue'].toString();
    }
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
                  color: promo['remiseType'] == 'x,y' ? Colors.orange : Colors.red,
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

Widget _buildCategoriesRow() {
  final themeProvider = Provider.of<ThemeProvider>(context);
  final bool isDarkMode = themeProvider.isDarkMode;
    
  return Container(
    height: 100,
    margin: EdgeInsets.symmetric(vertical: 8),
    child: _isLoadingCategories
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
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CategoryItemsScreen(
                        categoryName: category['name'],
                        categoryId: category['id'],
                        emoji: category['emoji'],
                        colors: category['colors'] is List<Color>
                          ? category['colors']
                          : [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                      ),
                    ),
                  );
                },
                isDark: isDarkMode
              ),
            );
          },
        ),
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
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GenericListScreen(
                      title: 'Événements à venir',
                      items: _events,
                      type: 'event',
                      loadMoreFunction: () async {
                        return _homeService.getEvents();
                      },
                    ),
                  ),
                );
              },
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

  Widget _buildLocationSections(BuildContext context) {
    
    List<Widget> sections = [];

    
    if (!_isLoadingNearby && _nearbyPlaces.length >= 2) {
      sections.add(_buildPlacesSection(
        context,
        title: 'À proximité',
        places: _nearbyPlaces,
        isLoading: _isLoadingNearby,
        onSeeAllPressed: () =>
            _navigateToSeeAll('À proximité', _nearbyPlaces, 'place'),
      ));
      sections.add(SizedBox(height: 20));
    }

    
    if (!_isLoadingNew && _newPlaces.isNotEmpty && sections.length < 5) {
      sections.add(_buildPlacesSection(
        context,
        title: 'Nouveautés',
        places: _newPlaces,
        isLoading: _isLoadingNew,
        onSeeAllPressed: () =>
            _navigateToSeeAll('Nouveautés', _newPlaces, 'place'),
      ));
      sections.add(SizedBox(height: 20));
    }

    
    if (!_isLoadingTrending &&
        _trendingPlaces.isNotEmpty &&
        sections.length < 5) {
      sections.add(_buildPlacesSection(
        context,
        title: 'Tendances',
        places: _trendingPlaces,
        isLoading: _isLoadingTrending,
        onSeeAllPressed: () =>
            _navigateToSeeAll('Tendances', _trendingPlaces, 'place'),
      ));
      sections.add(SizedBox(height: 20));
    }

    
    if (!_isLoadingRecommended &&
        _recommendedPlaces.isNotEmpty &&
        sections.length < 5) {
      sections.add(_buildPlacesSection(
        context,
        title: 'Recommandés pour vous',
        places: _recommendedPlaces,
        isLoading: _isLoadingRecommended,
        onSeeAllPressed: () => _navigateToSeeAll(
            'Recommandés pour vous', _recommendedPlaces, 'place'),
      ));
    }

    
    if (sections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 30),
          child: Text(
            'Chargement des lieux...',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: sections);
  }

  void _navigateToSeeAll(
    String title, List<Map<String, dynamic>> items, String type) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => GenericListScreen(
        title: title,
        items: items,
        type: type,
        loadMoreFunction: () async {
          if (title == 'À proximité') {
            return _homeService.getAllNearbyPlaces();
          } else if (title == 'Nouveautés') {
            return _homeService.getAllNewPlaces();
          } else if (title == 'Tendances') {
            return _homeService.getAllTrendingPlaces();
          } else if (title == 'Recommandés pour vous') {
            return _homeService.getAllRecommendedPlaces();
          } else if (title == 'Événements à venir') {
            return _homeService.getAllEvents();
          } else if (title == 'Promotions') {
            return _homeService.getAllPromotions();
          } else if (title.startsWith('Catégorie:')) {
            final categoryName = title.substring('Catégorie: '.length);
            return _homeService.getFilteredPlaces(categoryName);
          }
          return [];
        },
        categoryFilter: title.startsWith('Catégorie:') 
            ? title.substring('Catégorie: '.length) 
            : null,
      ),
    ),
  );
}

  Widget _buildPlacesSection(
    BuildContext context, {
    required String title,
    required List<Map<String, dynamic>> places,
    required bool isLoading,
    required VoidCallback onSeeAllPressed,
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

  void _showLocationDebugDialog(BuildContext context, Map<String, dynamic> result) {
  final bool success = result['success'];
  final String message = result['message'];
  final dynamic data = result['data'];
  
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(success ? 'Position utilisateur' : 'Erreur'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message),
              SizedBox(height: 10),
              if (success && data != null) ...[
                Text('Latitude: ${data['latitude']}',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Longitude: ${data['longitude']}', 
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Divider(),
                Text('Précision: ${data['accuracy']} mètres'),
                Text('Altitude: ${data['altitude']} mètres'),
                Text('Vitesse: ${data['speed']} m/s'),
                if (data['timestamp'] != null)
                  Text('Horodatage: ${data['timestamp']}'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Text('Fermer'),
          ),
          if (success && data != null)
            TextButton(
              onPressed: () {
                final url = 'https://www.google.com/maps/search/?api=1&query=${data['latitude']},${data['longitude']}';
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
              child: Text('Ouvrir Maps'),
            ),
        ],
      );
    },
  );
}

Widget _buildPlacesList(BuildContext context, List<Map<String, dynamic>> places) {
  final screenWidth = MediaQuery.of(context).size.width;

  if (places.length == 1) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: screenWidth * 0.9, 
        child: _buildPlaceCard(context, places.first, isSingle: true),
      ),
    );
  } else {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16),
      itemCount: places.length,
      physics: BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        return _buildPlaceCard(context, places[index], isSingle: false);
      },
    );
  }
}



  Widget _buildPlaceCard(BuildContext context, Map<String, dynamic> place,{required bool isSingle}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    

    return Container(
      width: isSingle ? null : 280, 
    margin: EdgeInsets.only(right: isSingle ? 0 : 16),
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
                                  child: Center(
                                      child: CircularProgressIndicator()),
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
                                  .primary
                                  .withOpacity(0.2),
                              child: Center(
                                child: Icon(
                                  Icons.place,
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
                            builder: (context) =>
                                PlaceDetailScreen(placeId: place['id']),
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
    );
  }

 Widget _buildEventsList(BuildContext context, List<Map<String, dynamic>> events) {
  final screenWidth = MediaQuery.of(context).size.width;
  
  if (events.length == 1) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: screenWidth * 0.9, 
        child: _buildEventCard(context, events.first, isSingle: true),
      ),
    );
  } else {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.all(16),
      itemCount: events.length,
      physics: BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final event = events[index];
        return _buildEventCard(context, event, isSingle: false);
      },
    );
  }
}

Widget _buildEventCard(BuildContext context, Map<String, dynamic> event, {required bool isSingle}) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;

  return Container(
    width: isSingle ? null : 280, 
    margin: EdgeInsets.only(right: isSingle ? 0 : 16),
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
                              child: Center(child: CircularProgressIndicator()),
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
                                color: isDark ? Colors.white70 : Colors.black54,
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
                        builder: (context) =>
                            PageDetailEvenement(evenementId: event['id']),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.secondary,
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
  );
}
String _formatPromotion(dynamic value, String? type) {
  if (type == null) return 'Réduction: $value FCFA';
  
  switch (type) {
    case 'percentage':
      return 'Réduction: $value%';
    case 'x,y':
      List<String> parts = value.toString().split(',');
      if (parts.length >= 2) {
        return '${parts[0]} contre ${parts[1]}';  
      } else {
        return 'Promo: $value';
      }
    default:
      return 'Réduction: $value FCFA';
  }
}
}
