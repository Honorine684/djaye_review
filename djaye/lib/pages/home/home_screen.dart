import 'package:djaye/components/simple_notification_badge.dart';
import 'package:djaye/components/theme_toggle_icon.dart';
import 'package:djaye/pages/home/glassmorphic_icon.dart';
import 'package:djaye/pages/notification/notification_screen.dart';
import 'package:djaye/providers/theme_provider.dart';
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

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final TabController _tabController;
  int _currentPromoIndex = 0;
  final PageController _promoController = PageController();
  int _selectedNavIndex = 0;
  
  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Restaurants',
      'icon': IonIcons.restaurant,
      'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
    },
    {
      'name': 'Bars',
      'icon': IonIcons.beer,
      'colors': [Color(0xFFFF5E7A), Color(0xFF5B86E5)],
    },
    {
      'name': 'Plages',
      'icon': Icons.beach_access,
      'colors': [Color(0xFFFF5E7A), Color(0xFF92FE9D)],
    },
    {
      'name': 'Musées',
      'icon': Icons.museum,
      'colors': [Color(0xFFFF5E7A), Color(0xFF21D4FD)],
    },
    {
      'name': 'Parcs',
      'icon': Icons.park,
      'colors': [Color(0xFFFF5E7A), Color(0xFFA8E063)],
    },
    {
      'name': 'Hôtels',
      'icon': IonIcons.bed,
      'colors': [Color(0xFFFF5E7A), Color(0xFFFFC837)],
    },
    {
      'name': 'Sports',
      'icon': IonIcons.american_football,
      'colors': [Color(0xFFFF5E7A), Color(0xFFF80759)],
    },
    {
      'name': 'Shopping',
      'icon': Icons.shopping_bag,
      'colors': [Color(0xFFFF5E7A), Color(0xFF2948FF)],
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
  
  final List<Map<String, dynamic>> _categoriess = [
    {'name': 'Restaurants', 'icon': Icons.restaurant},
    {'name': 'Bars', 'icon': Icons.local_bar},
    {'name': 'Plages', 'icon': Icons.beach_access},
    {'name': 'Musées', 'icon': Icons.museum},
    {'name': 'Parcs', 'icon': Icons.park},
    {'name': 'Hôtels', 'icon': Icons.hotel},
    {'name': 'Sports', 'icon': Icons.sports},
    {'name': 'Shopping', 'icon': Icons.shopping_bag},
  ];
  
  final List<Map<String, dynamic>> _places = [
    {
      'name': 'Plage de Fidjrossè',
      'category': 'Plages',
      'rating': 4.5,
      'price': '0 FCFA',
      'distance': '2.3 km',
      'image': 'https://example.com/fidjrosse.jpg',
    },
    {
      'name': 'Restaurant Le Privilège',
      'category': 'Restaurants',
      'rating': 4.2,
      'price': '2 500 FCFA',
      'distance': '1.7 km',
      'image': 'https://example.com/privilege.jpg',
    },
    {
      'name': 'Fondation Zinsou',
      'category': 'Musées',
      'rating': 4.8,
      'price': '1 000 FCFA',
      'distance': '3.5 km',
      'image': 'https://example.com/zinsou.jpg',
    },
    {
      'name': 'Canal Olympia',
      'category': 'Loisirs',
      'rating': 4.6,
      'price': '1 500 FCFA',
      'distance': '4.2 km',
      'image': 'https://example.com/olympia.jpg',
    },
  ];
  
  final List<String> _sections = [
    'Recommandés pour vous',
    'À proximité',
    'Tendances',
    'Nouveautés',
  ];
  
  final List<IconData> _navIcons = [
    Icons.home_rounded,
    Icons.search_rounded,
    Icons.favorite_rounded,
    Icons.person_rounded,
  ];
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _sections.length, vsync: this);
    
    Future.delayed(Duration(seconds: 5), () {
      _autoScrollPromo();
    });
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
  
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    bool isDarkMode = themeProvider.isDarkMode;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: isDarkMode ? Color(0xFF0F0B16) : Color(0xFFF5F5F5),
      appBar: _buildAppBar(context),
      body: _buildBody(context),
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
      title: Row(
        children: [
          Text(
            'Djaye',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      actions: [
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
        child: ListView(
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.only(top: 10, bottom: 100), 
          children: [
            _buildWelcomeSection(context),
            SizedBox(height: 10),
            _buildPromoCarousel(context),
            SizedBox(height: 25),
            _buildCategorySection(context),
            SizedBox(height: 25),
            // _buildLocationSections(context),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesRow() {
    return Container(
      height: 100,
      margin: EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 10),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          return Container(
            margin: EdgeInsets.only(right: 20),
            width: 65, 
            child: GlassmorphicIconV2(
              icon: category['icon'],
              label: category['name'],
              colors: category['colors'],
              size: 70, 
              onTap: () {
               /*  setState(() {
                  _selectedCategory = category['name'];
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Catégorie ${category['name']} sélectionnée'),
                    duration: Duration(seconds: 1),
                  ),
                ); */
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
            'Bonjour, Utilisateur!',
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
                onPressed: () {},
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),
        SizedBox(height: 15),
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _promoController,
            itemCount: _promos.length,
            onPageChanged: (index) {
              setState(() {
                _currentPromoIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final promo = _promos[index];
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
            _promos.length,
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          
          Positioned.fill(
            child: Container(
              color: promo['color'].withOpacity(0.3),
              child: Image.network(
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
          
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    promo['title'],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    promo['description'],
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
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
                          color: promo['color'],
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          'Explorer',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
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
                onPressed: () {},
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),
        SizedBox(height: 15),
        /* SizedBox(
          height: 100,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 8),
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            physics: BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final category = _categories[index];
              return _buildCategoryCard(context, category);
            },
          ),
        ), */
        _buildCategoriesRow()
      ],
    );
  }
  
  Widget _buildCategoryCard(BuildContext context, Map<String, dynamic> category) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8),
      width: 80,
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.1)
                        : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withOpacity(0.2)
                          : Theme.of(context).colorScheme.primary.withOpacity(0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      category['icon'],
                      color: Theme.of(context).colorScheme.primary,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 8),
          Text(
            category['name'],
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
  
  Widget _buildLocationSections(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white60
              : Colors.black54,
          indicatorColor: Theme.of(context).colorScheme.primary,
          indicatorSize: TabBarIndicatorSize.label,
          indicatorWeight: 3,
          labelStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.normal,
          ),
          tabs: _sections.map((section) => Tab(text: section)).toList(),
        ),
        SizedBox(
          height: 270, 
          child: TabBarView(
            controller: _tabController,
            children: _sections.map((section) {
              
              return _buildPlacesList(context, _places);
            }).toList(),
          ),
        ),
      ],
    );
  }
  
  Widget _buildPlacesList(BuildContext context, List<Map<String, dynamic>> places) {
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
  
  Widget _buildPlaceCard(BuildContext context, Map<String, dynamic> place) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: 200,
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
                  Image.network(
                    place['image'],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                      child: Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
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
                        place['rating'].toString(),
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
                      Text(
                        place['distance'],
                        style: TextStyle(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  
                  OutlinedButton(
                    onPressed: () {
                      
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      side: BorderSide(color: Theme.of(context).colorScheme.primary),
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
}